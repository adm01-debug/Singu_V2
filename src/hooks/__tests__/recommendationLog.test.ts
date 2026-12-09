import { describe, expect, it } from 'vitest';
import { montarLinhaLog, normalizarScore } from '../useRecommendationLog';

describe('log de recomendações', () => {
  it('normalizarScore aceita 0-1, 0-100 e valores inválidos', () => {
    expect(normalizarScore(0.42)).toBeCloseTo(0.42);
    expect(normalizarScore(42)).toBeCloseTo(0.42);
    expect(normalizarScore(150)).toBe(1);
    expect(normalizarScore(-1)).toBe(0);
    expect(normalizarScore(undefined)).toBe(0);
    expect(normalizarScore(Number.NaN)).toBe(0);
  });
  it('montarLinhaLog guarda motivos não vazios e o snapshot de entrada', () => {
    const linha = montarLinhaLog('u1', 'c1', {
      title: 'Reativar conta', reasoning: 'Sem contato há 40 dias', rationale: '   ', confidence: 80,
    } as never);
    expect(linha.user_id).toBe('u1');
    expect(linha.contact_id).toBe('c1');
    expect(linha.recommendation_score).toBeCloseTo(0.8);
    expect(linha.recommendation_reasons).toEqual(['Sem contato há 40 dias']);
    expect(linha.input_data_snapshot).toEqual({ title: 'Reativar conta', action_type: null, urgency: null });
  });
});
