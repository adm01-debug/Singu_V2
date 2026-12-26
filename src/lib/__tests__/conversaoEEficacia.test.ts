import { describe, it, expect } from 'vitest';
import { calcularConversaoPorDISC } from '../conversaoPorDISC';
import { calcularEficaciaPorCanal } from '../eficaciaPorCanal';

describe('calcularConversaoPorDISC', () => {
  it('usa negócios e estágio do funil; blend conta no perfil principal', () => {
    const metricas = calcularConversaoPorDISC(
      [
        { id: 'a', behavior: { discProfile: 'D' }, relationship_stage: 'unknown' },
        { id: 'b', behavior: { discProfile: 'DI' }, relationship_stage: 'customer' },
        { id: 'c', behavior: { discProfile: 'D' }, relationship_stage: 'prospect' },
        { id: 'd', behavior: { disc: 'S' }, relationship_stage: null },
        { id: 'e', behavior: {}, relationship_stage: 'customer' },
      ],
      [
        { contact_id: 'a', status: 'ganho', created_at: '2026-01-01T00:00:00Z', closed_at: '2026-01-11T00:00:00Z' },
        { contact_id: 'c', status: 'perdido', created_at: '2026-01-01T00:00:00Z', closed_at: null },
      ],
    );
    expect(metricas).toEqual([
      expect.objectContaining({ disc_profile: 'D', total_contacts: 3, converted_count: 2, lost_count: 1, average_sales_cycle_days: 10 }),
      expect.objectContaining({ disc_profile: 'S', total_contacts: 1, converted_count: 0, conversion_rate: 0, average_sales_cycle_days: null }),
    ]);
  });
});

describe('calcularEficaciaPorCanal', () => {
  it('calcula a taxa só sobre usos com resultado', () => {
    expect(calcularEficaciaPorCanal([
      { channel: 'whatsapp', result: 'success' },
      { channel: 'whatsapp', result: 'failure' },
      { channel: 'whatsapp', result: 'pending' },
      { channel: '', result: 'pending' },
    ])).toEqual([
      { channel: 'whatsapp', uses: 3, completed: 2, successes: 1, successRate: 50 },
      { channel: 'Sem canal', uses: 1, completed: 0, successes: 0, successRate: null },
    ]);
  });
});
