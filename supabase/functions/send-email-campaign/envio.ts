/**
 * Envio dos destinatários pendentes de uma campanha de e-mail (FLX-01/G09/MKT-042).
 *
 * Claim sem DDL: o UPDATE condicional em `metadata->>claim` afeta a linha só para uma
 * execução; quem não afetou pula o destinatário. A reserva é feita um a um, logo antes do
 * envio, e a `Idempotency-Key` do Resend cobre a retomada de uma reserva abandonada.
 */
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import { fetchAllPages } from "../_shared/pagination.ts";
import type { ResendEmail } from "../_shared/resend.ts";

export const LIMITE_PADRAO = 50;
export const LIMITE_MAXIMO = 100;
const MAX_TENTATIVAS = 3;
const CLAIM_MINUTOS = 15;
/** O Resend só garante a Idempotency-Key por 24 h; depois disso reenviar duplicaria. */
const IDEMPOTENCIA_HORAS = 23;
/** Limite padrão do Resend: 2 requisições por segundo. */
const INTERVALO_MS = 600;

export interface Campanha {
  id: string;
  user_id: string;
  subject: string;
  content_html: string | null;
  content_text: string | null;
}

interface Destinatario {
  id: string;
  contact_id: string | null;
  email: string;
  metadata: Record<string, unknown> | null;
}

export interface Deps {
  db: SupabaseClient;
  enviar: (email: ResendEmail) => Promise<{ ok: true; id: string } | { ok: false; error: string; status?: number }>;
  /** Página pública (link do rodapé) e endpoint one-click (cabeçalho List-Unsubscribe). */
  appUrl: string;
  descadastroUrl: string;
  agora?: () => Date;
  pausa?: (ms: number) => Promise<void>;
}

export interface Resultado {
  campaignId: string;
  sent: number;
  failed: number;
  suppressed: number;
  pending: number;
  status: string;
  /** Preenchido quando o provedor recusou a conta ou o ritmo: a execução parou. */
  error?: string;
}

export function limiteDaExecucao(valor: string | undefined): number {
  const n = Number(valor);
  return Number.isInteger(n) && n > 0 ? Math.min(n, LIMITE_MAXIMO) : LIMITE_PADRAO;
}

const escapar = (s: string) =>
  s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

export function montarEmail(campanha: Campanha, destinatario: { id: string; email: string }, deps: Pick<Deps, "appUrl" | "descadastroUrl">): ResendEmail {
  const pagina = `${deps.appUrl}/descadastro.html#${destinatario.id}`;
  const rodape = `<p style="margin:24px 0;text-align:center;font-size:12px;color:#777;">Não quer mais receber estes e-mails? <a href="${pagina}">Descadastrar</a></p>`;
  const corpo = campanha.content_html || `<p>${escapar(campanha.content_text ?? "").replace(/\n/g, "<br/>")}</p>`;
  return {
    to: destinatario.email,
    subject: campanha.subject,
    html: corpo.includes("</body>") ? corpo.replace("</body>", () => `${rodape}</body>`) : corpo + rodape,
    ...(campanha.content_text ? { text: `${campanha.content_text}\n\nDescadastrar: ${pagina}` } : {}),
    idempotencyKey: `campaign-recipient/${destinatario.id}`,
    headers: {
      "List-Unsubscribe": `<${deps.descadastroUrl}?a=unsubscribe&t=${destinatario.id}>`,
      "List-Unsubscribe-Post": "List-Unsubscribe=One-Click",
    },
  };
}

async function candidatos(db: SupabaseClient, campaignId: string, limite: number, vencido: string): Promise<Destinatario[]> {
  const base = () => db.from("campaign_recipients").select("id, contact_id, email, metadata")
    .eq("campaign_id", campaignId).eq("status", "pending");
  const abandonados = await base().lt("metadata->>claim_at", vencido).order("id").limit(limite);
  if (abandonados.error) throw new Error(abandonados.error.message);
  const livres = await base().is("metadata->>claim", null).order("id").limit(limite);
  if (livres.error) throw new Error(livres.error.message);
  return [...abandonados.data as Destinatario[], ...livres.data as Destinatario[]].slice(0, limite);
}

type Consentimento = { contact_id: string; status: string; metadata: { email?: string } | null; created_at: string };

