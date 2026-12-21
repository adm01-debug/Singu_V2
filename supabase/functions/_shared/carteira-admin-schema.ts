import { z } from "npm:zod@3.23.8";

const ID_INT4 = z.number().int().positive().max(2_147_483_647);
// grupos_economicos_tipo_check no banco
export const TIPOS_GRUPO = ["HOLDING", "COOPERATIVA_CREDITO", "COOPERATIVA_AGRO", "REDE_FRANQUIAS", "GRUPO_FAMILIAR", "GRUPO_EMPRESARIAL", "MATRIZ_FILIAIS"] as const;

/**
 * Ações administrativas de carteira/estrutura. As RPCs por trás (transfer_portfolio,
 * vincular_sdr_closer, encerrar_vinculo_sdr_closer, criar_grupo_economico, create_custom_field,
 * create_message_template, carteira_materializar_empresas) são
 * reservadas ao service role no banco;
 * a edge só as chama depois de confirmar o papel admin.
 */
const Base = z.discriminatedUnion("acao", [
  z.object({
    acao: z.literal("transferir_carteira"),
    de_vendedor_id: ID_INT4,
    para_vendedor_id: ID_INT4,
    company_ids: z.array(z.string().uuid()).min(1).max(500).optional(),
    confirmar_carteira_inteira: z.boolean().optional(),
  }),
  z.object({
    acao: z.literal("vincular_sdr_closer"),
    sdr_id: ID_INT4,
    sdr_nome: z.string().trim().min(2).max(120),
    closer_id: ID_INT4,
    closer_nome: z.string().trim().min(2).max(120),
  }),
  z.object({
    acao: z.literal("encerrar_vinculo_sdr_closer"),
    sdr_id: ID_INT4,
    closer_id: ID_INT4,
  }),
  z.object({
    acao: z.literal("criar_grupo_economico"),
    nome: z.string().trim().min(2).max(120),
    tipo: z.enum(TIPOS_GRUPO),
    descricao: z.string().trim().max(500).optional(),
  }),
  z.object({
    acao: z.literal("criar_campo_personalizado"),
    entidade: z.enum(["company", "contact", "deal", "proposal"]),
    nome_campo: z.string().trim().regex(/^[a-z][a-z0-9_]{1,39}$/, "Nome técnico: minúsculas, números e _ (2 a 40 caracteres)"),
    rotulo: z.string().trim().min(2).max(80),
    tipo: z.enum(["text", "number", "date", "boolean", "select", "multiselect", "url", "email", "phone"]),
    opcoes: z.array(z.string().trim().min(1).max(60)).max(30).optional(),
    obrigatorio: z.boolean().optional(),
  }),
  z.object({
    acao: z.literal("criar_modelo_mensagem"),
    nome: z.string().trim().min(2).max(120),
    conteudo: z.string().trim().min(5).max(4000),
    tipo: z.enum(["whatsapp", "email", "call", "meeting", "note"]),
  }),
  // A4-002: RPC reservada ao service role que cria a linha de carteira das empresas sem `customers`.
  z.object({ acao: z.literal("materializar_empresas_sem_cadastro") }),
]);

// zod 3: discriminatedUnion só aceita ZodObject; as regras entre campos ficam aqui.
export const AcaoSchema = Base.superRefine((v, ctx) => {
  if (v.acao === "criar_campo_personalizado") {
    const comLista = v.tipo === "select" || v.tipo === "multiselect";
    if (comLista && (v.opcoes?.length ?? 0) < 2) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Campos de seleção precisam de ao menos 2 opções" });
    }
    if (!comLista && (v.opcoes?.length ?? 0) > 0) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Opções só valem para campos de seleção" });
    }
    return;
  }
  if (v.acao !== "transferir_carteira") return;
  if (v.de_vendedor_id === v.para_vendedor_id) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Origem e destino precisam ser vendedores diferentes" });
  }
  if (v.company_ids === undefined && v.confirmar_carteira_inteira !== true) {
    ctx.addIssue({ code: z.ZodIssueCode.custom, message: "Para transferir a carteira inteira confirme com confirmar_carteira_inteira" });
  }
});

export type Acao = z.infer<typeof AcaoSchema>;
