import type { RelationshipStage } from '@/types';

/**
 * Peso de cada estagio do funil no Score de Fechamento.
 * Chaves identicas ao CHECK contacts_relationship_stage_check do banco.
 */
export const CLOSING_STAGE_WEIGHTS: Record<RelationshipStage, number> = {
  unknown: 0.05,
  prospect: 0.15,
  qualified_lead: 0.3,
  opportunity: 0.5,
  negotiation: 0.75,
  customer: 1,
  loyal_customer: 1,
  advocate: 1,
  at_risk: 0.2,
  lost: 0,
};

/** Estagios que contam como conversao fechada. */
export const CONVERTED_STAGES: ReadonlySet<string> = new Set<string>([
  'customer',
  'loyal_customer',
  'advocate',
]);

export function closingScoreWeight(stage: string | null | undefined): number {
  if (!stage) return CLOSING_STAGE_WEIGHTS.unknown;
  const peso = CLOSING_STAGE_WEIGHTS[stage as RelationshipStage];
  return typeof peso === 'number' ? peso : CLOSING_STAGE_WEIGHTS.unknown;
}

export function isConvertedStage(stage: string | null | undefined): boolean {
  return !!stage && CONVERTED_STAGES.has(stage);
}

/**
 * Estagios em que o contato ja e oportunidade real (denominador das taxas de
 * conversao). Inclui os convertidos: quem fechou passou pela oportunidade.
 */
export const OPPORTUNITY_STAGES: ReadonlySet<string> = new Set<string>([
  'opportunity',
  'negotiation',
  ...CONVERTED_STAGES,
]);

export function isOpportunityStage(stage: string | null | undefined): boolean {
  return !!stage && OPPORTUNITY_STAGES.has(stage);
}
