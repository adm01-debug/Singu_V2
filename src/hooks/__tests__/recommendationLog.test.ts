import { describe, expect, it } from 'vitest';
import { montarLinhaLog, normalizarScore } from '../useRecommendationLog';

describe('log de recomendações da IA', () => {
  it('normaliza score 0–100 e 0–1', () => {
    expect(normalizarScore(85)).toBeCloseTo(0.85, 5);
    expect(normalizarScore(0.4)).toBeCloseTo(0.4, 5);
    expect(normalizarScore(-3)).toBe(0);
    expect(normalizarScore(250)).toBe(1);
    expect(normalizarScore(undefined)).toBe(0);
    expect(normalizarScore(Number.NaN)).toBe(0);
  });
  it('monta a linha com motivos e snapshot', () => {
    const l = montarLinhaLog('u1', 'c1', { title: 'Ligar', confidence: 90, reasoning: 'Sem contato há 40 dias', rationale: ' ', action_type: 'call' });
    expect(l).toMatchObject({ user_id: 'u1', contact_id: 'c1', recommendation_score: expect.closeTo(0.9, 5), recommendation_reasons: ['Sem contato há 40 dias'] });
    expect(l.input_data_snapshot).toEqual({ title: 'Ligar', action_type: 'call', urgency: null });
  });
});
