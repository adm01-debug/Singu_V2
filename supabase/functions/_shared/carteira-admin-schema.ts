import { z } from "npm:zod@3.23.8";

/**
 * Ações administrativas de carteira/estrutura. As RPCs por trás (transfer_portfolio,
 * vincular_sdr_closer, encerrar_vinculo_sdr_closer, criar_grupo_economico) são
 * reservadas ao service role no banco; a edge só as chama depois de confirmar o papel admin.
 */
const Base = z.discriminatedUnion("acao", [
  z.object({
    acao: z.literal("transferir_carteira"),
    de_vendedor_id: z.number().int().positive(),
    para_vendedor_id: z.number().int().positive(),
    company_ids: z.array(z.string().uuid()).min(1).max(500).optional(),
    confirmar_carteira_inteira: z.boolean().optional(),
  }),
  z.object({
    acao: z.literal("vincular_sdr_closer"),
    sdr_id: z.number().int().positive(),
    sdr_nome: z.string().trim().min(2).max(120),
    closer_id: z.number().int().positive(),
    closer_nome: z.string().trim().min(2).max(120),
  }),
  z.object({
    acao: z.literal("encerrar_vinculo_sdr_closer"),
    sdr_id: z.number().int().positive(),
    closer_id: z.number().int().positive(),
  }),
  z.object({
    acao: z.literal("criar_grupo_economico"),
    nome: z.string().trim().min(2).max(120),
    tipo: z.string().trim().max(60).optional(),
    descricao: z.string().trim().max(500).optional(),
  }),
]);

// zod 3: discriminatedUnion só aceita ZodObject; as regras entre campos ficam aqui.
export const AcaoSchema = Base.superRefine((v, ctx) => {
  if (v.acao !== "transferir_carteira") return;
  if (v.de_vendedor_id === v.para_vendedor_id) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Origem e destino precisam ser vendedores diferentes" });
  }
  if (v.company_ids === undefined && v.confirmar_carteira_inteira !== true) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Para transferir a carteira inteira confirme com confirmar_carteira_inteira" });
  }
});

export type Acao = z.infer<typeof AcaoSchema>;
