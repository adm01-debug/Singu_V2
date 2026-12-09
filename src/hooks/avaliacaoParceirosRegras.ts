import { z } from 'zod';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import type { TipoParceiro } from '@/hooks/useParceiros';

/**
 * Regras de negócio da avaliação, homologação e suspensão de fornecedores e transportadoras.
 * Espelham as RPCs `fn_avaliar_*`, `fn_homologar_*` e `fn_suspend_*` do banco; o que o banco
 * não valida (tamanho de texto, justificativa de decisões sensíveis, espaços em branco) é
 * validado aqui antes de chamar a RPC.
 */

export const NOTA_MIN = 1;
export const NOTA_MAX = 5;
export const MOTIVO_MIN_CARACTERES = 10;
export const REFERENCIA_MAX_CARACTERES = 120;
export const TEXTO_MAX_CARACTERES = 1000;

export interface CriterioAvaliacao {
  /** Chave usada no formulário. */
  campo: string;
  /** Nome do parâmetro da RPC. */
  parametro: string;
  label: string;
}

export const CRITERIOS_AVALIACAO: Record<TipoParceiro, CriterioAvaliacao[]> = {
  fornecedor: [
    { campo: 'preco', parametro: 'p_nota_preco', label: 'Preço' },
    { campo: 'prazo', parametro: 'p_nota_prazo', label: 'Prazo' },
    { campo: 'qualidade', parametro: 'p_nota_qualidade', label: 'Qualidade' },
    { campo: 'entrega', parametro: 'p_nota_entrega', label: 'Entrega' },
  ],
  transportadora: [
    { campo: 'pontualidade', parametro: 'p_nota_pontualidade', label: 'Pontualidade' },
    { campo: 'conservacao', parametro: 'p_nota_conservacao', label: 'Conservação da carga' },
    { campo: 'preco_frete', parametro: 'p_nota_preco_frete', label: 'Preço do frete' },
    { campo: 'rastreamento', parametro: 'p_nota_rastreamento', label: 'Rastreamento' },
    { campo: 'cobertura', parametro: 'p_nota_cobertura', label: 'Cobertura' },
  ],
};

/** O banco só aceita homologar/suspender usuário ativo deste departamento (nome exato). */
export const DEPARTAMENTO_DECISOR: Record<TipoParceiro, string> = {
  fornecedor: 'Compras',
  transportadora: 'Logística',
};

/** `suspenso` não entra: a suspensão tem fluxo próprio, com motivo obrigatório (fn_suspend_*). */
export const STATUS_HOMOLOGACAO = ['pendente', 'em_analise', 'homologado', 'reprovado'] as const;
export type StatusHomologacao = (typeof STATUS_HOMOLOGACAO)[number];

export const STATUS_HOMOLOGACAO_LABEL: Record<StatusHomologacao, string> = {
  pendente: 'Pendente',
  em_analise: 'Em análise',
  homologado: 'Homologado',
  reprovado: 'Reprovado',
};

export interface AvaliadorUsuario {
  id: number;
  name: string;
  departamento: string | null;
  is_active: boolean | null;
}

export function avaliadorPodeAvaliar(avaliador: AvaliadorUsuario | null | undefined): boolean {
  return !!avaliador && avaliador.is_active === true;
}

export function avaliadorPodeDecidir(
  tipo: TipoParceiro,
  avaliador: AvaliadorUsuario | null | undefined,
): boolean {
  return avaliadorPodeAvaliar(avaliador) && avaliador?.departamento === DEPARTAMENTO_DECISOR[tipo];
}

export function validarNota(valor: number | null | undefined, rotulo: string): number {
  if (valor === null || valor === undefined || Number.isNaN(valor)) {
    throw new ErroDeRegra(`Informe a nota de ${rotulo}.`);
  }
  if (!Number.isInteger(valor) || valor < NOTA_MIN || valor > NOTA_MAX) {
    throw new ErroDeRegra(`A nota de ${rotulo} deve ser um número inteiro entre ${NOTA_MIN} e ${NOTA_MAX}.`);
  }
  return valor;
}

/** Média simples das notas com 2 casas, igual a `nota_geral_avaliacao` devolvida pelo banco. */
export function calcularNotaGeral(notas: number[]): number {
  if (notas.length === 0) return 0;
  const media = notas.reduce((soma, nota) => soma + nota, 0) / notas.length;
  return Math.round(media * 100) / 100;
}

function textoOpcional(valor: string, rotulo: string, maximo: number): string | undefined {
  const limpo = valor.trim();
  if (!limpo) return undefined;
  if (limpo.length > maximo) {
    throw new ErroDeRegra(`${rotulo} deve ter no máximo ${maximo} caracteres.`);
  }
  return limpo;
}

