import { z } from "npm:zod@3.23.8";

/**
 * Rotinas de manutenção reservadas ao service role no banco (check_sla_violations,
 * generate_inactivity_alerts, identify_*_opportunities, generate_historical_forecast,
 * find_duplicate_companies_by_cnpj, normalize_cnpj_numbers, process_scheduled_actions,
 * cleanup_*, update_product_stock). A edge só as chama
 * depois de confirmar o papel admin; as destrutivas exigem `confirmar: true`.
 */
const Base = z.discriminatedUnion("acao", [
  z.object({ acao: z.literal("verificar_sla") }),
  z.object({ acao: z.literal("alertas_inatividade"), dias: z.number().int().min(7).max(365) }),
  z.object({ acao: z.literal("oportunidades_cross_sell"), limite: z.number().int().min(1).max(500) }),
  z.object({ acao: z.literal("oportunidades_upsell"), limite: z.number().int().min(1).max(500) }),
  z.object({ acao: z.literal("previsao_historica"), meses: z.number().int().min(1).max(24) }),
  z.object({ acao: z.literal("duplicatas_cnpj") }),
  z.object({ acao: z.literal("normalizar_cnpj"), simular: z.boolean(), confirmar: z.boolean().optional() }),
  z.object({ acao: z.literal("processar_acoes_agendadas"), lote: z.number().int().min(1).max(200) }),
  z.object({ acao: z.literal("limpar_notificacoes"), dias: z.number().int().min(30).max(3650), confirmar: z.boolean() }),
  z.object({ acao: z.literal("limpar_auditoria"), dias: z.number().int().min(90).max(3650), confirmar: z.boolean() }),
  z.object({ acao: z.literal("limpar_orfaos"), confirmar: z.boolean() }),
  z.object({
    acao: z.literal("verificacao_parceiros"),
    parceiro: z.enum(["transportadora", "fornecedor"]),
    etapa: z.enum(["completa", "diaria", "homologacao", "scores"]),
  }),
  z.object({
    acao: z.literal("atualizar_status_whatsapp"),
    whatsapp_id: z.string().trim().min(3).max(200),
    status: z.enum(["pending", "sent", "delivered", "read", "played", "failed"]),
  }),
  z.object({
    acao: z.literal("executar_automacao"),
    regra_id: z.string().uuid(),
    entidade_tipo: z.enum(["company", "contact", "deal", "interaction"]),
    entidade_id: z.string().uuid(),
  }),
  z.object({ acao: z.literal("retencao_dados"), simular: z.boolean(), confirmar: z.boolean().optional() }),
  z.object({ acao: z.literal("lgpd_exportar"), empresa_id: z.string().uuid() }),
  z.object({
    acao: z.literal("lgpd_anonimizar"),
    empresa_id: z.string().uuid(),
    motivo: z.string().trim().min(5).max(200),
    confirmar: z.boolean(),
  }),
  z.object({
    acao: z.literal("ajustar_estoque"),
    produto_id: z.string().uuid(),
    variacao: z.number().int().min(-100000).max(100000),
    motivo: z.string().trim().min(5).max(200),
  }),
]);

// zod 3: discriminatedUnion só aceita ZodObject; as regras entre campos ficam aqui.
export const AcaoSistemaSchema = Base.superRefine((v, ctx) => {
  const destrutiva = v.acao === "limpar_notificacoes" || v.acao === "limpar_auditoria" || v.acao === "limpar_orfaos";
  if (destrutiva && v.confirmar !== true) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Esta limpeza apaga dados sem volta: confirme explicitamente" });
  }
  if (v.acao === "normalizar_cnpj" && !v.simular && v.confirmar !== true) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Para gravar a normalização de CNPJ confirme explicitamente (ou rode como simulação)" });
  }
  if (v.acao === "retencao_dados" && !v.simular && v.confirmar !== true) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Aplicar a retenção apaga dados vencidos sem volta: confirme explicitamente (ou rode como simulação)" });
  }
  if (v.acao === "lgpd_anonimizar" && v.confirmar !== true) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "A anonimização é irreversível: confirme explicitamente" });
  }
  if (v.acao === "ajustar_estoque" && v.variacao === 0) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "A variação de estoque não pode ser zero" });
  }
});

export type AcaoSistema = z.infer<typeof AcaoSistemaSchema>;
