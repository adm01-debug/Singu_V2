/**
 * Tipos e validação (Zod) das RPCs da carteira do vendedor. Nomes de situação novos
 * (regras.md, 06/12/2026): ativo / ex-cliente / prospect — "inativo" foi aposentado.
 */
import { z } from 'zod';

const nullableInt = z.number().int().nullable();
const nullableText = z.string().nullable();

export const SituacaoClienteSchema = z.enum(['ATIVO', 'EX_CLIENTE', 'PROSPECT', 'SEM_DADOS_COMPRA']);
export type SituacaoCliente = z.infer<typeof SituacaoClienteSchema>;

export const SaidaTipoSchema = z.enum(['RODIZIO', 'VALIDACAO_IC']).nullable();

const situacaoCampos = {
  situacao: SituacaoClienteSchema,
  dias_sem_compra: nullableInt,
  dias_na_carteira: nullableInt,
  protegida: z.boolean(),
  protecao_expira_em: nullableText,
  saida_em: nullableText,
  dias_para_sair: nullableInt,
  saida_tipo: SaidaTipoSchema,
  rodizio_trava: nullableText,
};

export const CarteiraSeloSchema = z.object({
  company_id: z.string(),
  customer_id: z.string(),
  eh_sua: z.boolean(),
  ...situacaoCampos,
});
export type CarteiraSelo = z.infer<typeof CarteiraSeloSchema>;

export const MinhaCarteiraLinhaSchema = z.object({
  customer_id: z.string(),
  company_id: z.string(),
  nome: nullableText,
  ...situacaoCampos,
  total_count: z.coerce.number(),
});
export type MinhaCarteiraLinha = z.infer<typeof MinhaCarteiraLinhaSchema>;

export const VagasSchema = z.object({
  status: z.string(),
  vendedor_vinculado: z.boolean().optional(),
  usadas: z.coerce.number().optional(),
  max: z.coerce.number().optional(),
});
export type Vagas = z.infer<typeof VagasSchema>;

/** Retorno padrão das RPCs de escrita: { status, code?, message?, ... }. */
export const RpcResultadoSchema = z.object({
  status: z.string(),
  code: z.string().optional(),
  message: z.string().optional(),
  expira_em: z.string().optional(),
  vagas_usadas: z.number().optional(),
  vagas_max: z.number().optional(),
}).passthrough();
export type RpcResultado = z.infer<typeof RpcResultadoSchema>;

export const VereditoSchema = z.enum(['NAO_CADASTRADA', 'SUA', 'DE_OUTRO_VENDEDOR', 'SEM_RESPONSAVEL', 'FORA_DO_PERFIL']);
export type Veredito = z.infer<typeof VereditoSchema>;

export const PesquisaResultadoSchema = z.object({
  veredito: VereditoSchema,
  company_id: z.string().optional(),
  nome: z.string().optional(),
});
export type PesquisaResultado = z.infer<typeof PesquisaResultadoSchema>;

export const PesquisaRespostaSchema = z.discriminatedUnion('status', [
  z.object({
    status: z.literal('success'),
    tipo: z.enum(['CNPJ', 'NOME']),
    cnpj: z.string().nullable().optional(),
    resultados: z.array(PesquisaResultadoSchema),
  }),
  z.object({ status: z.literal('error'), code: z.string(), message: z.string().optional() }),
]);
export type PesquisaResposta = z.infer<typeof PesquisaRespostaSchema>;

export const ProtecaoGestorSchema = z.object({
  protecao_id: z.string(),
  customer_id: z.string(),
  company_id: nullableText,
  empresa: nullableText,
  vendedor_id: nullableInt,
  vendedor_nome: nullableText,
  protegida_em: z.string(),
  expira_em: z.string(),
  encerrada_em: nullableText,
  motivo_fim: z.enum(['COMPROU', 'VENCEU', 'RETIRADA']).nullable(),
});
export type ProtecaoGestor = z.infer<typeof ProtecaoGestorSchema>;

export const AlertaCarteiraSchema = z.object({
  tipo: z.enum(['SAIDA', 'PRIMEIRO_CONTATO']),
  customer_id: z.string(),
  company_id: nullableText,
  empresa: nullableText,
  vendedor_id: nullableInt,
  vendedor_nome: nullableText,
  dias: z.number().int(),
  marco: z.number().int(),
  data_referencia: nullableText,
  rodizio_trava: nullableText,
});
export type AlertaCarteira = z.infer<typeof AlertaCarteiraSchema>;

export const ValidacaoIcSchema = z.object({
  validacao_id: z.string(),
  customer_id: z.string(),
  company_id: z.string(),
  empresa: nullableText,
  cnpj: nullableText,
  vendedor_nome: nullableText,
  entrou_em: z.string(),
  prazo: z.string(),
  dias_para_prazo: z.number().int(),
  atrasada: z.boolean(),
  status: z.enum(['PENDENTE', 'APROVADA', 'REPROVADA', 'CANCELADA']),
  motivo: nullableText,
  decidido_em: nullableText,
});
export type ValidacaoIc = z.infer<typeof ValidacaoIcSchema>;