export interface EntradaAvaliacao {
  /** Valores por `campo` do critério; null/undefined = ainda não preenchido. */
  notas: Record<string, number | null | undefined>;
  referencia: string;
  comentario: string;
}

export interface AvaliacaoValidada {
  /** Notas validadas, por `campo` do critério. */
  notas: Record<string, number>;
  referencia?: string;
  comentario?: string;
  notaGeral: number;
}

export function validarAvaliacao(tipo: TipoParceiro, entrada: EntradaAvaliacao): AvaliacaoValidada {
  const notas: Record<string, number> = {};
  for (const criterio of CRITERIOS_AVALIACAO[tipo]) {
    notas[criterio.campo] = validarNota(entrada.notas[criterio.campo], criterio.label);
  }
  return {
    notas,
    referencia: textoOpcional(entrada.referencia, 'A referência', REFERENCIA_MAX_CARACTERES),
    comentario: textoOpcional(entrada.comentario, 'O comentário', TEXTO_MAX_CARACTERES),
    notaGeral: calcularNotaGeral(Object.values(notas)),
  };
}

/** Motivo de decisão sensível: obrigatório, sem espaços sobrando e com um mínimo que diga algo. */
export function validarMotivo(valor: string, acao: string): string {
  const motivo = valor.trim();
  if (!motivo) throw new ErroDeRegra(`${acao} exige motivo.`);
  if (motivo.length < MOTIVO_MIN_CARACTERES) {
    throw new ErroDeRegra(`Descreva o motivo com pelo menos ${MOTIVO_MIN_CARACTERES} caracteres.`);
  }
  if (motivo.length > TEXTO_MAX_CARACTERES) {
    throw new ErroDeRegra(`O motivo deve ter no máximo ${TEXTO_MAX_CARACTERES} caracteres.`);
  }
  return motivo;
}

export function validarSuspensao(motivo: string): string {
  return validarMotivo(motivo, 'A suspensão');
}

export interface EntradaHomologacao {
  status: string;
  observacoes: string;
  motivoReprovacao: string;
}

export interface HomologacaoValidada {
  status: StatusHomologacao;
  observacoes?: string;
  motivoReprovacao?: string;
}

/**
 * Banco: status entre os 5 válidos e reprovação com motivo. Front: aprovar também exige
 * justificativa (homologar libera novos negócios), e a reprovação não aceita só espaços.
 */
export function validarHomologacao(entrada: EntradaHomologacao): HomologacaoValidada {
  const status = STATUS_HOMOLOGACAO.find((valor) => valor === entrada.status);
  if (!status) throw new ErroDeRegra('Escolha o status da homologação.');

  if (status === 'reprovado') {
    return { status, motivoReprovacao: validarMotivo(entrada.motivoReprovacao, 'A reprovação') };
  }
  if (status === 'homologado') {
    return { status, observacoes: validarMotivo(entrada.observacoes, 'A homologação') };
  }
  return { status, observacoes: textoOpcional(entrada.observacoes, 'A observação', TEXTO_MAX_CARACTERES) };
}

const respostaRpcSchema = z.looseObject({
  success: z.boolean(),
  error: z.string().nullish(),
  warning: z.string().nullish(),
  score_consolidado: z.number().nullish(),
  nota_geral_avaliacao: z.number().nullish(),
  classificacao: z.string().nullish(),
  validade: z.string().nullish(),
});

export type RespostaRpcParceiro = z.infer<typeof respostaRpcSchema>;

/** As RPCs devolvem `{ success: false, error }` em vez de lançar: converte em erro de regra. */
export function lerRespostaRpc(dados: unknown): RespostaRpcParceiro {
  const lida = respostaRpcSchema.safeParse(dados);
  if (!lida.success) throw new ErroDeRegra('Resposta inesperada do servidor. Tente novamente.');
  if (!lida.data.success) {
    throw new ErroDeRegra(lida.data.error?.trim() || 'O servidor recusou a operação.');
  }
  return lida.data;
}

export const SITUACAO_FILTRO = [
  { valor: 'todas', label: 'Todas as situações' },
  { valor: 'NUNCA_SOLICITADA', label: 'Nunca solicitada' },
  { valor: 'pendente', label: 'Pendente' },
  { valor: 'em_analise', label: 'Em análise' },
  { valor: 'VENCIDA', label: 'Vencida' },
  { valor: 'VENCENDO_EM_BREVE', label: 'Vencendo em 30 dias' },
  { valor: 'VIGENTE', label: 'Vigente' },
  { valor: 'homologado', label: 'Homologado' },
  { valor: 'reprovado', label: 'Reprovado' },
] as const;
