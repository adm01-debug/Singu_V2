import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, requireCronSecretOrAuth, guardBody } from "../_shared/auth.ts";
import { fetchAPI } from "../_shared/fetch-utils.ts";
import { validate } from "../_shared/validate.ts";
import {
  emLotes,
  montarDestinatarios,
  TAMANHO_PAGINA,
  type ContatoSms,
} from "./recipients.ts";
import { planejarPatches } from "../_shared/upsert-parcial.ts";
import { bloqueadosParaEnvio } from "../_shared/quem-pode-receber.ts";


const TWILIO_GATEWAY = "https://connector-gateway.lovable.dev/twilio";

interface Body { campaignId: string }

function renderTemplate(tpl: string, vars: Record<string, string>): string {
  return tpl.replace(/\{\{\s*(\w+)\s*\}\}/g, (_, k) => vars[k] ?? "");
}

// EF-7: paginacao deterministica. `.range()` sem `order by` deixava o Postgres
// livre para devolver as linhas em qualquer ordem entre consultas; numa base
// acima de 1000 contatos isso repetia e pulava linhas. A chave e o `id` do
// ultimo contato da pagina anterior (keyset), e cada pagina vem ordenada.
// O `createClient` deste arquivo nao tem generico de Database; tipar o
// parametro com o tipo inferido perde o schema ("public") e quebra o check.
async function carregarContatosSms(
  // deno-lint-ignore no-explicit-any
  // eslint-disable-next-line @typescript-eslint/no-explicit-any -- cliente Supabase sem generico <Database>
  admin: any,
  userId: string,
): Promise<ContatoSms[]> {
  const contatos: ContatoSms[] = [];
  const vistos = new Set<string>();
  let ultimoId: string | null = null;
  while (true) {
    let query = admin
      .from("contacts")
      .select("id, first_name, last_name, phone, whatsapp")
      .eq("user_id", userId)
      .order("id", { ascending: true })
      .limit(TAMANHO_PAGINA);
    if (ultimoId) query = query.gt("id", ultimoId);
    const { data: batch, error } = await query;
    if (error) throw new Error(`Falha ao paginar contatos: ${error.message}`);
    if (!batch || batch.length === 0) break;
    for (const row of batch as ContatoSms[]) {
      if (vistos.has(row.id)) continue;
      vistos.add(row.id);
      contatos.push(row);
    }
    ultimoId = (batch as ContatoSms[])[batch.length - 1].id;
    if (batch.length < TAMANHO_PAGINA) break;
  }
  return contatos;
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

    // EF-7: falha de leitura de contatos precisa abortar, nao virar campanha
    // vazia ou parcial com status "sent".
    // Quem pediu para sair, por qualquer caminho, não entra na campanha. Sem a resposta do banco, a campanha não sai:
    // volta a como estava, para tentar de novo.
    let todos: ContatoSms[], bloqueados: Map<string, string>;
    try {
      todos = await carregarContatosSms(admin, userId);
      bloqueados = await bloqueadosParaEnvio(admin, todos.map((c) => c.id), "sms");
    } catch (erro) {
      console.error("send-sms-campaign:", (erro as Error).message);
      const { error: voltaErr } = await admin.from("sms_campaigns").update({ status: campaign.scheduled_at ? "scheduled" : "draft" }).eq("id", campaignId).eq("status", "sending");
      if (voltaErr) console.error("send-sms-campaign: a campanha ficou em envio:", voltaErr.message);
      return new Response(JSON.stringify({ error: "Não foi possível conferir quem pode receber. Nada foi enviado" }), { status: 503, headers: { ...cors, "Content-Type": "application/json" } });
    }
    const contacts = todos.filter((c) => !bloqueados.has(c.id));
    if (bloqueados.size > 0) console.log(`send-sms-campaign: ${bloqueados.size} contato(s) fora por pedido de saida`);

    const { data: optOuts, error: optOutErr } = await admin
      .from("sms_opt_outs").select("phone").eq("user_id", userId);
    if (optOutErr) throw new Error(`Falha ao ler opt-outs: ${optOutErr.message}`);

    // MKT-002: `user_id` e `phone_number` sao NOT NULL sem default em
    // sms_campaign_recipients. Sem as duas o insert responde 23502 e NENHUM
    // destinatario entra — era por isso que a campanha terminava "failed" sem
    // explicacao. `phone` e a coluna legada, nullable, e segue preenchida
    // porque outras leituras deste arquivo ainda a usam.
    // Ha um indice unico (campaign_id, phone_number) alem do
    // (campaign_id, contact_id): dois contatos com o mesmo telefone
    // normalizado derrubariam o lote inteiro, entao o primeiro ganha a vaga.
    const recipientRows = montarDestinatarios(
      contacts,
      (optOuts || []).map((o: { phone: string }) => o.phone),
      campaignId,
      userId,
    );
    const renderedByContact = new Map<string, string>(
      contacts.map((c) => [c.id, renderTemplate(campaign.message, {
        first_name: c.first_name || "",
        last_name: c.last_name || "",
        full_name: `${c.first_name || ""} ${c.last_name || ""}`.trim(),
      })]),
    );

    if (recipientRows.length === 0) {
      await admin.from("sms_campaigns").update({ status: "failed", total_recipients: 0 }).eq("id", campaignId);
      return new Response(JSON.stringify({ error: "No valid recipients" }), { status: 400, headers: { ...cors, "Content-Type": "application/json" } });
    }

    // O resultado deste upsert era descartado: com o insert falhando, a funcao
    // seguia, lia 0 destinatarios e marcava a campanha como "failed" sem dizer
    // por que. Agora o erro para a execucao e aparece no status.
    // EF-7: 1001 destinatarios num unico payload estouram o corpo que o
    // PostgREST aceita e o upsert inteiro falhava. Em lotes, uma falha so
    // aborta depois de tentar todos e a mensagem aponta o que ficou de fora.
    let erroDestinatarios: string | null = null;
    for (const lote of emLotes(recipientRows)) {
      const { error } = await admin
        .from("sms_campaign_recipients")
        .upsert(lote, { onConflict: "campaign_id,contact_id", ignoreDuplicates: true });
      if (error) { erroDestinatarios = error.message; break; }
    }
    if (erroDestinatarios) {
      console.error("send-sms-campaign: falha ao gravar destinatarios:", erroDestinatarios);
      // `sms_campaigns` nao tem coluna de mensagem de erro (conferido no banco),
      // entao o motivo vai no log e na resposta — criar a coluna seria migration.
      await admin.from("sms_campaigns").update({
        status: "failed",
        total_recipients: 0,
      }).eq("id", campaignId);
      return new Response(
        JSON.stringify({ error: `Falha ao gravar destinatarios: ${erroDestinatarios}` }),
        { status: 500, headers: { ...cors, "Content-Type": "application/json" } },
      );
    }

    // EF-7: a contagem vem do banco, nao da memoria. `ignoreDuplicates` nao
    // informa quantas linhas entraram; `total_recipients` era o tamanho do
    // array montado e mentia quando parte ja existia (reexecucao da campanha).
    const { count: totalGravados } = await admin
      .from("sms_campaign_recipients")
      .select("id", { count: "exact", head: true })
      .eq("campaign_id", campaignId);
    const totalReal = totalGravados ?? recipientRows.length;

    await admin.from("sms_campaigns").update({
      status: "sending",
      total_recipients: totalReal,
      cost_estimate_cents: totalReal * 5, // ~ R$ 0,05 estimativa
    }).eq("id", campaignId);

    // Try Twilio gateway send (best-effort)
    const LOVABLE_API_KEY = Deno.env.get("LOVABLE_API_KEY");
    const TWILIO_API_KEY = Deno.env.get("TWILIO_API_KEY");
    const fromNumber = campaign.sender_id;

    const canSend = !!(LOVABLE_API_KEY && TWILIO_API_KEY && fromNumber);
    let sent = 0, failed = 0;
    let persistError: string | null = null;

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
        // Destinatário gravado numa tentativa anterior e que saiu desde então.
        if (!renderedByContact.has(r.contact_id)) {
          failedRows.push({ id: r.id, status: "failed", error_message: "Contato fora do envio: pediu para não receber ou foi arquivado", failed_at: now });
          failed++;
          continue;
        }
        const body = renderedByContact.get(r.contact_id)!;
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

      // Batch-write all outcomes after the loop. Antes o resultado do Promise.all
      // era descartado: se a gravacao falhasse, a campanha respondia sucesso com
      // destinatarios sem status no banco.
      // EDGE-033: update por id. O upsert com a linha parcial vira INSERT e o
      // banco recusa com 23502 (campaign_id/user_id/phone_number NOT NULL).
      const gravacoes = await Promise.all(
        planejarPatches([...sentRows, ...failedRows]).map((p) =>
          admin.from("sms_campaign_recipients").update(p.valor).in("id", p.ids)
        ),
      );
      for (const g of gravacoes) {
        if (g.error) {
          console.error("send-sms-campaign: falha ao gravar o status dos destinatarios:", g.error.message);
          persistError = persistError ?? g.error.message;
        }
      }
    }

    const finalStatus = sent > 0 ? "sent" : "failed";
    await admin.from("sms_campaigns").update({
      status: finalStatus,
      total_sent: sent,
      total_failed: failed,
      sent_at: new Date().toISOString(),
    }).eq("id", campaignId);

    return new Response(JSON.stringify({ success: true, sent, failed, total: totalReal, providerConfigured: canSend, ...(persistError ? { persist_error: persistError } : {}) }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error("send-sms-campaign error:", e);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500, headers: { ...cors, "Content-Type": "application/json" },
    });
  }
});
