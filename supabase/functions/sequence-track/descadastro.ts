/**
 * Descadastro de campanha de e-mail. O id do destinatário (UUID aleatório) é a credencial:
 * só quem recebeu o e-mail o conhece. Só o POST altera dados, para que o pré-carregamento de
 * links pelo provedor de e-mail não descadastre ninguém.
 */
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** false = link inválido. Lança em falha de banco, para a pessoa poder tentar de novo. */
export async function descadastrar(db: SupabaseClient, recipientId: string): Promise<boolean> {
  if (!UUID.test(recipientId)) return false;
  const { data: d, error } = await db.from("campaign_recipients")
    .select("id, user_id, contact_id, campaign_id, email, status").eq("id", recipientId).maybeSingle();
  if (error) throw new Error(error.message);
  if (!d) return false;
  if (d.status === "unsubscribed") return true;

  // A revogação vem primeiro: é ela que o envio consulta, e um novo clique a refaz se falhar.
  if (d.contact_id) {
    const { error: erroConsentimento } = await db.from("crm_consent_audit_logs").insert({
      user_id: d.user_id,
      contact_id: d.contact_id,
      consent_type: "marketing_email",
      status: "revoked",
      source: "email_unsubscribe",
      platform: "email",
      metadata: { email: String(d.email).toLowerCase(), campaign_id: d.campaign_id },
    });
    if (erroConsentimento) throw new Error(erroConsentimento.message);
  }
  const { error: erroStatus } = await db.from("campaign_recipients").update({ status: "unsubscribed" }).eq("id", d.id);
  if (erroStatus) throw new Error(erroStatus.message);

  const { count, error: erroContagem } = await db.from("campaign_recipients")
    .select("id", { count: "exact", head: true }).eq("campaign_id", d.campaign_id).eq("status", "unsubscribed");
  if (erroContagem) throw new Error(erroContagem.message);
  const { error: erroTotal } = await db.from("email_campaigns")
    .update({ total_unsubscribed: count ?? 0 }).eq("id", d.campaign_id);
  if (erroTotal) console.error("descadastro: falha ao atualizar o total:", erroTotal.message);
  return true;
}

/**
 * GET leva à página de confirmação. POST descadastra: `origem=pagina` volta para a página;
 * sem ela é o one-click do provedor (RFC 8058), que exige 200 sem redirecionamento.
 */
export async function responderDescadastro(req: Request, db: SupabaseClient, appUrl: string): Promise<Response> {
  const url = new URL(req.url);
  const id = url.searchParams.get("t") ?? "";
  const pagina = (ancora: string) => `${appUrl}/descadastro.html#${ancora}`;
  if (req.method !== "POST") {
    return new Response(null, { status: 302, headers: { Location: pagina(UUID.test(id) ? id : "erro") } });
  }
  let status: number;
  try {
    status = await descadastrar(db, id) ? 200 : 404;
  } catch (e) {
    console.error("descadastro:", e instanceof Error ? e.message : e);
    status = 500;
  }
  if (url.searchParams.get("origem") === "pagina") {
    return new Response(null, { status: 303, headers: { Location: pagina(status === 200 ? "ok" : "erro") } });
  }
  return new Response(status === 200 ? "Descadastrado." : "Não foi possível descadastrar.", { status });
}
