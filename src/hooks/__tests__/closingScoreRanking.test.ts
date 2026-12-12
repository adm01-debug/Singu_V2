import { describe, expect, it } from 'vitest';
import { calcularPontoFraco, calcularTendencia, getScoreProbability } from '@/hooks/useClosingScoreRanking';

/**
 * O ranking de Closing Score devolvia `trend: 'stable'`, `interactionCount: 0`,
 * `lastInteractionDays: null` e `mainWeakness: 'Nenhuma'` como texto fixo — os
 * quatro campos não vinham de dado nenhum. Estes testes fixam as regras.
 */
describe('tendência de engajamento', () => {
  it('mais interações agora do que antes é subida', () => {
    expect(calcularTendencia(4, 1)).toBe('up');
  });

  it('menos interações agora do que antes é queda', () => {
    expect(calcularTendencia(1, 4)).toBe('down');
  });

  it('mesma quantidade é estável, inclusive zero contra zero', () => {
    expect(calcularTendencia(2, 2)).toBe('stable');
    expect(calcularTendencia(0, 0)).toBe('stable');
  });
});

describe('ponto fraco em ordem de gravidade', () => {
  const base = { sentimento: 'neutral', score: 80, tendencia: 'stable' as const };

  it('sem nenhuma interação registrada', () => {
    expect(calcularPontoFraco({ ...base, lastInteractionDays: null })).toBe('Sem interações registradas');
  });

  it('mais de 60 dias pesa antes do sentimento e da tendência', () => {
    expect(
      calcularPontoFraco({ sentimento: 'negative', score: 10, tendencia: 'down', lastInteractionDays: 61 }),
    ).toBe('Contato esfriou (mais de 60 dias sem interação)');
  });

  it('sentimento negativo pesa antes da tendência', () => {
    expect(calcularPontoFraco({ ...base, sentimento: 'negative', tendencia: 'down', lastInteractionDays: 3 }))
      .toBe('Sentimento negativo na última interação');
  });

  it('engajamento em queda', () => {
    expect(calcularPontoFraco({ ...base, tendencia: 'down', lastInteractionDays: 3 })).toBe('Engajamento em queda');
  });

  it('entre 30 e 60 dias sem interação', () => {
    expect(calcularPontoFraco({ ...base, lastInteractionDays: 45 })).toBe('Mais de 30 dias sem interação');
  });

  it('score abaixo do mínimo quando o resto está em dia', () => {
    expect(calcularPontoFraco({ ...base, score: 49, lastInteractionDays: 2 })).toBe('Score de relacionamento abaixo do mínimo');
  });

  it('contato saudável não tem ponto fraco', () => {
    expect(calcularPontoFraco({ ...base, lastInteractionDays: 2 })).toBe('Nenhuma');
  });
});

describe('probabilidade por score', () => {
  it('mantém as faixas existentes', () => {
    expect(getScoreProbability(70)).toBe('high');
    expect(getScoreProbability(45)).toBe('medium');
    expect(getScoreProbability(20)).toBe('low');
    expect(getScoreProbability(0)).toBe('very_low');
  });
});
