/**
 * Nota única do fornecedor (0 a 100).
 *
 * ESPELHO no front. A FONTE da regra é a função SQL `fn_recalcular_supplier_score`
 * (migration 20261208200000_nota_fornecedor_dd137.sql), com os pesos em
 * `config_regras_negocio` (chaves em SUPPLIER_SCORE_CONFIG_KEYS). Se mudar um peso, mude
 * lá primeiro; src/domain/__tests__/supplierScore.test.ts compara estas constantes com a
 * migration e reprova se divergirem.
 *
 * Função pura: recebe os componentes já medidos (0–100) e devolve nota, faixa e
 * bloqueio. A medição dos componentes vem de outros sistemas (Gifts, Supply,
 * Estoki) e não é feita aqui. Independe da nota da transportadora
 * (CARRIER_PESO_* no banco): é uma regra separada.
 */

// DD-137 (decisão do dono, 08/12/2026): pesos da nota do fornecedor, em %.
export const SUPPLIER_SCORE_WEIGHTS = {
  pontualidade: 30,
  qualidadeTriagem: 25,
  preco: 20,
  rapidezResposta: 15,
  flexibilidade: 10,
} as const;

export type SupplierScoreComponent = keyof typeof SUPPLIER_SCORE_WEIGHTS;

/** Chave de cada peso/limite em config_regras_negocio (fonte dos valores). */
export const SUPPLIER_SCORE_CONFIG_KEYS = {
  pontualidade: 'PESO_SCORE_PRAZO',
  qualidadeTriagem: 'PESO_SCORE_QUALIDADE',
  preco: 'PESO_SCORE_PRECO',
  rapidezResposta: 'PESO_SCORE_RAPIDEZ',
  flexibilidade: 'PESO_SCORE_FLEXIBILIDADE',
  bloqueioAbaixo: 'FORNECEDOR_NOTA_BLOQUEIO_ABAIXO',
} as const;

// DD-137 (decisão do dono, 08/12/2026): nota abaixo deste valor bloqueia novas compras.
export const SUPPLIER_BLOCK_BELOW = 50;

/**
 * DD-137 (decisão do dono, 08/12/2026): usa as 5 faixas que o Singu já tem em
 * supplier_qualification_config (migration 20260329175425): Excelente 80,01–100,
 * Bom 60,01–80, Regular 40,01–60, Insuficiente 20,01–40, Crítico 0–20.
 * `above` é o limite inferior EXCLUSIVO; ordem do melhor para o pior.
 */
export const SUPPLIER_SCORE_BANDS = [
  { code: 'excelente', label: 'Excelente', above: 80 },
  { code: 'bom', label: 'Bom', above: 60 },
  { code: 'regular', label: 'Regular', above: 40 },
  { code: 'insuficiente', label: 'Insuficiente', above: 20 },
  { code: 'critico', label: 'Crítico', above: -Infinity },
] as const;

export type SupplierScoreBandCode = (typeof SUPPLIER_SCORE_BANDS)[number]['code'];

export type SupplierScoreInput = Partial<Record<SupplierScoreComponent, number | null | undefined>>;

export interface SupplierScoreResult {
  /** Nota 0–100 com 2 casas; `null` = sem nota (algum componente ausente ou inválido). */
  score: number | null;
  band: { code: SupplierScoreBandCode; label: string } | null;
  /** Só é `true` com nota calculada abaixo de 50. Sem nota não bloqueia. */
  blocked: boolean;
  /** Componentes ausentes ou fora de 0–100 que impediram a nota. */
  missing: SupplierScoreComponent[];
}

const COMPONENTS = Object.keys(SUPPLIER_SCORE_WEIGHTS) as SupplierScoreComponent[];

function isValidComponent(value: number | null | undefined): value is number {
  return typeof value === 'number' && Number.isFinite(value) && value >= 0 && value <= 100;
}

/** Faixa de uma nota 0–100 (a mesma regra da tabela supplier_qualification_config). */
export function supplierScoreBand(score: number): { code: SupplierScoreBandCode; label: string } {
  const band = SUPPLIER_SCORE_BANDS.find((b) => score > b.above) ?? SUPPLIER_SCORE_BANDS[SUPPLIER_SCORE_BANDS.length - 1];
  return { code: band.code, label: band.label };
}

/**
 * Calcula a nota ponderada. Componente ausente (null/undefined) ou fora de 0–100
 * deixa o fornecedor "sem nota": nunca vira zero e os pesos não são redistribuídos.
 * Faixa e bloqueio usam a nota arredondada em 2 casas (como o banco faz).
 */
export function calculateSupplierScore(input: SupplierScoreInput): SupplierScoreResult {
  const missing = COMPONENTS.filter((c) => !isValidComponent(input[c]));
  if (missing.length > 0) return { score: null, band: null, blocked: false, missing };

  const weighted = COMPONENTS.reduce((sum, c) => sum + (input[c] as number) * SUPPLIER_SCORE_WEIGHTS[c], 0);
  // weighted = nota × 100, então arredondar o inteiro equivale a arredondar a nota em 2 casas.
  const score = Math.round(weighted) / 100;
  return { score, band: supplierScoreBand(score), blocked: score < SUPPLIER_BLOCK_BELOW, missing: [] };
}
