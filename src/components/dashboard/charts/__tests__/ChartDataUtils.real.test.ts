import { describe, expect, it } from 'vitest';
import {
  getRealEvolutionData,
  getRealRelationshipGroups,
  getRealSentimentData,
} from '../ChartDataUtils';

const now = new Date(2026, 11, 15, 12, 0, 0); // 15/12/2026 12:00 local
const iso = (date: Date) => date.toISOString();
const daysAgo = (days: number) => iso(new Date(now.getTime() - days * 86_400_000));

describe('getRealSentimentData', () => {
  it('não inventa série quando não há interação no período', () => {
    const result = getRealSentimentData([{ created_at: daysAgo(400), sentiment: 'positive' }], '7d', now);

    expect(result.hasData).toBe(false);
    expect(result.data.map(point => point.value)).toEqual([0, 0, 0]);
  });

  it('conta positivo, neutro e negativo na janela atual e na anterior', () => {
    const result = getRealSentimentData(
      [
        { created_at: daysAgo(1), sentiment: 'positive' },
        { created_at: daysAgo(2), sentiment: 'positive' },
        { created_at: daysAgo(3), sentiment: 'neutral' },
        { created_at: daysAgo(9), sentiment: 'negative' },
        { created_at: daysAgo(1), sentiment: null },
      ],
      '7d',
      now,
    );

    expect(result.hasData).toBe(true);
    expect(result.data[0]).toMatchObject({ name: 'Positivo', value: 2, prevValue: 0 });
    expect(result.data[1]).toMatchObject({ name: 'Neutro', value: 1, prevValue: 0 });
    expect(result.data[2]).toMatchObject({ name: 'Negativo', value: 0, prevValue: 1 });
    expect(result.stats.positivo).toMatchObject({ current: 2, previous: 0, changeType: 'neutral' });
    expect(result.stats.negativo).toMatchObject({ current: 0, previous: 1, change: -100, changeType: 'negative' });
  });
});

describe('getRealEvolutionData', () => {
  it('sem contatos na janela não há série para desenhar', () => {
    const result = getRealEvolutionData([{ created_at: daysAgo(400), updated_at: daysAgo(400), relationship_score: 90 }], '7d', now);

    expect(result.hasData).toBe(false);
    expect(result.data.every(point => point.score === null && point.contatos === 0)).toBe(true);
  });

  it('média de score por balde vem de updated_at e contagem vem de created_at', () => {
    const result = getRealEvolutionData(
      [
        { created_at: daysAgo(1), updated_at: daysAgo(1), relationship_score: 80 },
        { created_at: daysAgo(1), updated_at: daysAgo(1), relationship_score: 90 },
        { created_at: daysAgo(8), updated_at: daysAgo(8), relationship_score: 100 },
      ],
      '7d',
      now,
    );

    const last = result.data[result.data.length - 1];
    expect(last.contatos).toBe(2);
    expect(last.score).toBe(85);
    expect(last.prevScore).toBe(100);
    expect(result.stats.contatos).toMatchObject({ current: 2, previous: 1, change: 100, changeType: 'positive' });
  });

  it('90d usa meses de calendário para o rótulo e para a contagem', () => {
    const result = getRealEvolutionData(
      [{ created_at: iso(new Date(2026, 10, 5)), updated_at: iso(new Date(2026, 10, 5)), relationship_score: 60 }],
      '90d',
      now,
    );

    expect(result.data.map(point => point.period)).toEqual(['out', 'nov', 'dez']);
    expect(result.data.map(point => point.contatos)).toEqual([0, 1, 0]);
    expect(result.hasData).toBe(true);
  });
});

describe('getRealRelationshipGroups', () => {
  it('classifica nas faixas de score e trata score ausente como fraco', () => {
    const groups = getRealRelationshipGroups([
      { relationship_score: 80 },
      { relationship_score: 79 },
      { relationship_score: 60 },
      { relationship_score: 40 },
      { relationship_score: 39 },
      { relationship_score: null },
    ]);

    expect(groups.map(group => group.value)).toEqual([1, 2, 1, 2]);
  });
});