/**
 * Devolve o motivo para NÃO enviar, ou null. A última decisão de consentimento
 * `marketing_email` (link, ficha do contato) vale; sem decisão, um descadastro ou
 * bounce/reclamação anterior do mesmo endereço também suprime. A revogação vale para qualquer
 * cadastro com o mesmo e-mail; a autorização, só para o próprio contato do destinatário.
 */
async function carregarSupressao(db: SupabaseClient, dono: string, lote: Destinatario[]): Promise<(d: Destinatario) => string | null> {
  const ids = lote.flatMap((d) => d.contact_id ? [d.contact_id] : []);
  const emails = [...new Set(lote.flatMap((d) => [d.email, d.email.toLowerCase()]))];

  const contatos = await db.from("contacts").select("id, user_id, email, deleted_at").in("id", ids);
  if (contatos.error) throw new Error(contatos.error.message);
  const porId = new Map((contatos.data as { id: string; user_id: string; email: string | null; deleted_at: string | null }[]).map((c) => [c.id, c]));

  // Cadastros com o mesmo e-mail: a revogação feita na ficha de um deles vale para o endereço.
  const irmaos = await db.from("contacts").select("id, email").in("email", emails);
  if (irmaos.error) throw new Error(irmaos.error.message);
  const emailDe = new Map((irmaos.data as { id: string; email: string }[]).map((c) => [c.id, c.email.toLowerCase()]));

  const consentimentos = async (coluna: string, valores: string[]) =>
    await fetchAllPages<Consentimento>((de, ate) =>
      db.from("crm_consent_audit_logs").select("contact_id, status, metadata, created_at")
        .eq("consent_type", "marketing_email").in(coluna, valores).order("created_at", { ascending: false }).range(de, ate));
  const todos = [...new Set([...ids, ...emailDe.keys()])];
  const decisoes = [...await consentimentos("contact_id", todos), ...await consentimentos("metadata->>email", emails)]
    .sort((a, b) => b.created_at.localeCompare(a.created_at));

  const historico = await fetchAllPages<{ email: string; status: string }>((de, ate) =>
    db.from("campaign_recipients").select("email, status")
      .in("status", ["bounced", "complained", "unsubscribed"]).in("email", emails).order("id").range(de, ate));

  return (d) => {
    const email = d.email.toLowerCase();
    const contato = d.contact_id ? porId.get(d.contact_id) : undefined;
    // O destinatário é gravado pelo navegador: sem esta conferência a função viraria um
    // disparador de e-mail para qualquer endereço.
    if (!contato || contato.user_id !== dono || contato.email?.toLowerCase() !== email) return "contato não confere com o destinatário";
    if (contato.deleted_at) return "contato arquivado";
    const marcas = historico.filter((h) => h.email.toLowerCase() === email).map((h) => h.status);
    if (marcas.includes("bounced") || marcas.includes("complained")) return "endereço com devolução ou reclamação anterior";
    const decisao = decisoes.find((c) =>
      c.contact_id === d.contact_id || (c.status === "revoked" && (c.metadata?.email === email || emailDe.get(c.contact_id) === email)));
    if (decisao) return decisao.status === "revoked" ? "consentimento revogado" : null;
    return marcas.includes("unsubscribed") ? "descadastrado" : null;
  };
}

async function gravar(db: SupabaseClient, id: string, valores: Record<string, unknown>): Promise<void> {
  // `status = pending`: nunca sobrescreve um descadastro que chegou no meio do caminho.
  const { error } = await db.from("campaign_recipients").update(valores).eq("id", id).eq("status", "pending");
  if (error) throw new Error(`Falha ao gravar o destinatário ${id}: ${error.message}`);
}

async function reservar(db: SupabaseClient, d: Destinatario, metadata: Record<string, unknown>): Promise<boolean> {
  const update = db.from("campaign_recipients").update({ metadata }).eq("id", d.id).eq("status", "pending");
  const anterior = d.metadata?.claim;
  const { data, error } = await (typeof anterior === "string"
    ? update.eq("metadata->>claim", anterior)
    : update.is("metadata->>claim", null)).select("id");
  if (error) throw new Error(error.message);
  return (data?.length ?? 0) > 0;
}

