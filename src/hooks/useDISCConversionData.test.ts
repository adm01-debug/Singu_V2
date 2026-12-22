import { describe, expect, it } from 'vitest';
import { calcularMetricasDeConversao } from './useDISCConversionData';

const contato = (id: string, score: number | null = 50) => ({ id, relationship_score: score });

describe('calcularMetricasDeConversao (IA_I-008)', () => {
  it('conta contatos, oportunidades e ganhos a partir do histórico DISC + negócios', () => {
    const metricas = calcularMetricasDeConversao(
      [
        { contact_id: 'c1', primary_profile: 'D', confidence: 80 },
        { contact_id: 'c2', primary_profile: 'D', confidence: 60 },
        { contact_id: 'c3', primary_profile: 'I', confidence: 70 },
      ],
      [contato('c1', 70), contato('c2', 50), contato('c3', 30)],
      [
        { contact_id: 'c1', status: 'ganho', valor: 1000, created_at: '2026-12-01T00:00:00Z', closed_at: '2026-12-11T00:00:00Z' },
        { contact_id: 'c2', status: 'perdido', valor: 500, created_at: '2026-12-02T00:00:00Z', closed_at: '2026-12-05T00:00:00Z' },
        { contact_id: 'c3', status: 'aberto', valor: 300, created_at: '2026-12-03T00:00:00Z', closed_at: null },
      ],
    );

    const d = metricas.find(m => m.profile === 'D')!;
    expect(d.totalContacts).toBe(2);
    expect(d.opportunities).toBe(2);
    expect(d.conversions).toBe(1);
    expect(d.conversionRate).toBe(50);
    expect(d.avgDealValue).toBe(1000);
    expect(d.avgCycleDays).toBe(10);
    expect(d.avgRelationshipScore).toBe(60);

    const i = metricas.find(m => m.profile === 'I')!;
    expect(i.totalContacts).toBe(1);
    expect(i.conversions).toBe(0);
    expect(i.avgDealValue).toBe(0);
  });

  it('conta cada contato uma única vez mesmo com várias análises', () => {
    const metricas = calcularMetricasDeConversao(
      [
        { contact_id: 'c1', primary_profile: 'S', confidence: 40 },
        { contact_id: 'c1', primary_profile: 'C', confidence: 90 },
      ],
      [contato('c1')],
      [],
    );
    expect(metricas.find(m => m.profile === 'C')!.totalContacts).toBe(1);
    expect(metricas.find(m => m.profile === 'S')!.totalContacts).toBe(0);
  });

  it('ignora negócio de contato sem perfil e perfil inválido', () => {
    const metricas = calcularMetricasDeConversao(
      [{ contact_id: 'c1', primary_profile: 'X', confidence: 10 }],
      [contato('c1')],
      [{ contact_id: 'c1', status: 'ganho', valor: 999, created_at: null, closed_at: null }],
    );
    expect(metricas.every(m => m.conversions === 0 && m.totalContacts === 0)).toBe(true);
  });

  it('trata "won"/"lost" em inglês como ganho/perda', () => {
    const metricas = calcularMetricasDeConversao(
      [{ contact_id: 'c1', primary_profile: 'I', confidence: 50 }],
      [contato('c1')],
      [
        { contact_id: 'c1', status: 'won', valor: 200, created_at: '2026-12-01T00:00:00Z', closed_at: '2026-12-03T00:00:00Z' },
        { contact_id: 'c1', status: 'lost', valor: 100, created_at: '2026-12-01T00:00:00Z', closed_at: null },
      ],
    );
    const i = metricas.find(m => m.profile === 'I')!;
    // um ganho e uma perda = duas oportunidades fechadas, 1 de 2 = 50%
    expect(i.totalContacts).toBe(1);
    // dois negócios criados no mesmo dia continuam contando como dois
    expect(i.opportunities).toBe(2);    expect(i.conversions).toBe(1);
    expect(i.conversionRate).toBe(50);
    expect(i.avgCycleDays).toBe(2);
  });
});
