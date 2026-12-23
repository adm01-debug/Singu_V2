import { createClient } from "npm:@supabase/supabase-js@2";
import { guardBody, handleCorsAndMethod, jsonError, jsonOk, withAuth } from "../_shared/auth.ts";
import { isAdmin } from "../_shared/admin-guard.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { AcaoSchema, type Acao } from "../_shared/carteira-admin-schema.ts";
import { tracedLogger } from "../_shared/tracing.ts";

const log = tracedLogger("carteira-admin", "carteira-admin");

const limiter = rateLimit({ windowMs: 60_000, max: 20 });

function chamada(a: Acao): { fn: string; args: Record<string, unknown> } {
  switch (a.acao) {
    case "transferir_carteira":
      return { fn: "transfer_portfolio", args: {
        p_from_vendedor_id: a.de_vendedor_id, p_to_vendedor_id: a.para_vendedor_id, p_company_ids: a.company_ids ?? null,
      } };
    case "vincular_sdr_closer":
      return { fn: "vincular_sdr_closer", args: {
        p_sdr_id: a.sdr_id, p_sdr_nome: a.sdr_nome, p_closer_id: a.closer_id, p_closer_nome: a.closer_nome,
      } };
    case "encerrar_vinculo_sdr_closer":
      return { fn: "encerrar_vinculo_sdr_closer", args: { p_sdr_id: a.sdr_id, p_closer_id: a.closer_id } };
    case "criar_grupo_economico":
      return { fn: "criar_grupo_economico", args: { p_nome: a.nome, p_tipo: a.tipo, p_descricao: a.descricao } };
    case "criar_campo_personalizado":
      return { fn: "create_custom_field", args: {
        p_entity_type: a.entidade, p_field_name: a.nome_campo, p_field_label: a.rotulo, p_field_type: a.tipo,
        p_options: a.opcoes ?? null, p_is_required: a.obrigatorio ?? false,
      } };
    case "criar_modelo_mensagem":
      return { fn: "create_message_template", args: { p_name: a.nome, p_content: a.conteudo, p_type: a.tipo } };
    case "materializar_empresas_sem_cadastro":
      // Lote default de 500: 10.861 linhas de uma vez estouram o statement_timeout de 2 min.
      return { fn: "carteira_materializar_empresas", args: { p_limite: 500 } };
  }
}

Deno.serve(async (req) => {
  const pre = handleCorsAndMethod(req);
  if (pre) return pre;

  const auth = await withAuth(req);
  if (auth instanceof Response) return auth;
  const userId = auth as string;

  const rl = await limiter.checkAsync(userId, req);
  if (rl) return rl;

  if (!(await isAdmin(userId))) return jsonError("Apenas administradores podem alterar carteira e estrutura comercial", 403, req);

  const { body, error: bodyError } = await guardBody(req, 64 * 1024);
  if (bodyError) return bodyError;
  const parsed = AcaoSchema.safeParse(body);
  if (!parsed.success) return jsonError(parsed.error.issues[0]?.message ?? "Payload inválido", 400, req);

  const { fn, args } = chamada(parsed.data);
  try {
    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
      auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
    });
    const { data, error } = await admin.rpc(fn, args);
    if (error) {
      console.error(`carteira-admin ${fn} falhou:`, error.code, error.message);
      if (error.code === "23505") return jsonError("Já existe um registro com esse nome", 409, req);
      if (error.code === "23514" || error.code === "22003" || error.code === "23503") return jsonError("Os dados informados não são aceitos pelo sistema", 422, req);
      return jsonError("Não foi possível concluir a operação", 500, req);
    }
    if (data === false) return jsonError("Operação recusada: o registro ou o campo não existe", 422, req);
    const r = (data ?? {}) as { status?: string; success?: boolean; message?: string };
    if (parsed.data.acao === "transferir_carteira" && (data as { clientes_transferidos?: number } | null)?.clientes_transferidos === 0) {
      return jsonError("Nenhum cliente foi transferido: confira se o vendedor de origem tem carteira", 422, req);
    }
    if (r.status === "error" || r.success === false) return jsonError(r.message ?? "Operação recusada", 422, req);
    log.info(`carteira-admin: ${parsed.data.acao} por ${userId}`);
    return jsonOk({ acao: parsed.data.acao, resultado: data }, req);
  } catch (e) {
    console.error("carteira-admin erro:", e instanceof Error ? e.message : String(e));
    return jsonError("Internal server error", 500, req);
  }
});
