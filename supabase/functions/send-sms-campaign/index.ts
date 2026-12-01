import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, requireCronSecretOrAuth, guardBody } from "../_shared/auth.ts";
import { fetchAPI } from "../_shared/fetch-utils.ts";
import { validate } from "../_shared/validate.ts";


const TWILIO_GATEWAY = "https://connector-gateway.lovable.dev/twilio";

interface Body { campaignId: string }

function renderTemplate(tpl: string, vars: Record<string, string>): string {
  return tpl.replace(/\{\{\s*(\w+)\s*\}\}/g, (_, k) => vars[k] ?? "");
}

function normalizePhone(raw: string): string | null {
  const digits = raw.replace(/\D/g, "");
  if (digits.length < 10) return null;
  if (digits.startsWith("55")) return `+${digits}`;
  if (digits.length === 10 || digits.length === 11) return `+55${digits}`;
  return `+${digits}`;
}

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });

  const guard = await requireCronSecretOrAuth(req);
  if (guard instanceof Response) return guard;

  const { body: rawBody, error: bodyError } = await guardBody(req, 32 * 1024);
  if (bodyError) return bodyError;

  try {
    const userId = guard.userId;
    if (!userId) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), { status: 401, headers: { ...cors, "Content-Type": "application/json" } });
    }

    const vsc = validate(rawBody ?? {}, {
      campaignId: { type: 'string', required: true, maxLength: 36 },
    });
    if (!vsc.ok) {
      return new Response(JSON.stringify({ error: vsc.error }), { status: 400, headers: { ...cors, "Content-Type": "application/json" } });
    }
    const { campaignId } = vsc.data as { campaignId: string };

    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // Atomic claim: only transition draft/scheduled → sending; prevents concurrent double-send
    const { data: campaign, error: claimErr } = await admin
      .from("sms_campaigns")
      .update({ status: "sending" })
      .eq("id", campaignId)
      .eq("user_id", userId)
      .in("status", ["draft", "scheduled"])
      .select()
      .single();
    if (claimErr || !campaign) {
      // Not found OR already claimed (sent/sending) — distinguish for callers
      const { data: existing } = await admin.from("sms_campaigns").select("status").eq("id", campaignId).eq("user_id", userId).maybeSingle();
      if (!existing) return new Response(JSON.stringify({ error: "Campaign not found" }), { status: 404, headers: { ...cors, "Content-Type": "application/json" } });
      return new Response(JSON.stringify({ error: "Campaign already processed" }), { status: 409, headers: { ...cors, "Content-Type": "application/json" } });
    }

    // Paginate contacts in batches of 1000 to handle large bases (> default 1000 cap)
    const contacts: Array<{ id: string; first_name: string | null; last_name: string | null; phone: string | null; whatsapp: string | null }> = [];
    let contactPage = 0;
    while (true) {
      const { data: batch } = await admin.from("contacts")
        .select("id, first_name, last_name, phone, whatsapp")
        .eq("user_id", userId)
        .range(contactPage * 1000, (contactPage + 1) * 1000 - 1);
      if (!batch || batch.length === 0) break;
      contacts.push(...batch);
      if (batch.length < 1000) break;
      contactPage++;
    }

    // Materialize opt-outs (parallel with contact pagination is not viable; kept sequential)
    const { data: optOuts } = await admin.from("sms_opt_outs").select("phone").eq("user_id", userId);
    const optedOut = new Set((optOuts || []).map(o => o.phone));

    // MKT-002: `user_id` e `phone_number` sao NOT NULL sem default em
    // sms_campaign_recipients. Sem as duas o insert responde 23502 e NENHUM
    // destinatario entra — era por isso que a campanha terminava "failed" sem
    // explicacao. `phone` e a coluna legada, nullable, e segue preenchida
    // porque outras leituras deste arquivo ainda a usam.
    const recipientRows: Array<{
      campaign_id: string;
      user_id: string;
      contact_id: string;
      phone_number: string;
      phone: string;
      status: string;
    }> = [];
    const renderedByContact = new Map<string, string>();
    // Ha um indice unico (campaign_id, phone_number) alem do
    // (campaign_id, contact_id): dois contatos com o mesmo telefone
    // normalizado derrubariam o lote inteiro, entao o primeiro ganha a vaga.
    const telefonesUsados = new Set<string>();

    for (const c of contacts) {
      const raw = c.phone || c.whatsapp;
      if (!raw) continue;
      const phone = normalizePhone(raw);
      if (!phone || optedOut.has(phone) || telefonesUsados.has(phone)) continue;
      telefonesUsados.add(phone);
      recipientRows.push({
        campaign_id: campaignId,
        user_id: userId,
        contact_id: c.id,
        phone_number: phone,
        phone,
        status: "pending",
      });
      renderedByContact.set(c.id, renderTemplate(campaign.message, {
        first_name: c.first_name || "",
        last_name: c.last_name || "",
        full_name: `${c.first_name || ""} ${c.last_name || ""}`.trim(),
      }));
    }

    if (recipientRows.length === 0) {
      await admin.from("sms_campaigns").update({ status: "failed", total_recipients: 0 }).eq("id", campaignId);
      return new Response(JSON.stringify({ error: "No valid recipients" }), { status: 400, headers: { ...cors, "Content-Type": "application/json" } });
    }

    // O resultado deste upsert era descartado: com o insert falhando, a funcao
    // seguia, lia 0 destinatarios e marcava a campanha como "failed" sem dizer
    // por que. Agora o erro para a execucao e aparece no status.
    const { error: erroDestinatarios } = await admin
      .from("sms_campaign_recipients")
      .upsert(recipientRows, { onConflict: "campaign_id,contact_id", ignoreDuplicates: true });
    if (erroDestinatarios) {
      console.error("send-sms-campaign: falha ao gravar destinatarios:", erroDestinatarios.message);
      // `sms_campaigns` nao tem coluna de mensagem de erro (conferido no banco),
      // entao o motivo vai no log e na resposta — criar a coluna seria migration.
      await admin.from("sms_campaigns").update({
        status: "failed",
        total_recipients: 0,
      }).eq("id", campaignId);
      return new Response(
        JSON.stringify({ error: `Falha ao gravar destinatarios: ${erroDestinatarios.message}` }),
        { status: 500, headers: { ...cors, "Content-Type": "application/json" } },
      );
    }
    await admin.from("sms_campaigns").update({
      status: "sending",
      total_recipients: recipientRows.length,
      cost_estimate_cents: recipientRows.length * 5, // ~ R$ 0,05 estimativa
    }).eq("id", campaignId);

    // Try Twilio gateway send (best-effort)
    const LOVABLE_API_KEY = Deno.env.get("LOVABLE_API_KEY");
    const TWILIO_API_KEY = Deno.env.get("TWILIO_API_KEY");
    const fromNumber = campaign.sender_id;

    const canSend = !!(LOVABLE_API_KEY && TWILIO_API_KEY && fromNumber);
    let sent = 0, failed = 0;

    const { data: storedRecipients } = await admin
      .from("sms_campaign_recipients").select("id, contact_id, phone_number").eq("campaign_id", campaignId);

    if (!canSend) {
      // One batch update for all recipients — no Twilio provider configured
      const allIds = (storedRecipients || []).map((r: { id: string }) => r.id);
      if (allIds.length > 0) {
        await admin.from("sms_campaign_recipients").update({
          status: "failed",
          error_message: "Provedor de SMS nao configurado: faltam LOVABLE_API_KEY (gateway de conectores que este projeto nao usa mais), TWILIO_API_KEY ou o sender_id da campanha",
          failed_at: new Date().toISOString(),
        }).in("id", allIds);
      }
      failed = allIds.length;
    } else {
      type SentRow = { id: string; status: string; provider_message_id: string | null; sent_at: string };
      type FailedRow = { id: string; status: string; error_message: string; failed_at: string };
      const sentRows: SentRow[] = [];
      const failedRows: FailedRow[] = [];
      const now = new Date().toISOString();

      for (const r of (storedRecipients || []) as Array<{ id: string; contact_id: string; phone_number: string }>) {
        const body = renderedByContact.get(r.contact_id) || campaign.message;
        try {
          const resp = await fetchAPI(`${TWILIO_GATEWAY}/Messages.json`, {
            method: "POST",
            headers: {
              "Authorization": `Bearer ${LOVABLE_API_KEY}`,
              "X-Connection-Api-Key": TWILIO_API_KEY,
              "Content-Type": "application/x-www-form-urlencoded",
            },
            body: new URLSearchParams({ To: r.phone_number, From: fromNumber, Body: body }),
          });
          const data = await resp.json();
          if (!resp.ok) {
            failedRows.push({ id: r.id, status: "failed", error_message: data?.message || `HTTP ${resp.status}`, failed_at: now });
            failed++;
          } else {
            sentRows.push({ id: r.id, status: "sent", provider_message_id: data?.sid || null, sent_at: now });
            sent++;
          }
        } catch (err) {
          failedRows.push({ id: r.id, status: "failed", error_message: err instanceof Error ? err.message : "send error", failed_at: now });
          failed++;
        }
      }

      // Batch-write all outcomes after the loop
      await Promise.all([
        sentRows.length > 0 ? admin.from("sms_campaign_recipients").upsert(sentRows, { onConflict: "id" }) : Promise.resolve(),
        failedRows.length > 0 ? admin.from("sms_campaign_recipients").upsert(failedRows, { onConflict: "id" }) : Promise.resolve(),
      ]);
    }

    const finalStatus = sent > 0 ? "sent" : "failed";
    await admin.from("sms_campaigns").update({
      status: finalStatus,
      total_sent: sent,
      total_failed: failed,
      sent_at: new Date().toISOString(),
    }).eq("id", campaignId);

    return new Response(JSON.stringify({ success: true, sent, failed, total: recipientRows.length, providerConfigured: canSend }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error("send-sms-campaign error:", e);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500, headers: { ...cors, "Content-Type": "application/json" },
    });
  }
});