/** Envia um destinatário. `parar` indica recusa da conta/ritmo, que valeria para todos. */
async function enviarUm(deps: Deps, campanha: Campanha, d: Destinatario, supressao: string | null, r: Resultado): Promise<{ parar: boolean }> {
  const agora = (deps.agora ?? (() => new Date()))();
  const primeira = String(d.metadata?.primeira_tentativa ?? agora.toISOString());
  const anteriores = Number(d.metadata?.tentativas ?? 0);
  const controle = { tentativas: anteriores + 1, primeira_tentativa: primeira };
  if (!await reservar(deps.db, d, { ...controle, claim: crypto.randomUUID(), claim_at: agora.toISOString() })) return { parar: false };

  if (supressao) {
    await gravar(deps.db, d.id, { status: "failed", bounce_reason: `Não enviado: ${supressao}` });
    r.suppressed++;
    return { parar: false };
  }
  if (agora.getTime() - Date.parse(primeira) > IDEMPOTENCIA_HORAS * 3_600_000) {
    await gravar(deps.db, d.id, { status: "failed", bounce_reason: "Envio interrompido: confira no Resend antes de reenviar" });
    r.failed++;
    return { parar: false };
  }

  const envio = await deps.enviar(montarEmail(campanha, d, deps))
    .catch((e) => ({ ok: false as const, error: e instanceof Error ? e.message : "falha de rede", status: undefined }));
  if (envio.ok) {
    await gravar(deps.db, d.id, { status: "sent", sent_at: agora.toISOString(), bounce_reason: null, metadata: { ...controle, provider_message_id: envio.id } });
    r.sent++;
    return { parar: false };
  }
  // 401/403 (chave ou domínio) e 429 não são culpa do destinatário: devolve como estava, sem
  // gastar tentativa nem abrir a janela de 23 h (nada saiu, então não há o que duplicar).
  if (envio.status === 401 || envio.status === 403 || envio.status === 429) {
    const anterior = { ...d.metadata };
    delete anterior.claim;
    delete anterior.claim_at;
    await gravar(deps.db, d.id, { metadata: anterior });
    r.error = envio.error;
    return { parar: true };
  }
  const transitorio = envio.status === undefined || envio.status >= 500 || envio.status === 409;
  if (transitorio && controle.tentativas < MAX_TENTATIVAS) {
    await gravar(deps.db, d.id, { bounce_reason: envio.error, metadata: controle });
  } else {
    await gravar(deps.db, d.id, { status: "failed", bounce_reason: envio.error, metadata: controle });
    r.failed++;
  }
  return { parar: false };
}

async function contar(db: SupabaseClient, campaignId: string, status?: string): Promise<number> {
  let query = db.from("campaign_recipients").select("id", { count: "exact", head: true }).eq("campaign_id", campaignId);
  if (status) query = query.eq("status", status);
  const { count, error } = await query;
  if (error) throw new Error(error.message);
  return count ?? 0;
}

/** Atualiza os totais e encerra a campanha quando não sobra pendente. */
async function fecharContagem(deps: Deps, r: Resultado): Promise<void> {
  const [total, pendentes, falhos] = await Promise.all([
    contar(deps.db, r.campaignId), contar(deps.db, r.campaignId, "pending"), contar(deps.db, r.campaignId, "failed"),
  ]);
  const enviados = total - pendentes - falhos;
  r.pending = pendentes;
  r.status = pendentes > 0 ? "sending" : enviados > 0 ? "sent" : "failed";
  const { error } = await deps.db.from("email_campaigns").update({
    total_sent: enviados,
    status: r.status,
    ...(r.status === "sent" ? { sent_at: (deps.agora ?? (() => new Date()))().toISOString() } : {}),
  }).eq("id", r.campaignId).eq("status", "sending");
  if (error) throw new Error(error.message);
}

/** Processa até `limite` destinatários pendentes de uma campanha em `sending`. */
export async function processarCampanha(deps: Deps, campanha: Campanha, limite: number): Promise<Resultado> {
  const r: Resultado = { campaignId: campanha.id, sent: 0, failed: 0, suppressed: 0, pending: 0, status: "sending" };
  const agora = (deps.agora ?? (() => new Date()))();
  const vencido = new Date(agora.getTime() - CLAIM_MINUTOS * 60_000).toISOString();
  const lote = await candidatos(deps.db, campanha.id, limite, vencido);
  if (lote.length > 0) {
    const supressao = await carregarSupressao(deps.db, campanha.user_id, lote);
    const pausa = deps.pausa ?? ((ms: number) => new Promise<void>((ok) => setTimeout(ok, ms)));
    for (const d of lote) {
      const antes = r.sent;
      if ((await enviarUm(deps, campanha, d, supressao(d), r)).parar) break;
      if (r.sent > antes) await pausa(INTERVALO_MS);
    }
  }
  await fecharContagem(deps, r);
  return r;
}
