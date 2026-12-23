import { createClient } from "npm:@supabase/supabase-js@2";
import { guardBody, handleCorsAndMethod, jsonError, jsonOk, withAuth } from "../_shared/auth.ts";
import { isAdmin } from "../_shared/admin-guard.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { AcaoSistemaSchema, type AcaoSistema } from "../_shared/sistema-admin-schema.ts";
import { tracedLogger } from "../_shared/tracing.ts";

const log = tracedLogger("sistema-admin", "sistema-admin");

const limiter = rateLimit({ windowMs: 60_000, max: 10 });

function chamada(a: AcaoSistema): { fn: string; args: Record<string, unknown> } {
  switch (a.acao) {
    case "verificar_sla": return { fn: "check_sla_violations", args: {} };
    case "alertas_inatividade": return { fn: "generate_inactivity_alerts", args: { p_threshold_days: a.dias } };
    case "oportunidades_cross_sell": return { fn: "identify_cross_sell_opportunities", args: { p_limit: a.limite } };
    case "oportunidades_upsell": return { fn: "identify_upsell_opportunities", args: { p_limit: a.limite } };
    case "previsao_historica": return { fn: "generate_historical_forecast", args: { p_months_ahead: a.meses } };
    case "duplicatas_cnpj": return { fn: "find_duplicate_companies_by_cnpj", args: {} };
    case "normalizar_cnpj": return { fn: "normalize_cnpj_numbers", args: { p_dry_run: a.simular } };
    case "processar_acoes_agendadas": return { fn: "process_scheduled_actions", args: { p_batch_size: a.lote } };
    case "limpar_notificacoes": return { fn: "cleanup_old_notifications", args: { p_days_old: a.dias } };
    case "limpar_auditoria": return { fn: "cleanup_old_audit_logs", args: { p_days_to_keep: a.dias } };
    case "limpar_orfaos": return { fn: "cleanup_orphan_data", args: {} };
    case "verificacao_parceiros": {
      const p = a.parceiro === "transportadora" ? "carrier" : "supplier";
      const fn = { completa: `fn_${p}_cron_endpoint`, diaria: `fn_${p}_daily_check`, homologacao: `fn_check_${p}_homologation_expiry`, scores: `fn_check_${p}_score_alerts` }[a.etapa];
      return { fn, args: {} };
    }
    case "atualizar_status_whatsapp": return { fn: "update_whatsapp_status", args: { p_whatsapp_id: a.whatsapp_id, p_status: a.status } };
    case "executar_automacao": return { fn: "execute_automation_v2", args: { p_rule_id: a.regra_id, p_entity_type: a.entidade_tipo, p_entity_id: a.entidade_id, p_input_data: {} } };
    case "retencao_dados": return { fn: "apply_retention_policies", args: { p_dry_run: a.simular } };
    case "lgpd_exportar": return { fn: "export_customer_data_lgpd", args: { p_company_id: a.empresa_id } };
    case "lgpd_anonimizar": return { fn: "anonymize_customer_data_lgpd", args: { p_company_id: a.empresa_id, p_reason: a.motivo } };
    case "ajustar_estoque": return { fn: "update_product_stock", args: { p_product_id: a.produto_id, p_qty_change: a.variacao, p_reason: a.motivo } };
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

  if (!(await isAdmin(userId))) return jsonError("Apenas administradores podem executar rotinas do sistema", 403, req);

  const { body, error: bodyError } = await guardBody(req, 16 * 1024);
  if (bodyError) return bodyError;
  const parsed = AcaoSistemaSchema.safeParse(body);
  if (!parsed.success) return jsonError(parsed.error.issues[0]?.message ?? "Payload inválido", 400, req);

  const { fn, args } = chamada(parsed.data);
  try {
    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
      auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
    });
    const t0 = performance.now();
    const { data, error } = await admin.rpc(fn, args);
    if (error) {
      console.error(`sistema-admin ${fn} falhou:`, error.code, error.message);
      if (error.code === "23505") return jsonError("Registro duplicado", 409, req);
      if (error.code === "23514" || error.code === "22003" || error.code === "23503") return jsonError("Os dados informados não são aceitos pelo sistema", 422, req);
      return jsonError("Não foi possível concluir a rotina", 500, req);
    }
    const r = (data ?? null) as { error?: string; success?: boolean; message?: string } | null;
    if (r && typeof r === "object" && !Array.isArray(r) && (typeof r.error === "string" || r.success === false)) {
      return jsonError(r.error ?? r.message ?? "Rotina recusada", 422, req);
    }
    log.info(`sistema-admin: ${parsed.data.acao} por ${userId} em ${Math.round(performance.now() - t0)}ms`);
    return jsonOk({ acao: parsed.data.acao, resultado: data }, req);
  } catch (e) {
    console.error("sistema-admin erro:", e instanceof Error ? e.message : String(e));
    return jsonError("Internal server error", 500, req);
  }
});
