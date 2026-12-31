// Worker de envio das campanhas de e-mail.
//  - Usuário (JWT): { campaignId } coloca a campanha em `sending` e envia o primeiro lote.
//  - Cron (x-cron-secret): continua as campanhas em `sending`.
// Nada sai sem os dois secrets explícitos: EMAIL_CAMPAIGNS_ENABLED="true" e RESEND_API_KEY.
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import {
  assertAccessAllowed, guardBody, handleCorsAndMethod, jsonError, jsonOk, requireCronSecretOrAuth,
} from "../_shared/auth.ts";
import { sendResendEmail } from "../_shared/resend.ts";
import { parseContract } from "../_shared/zod-contract.ts";
import { type Campanha, type Deps, limiteDaExecucao, processarCampanha, type Resultado } from "./envio.ts";
import { z } from "npm:zod@3.23.8";

const COLUNAS = "id, user_id, subject, content_html, content_text, status";
const ENVIAVEIS = ["draft", "scheduled", "paused", "sending"];
const DESATIVADO = "O envio de campanhas está desativado: falta configurar o serviço de e-mail.";

// Usuario manda `campaignId`; cron manda corpo vazio. O envelope 422 diz o campo.
const CorpoSchema = z.object({
  campaignId: z.string().regex(/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i, {
    message: "campaignId inválido",
  }).optional(),
});

const envioAtivo = () => Deno.env.get("EMAIL_CAMPAIGNS_ENABLED") === "true" && !!Deno.env.get("RESEND_API_KEY");

async function continuarTodas(deps: Deps, limite: number): Promise<Resultado[]> {
  const { data, error } = await deps.db.from("email_campaigns").select(COLUNAS)
    .eq("status", "sending").order("updated_at", { ascending: true }).limit(10);
  if (error) throw new Error(error.message);
  const resultados: Resultado[] = [];
  let resta = limite;
  for (const campanha of data as Campanha[]) {
    if (resta <= 0) break;
    const r = await processarCampanha(deps, campanha, resta);
    resultados.push(r);
    if (r.error) break;
    resta -= r.sent + r.failed + r.suppressed;
  }
  return resultados;
}

async function iniciar(req: Request, deps: Deps, userId: string, campaignId: string, limite: number): Promise<Response> {
  const db: SupabaseClient = deps.db;
  const { data: campanha, error } = await db.from("email_campaigns").select(COLUNAS)
    .eq("id", campaignId).eq("user_id", userId).maybeSingle();
  if (error) throw new Error(error.message);
  if (!campanha) return jsonError("Campanha não encontrada", 404, req);
  if (!ENVIAVEIS.includes(campanha.status)) return jsonError("Esta campanha já foi encerrada", 409, req);
  if (!campanha.content_html && !campanha.content_text) return jsonError("A campanha está sem conteúdo", 400, req);

  const { count, error: erroContagem } = await db.from("campaign_recipients")
    .select("id", { count: "exact", head: true }).eq("campaign_id", campaignId).eq("status", "pending");
  if (erroContagem) throw new Error(erroContagem.message);
  if (!count && campanha.status !== "sending") return jsonError("Prepare os destinatários antes de enviar", 400, req);

  const { data: marcada, error: erroStatus } = await db.from("email_campaigns").update({ status: "sending" })
    .eq("id", campaignId).eq("user_id", userId).in("status", ENVIAVEIS).select("id");
  if (erroStatus) throw new Error(erroStatus.message);
  if (!marcada?.length) return jsonError("Esta campanha já foi encerrada", 409, req);

  return jsonOk({ enabled: true, ...await processarCampanha(deps, campanha as Campanha, limite) }, req);
}

Deno.serve(async (req) => {
  const metodo = handleCorsAndMethod(req);
  if (metodo) return metodo;

  const caller = await requireCronSecretOrAuth(req);
  if (caller instanceof Response) return caller;
  if (caller.userId) {
    const recusa = await assertAccessAllowed(caller.userId, req);
    if (recusa) return recusa;
  }
  if (!envioAtivo()) {
    return caller.userId ? jsonError(DESATIVADO, 503, req) : jsonOk({ enabled: false }, req);
  }

  const { body, error: corpoInvalido } = await guardBody(req, 4 * 1024);
  if (corpoInvalido) return corpoInvalido;

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const deps: Deps = {
      db: createClient(supabaseUrl, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } }),
      enviar: sendResendEmail,
      appUrl: new URL(Deno.env.get("APP_PUBLIC_URL") || "https://singu-v2.vercel.app").origin,
      descadastroUrl: `${supabaseUrl}/functions/v1/sequence-track`,
    };
    const limite = limiteDaExecucao(Deno.env.get("EMAIL_CAMPAIGNS_BATCH_LIMIT"));
    if (!caller.userId) return jsonOk({ enabled: true, campaigns: await continuarTodas(deps, limite) }, req);

    const parsed = parseContract(CorpoSchema, body, req);
    if (parsed instanceof Response) return parsed;
    const campaignId = parsed.data.campaignId;
    if (!campaignId) return jsonError("campaignId inválido", 400, req);
    return await iniciar(req, deps, caller.userId, campaignId, limite);
  } catch (e) {
    console.error("send-email-campaign:", e instanceof Error ? e.message : e);
    return jsonError("Falha ao enviar a campanha", 500, req);
  }
});
