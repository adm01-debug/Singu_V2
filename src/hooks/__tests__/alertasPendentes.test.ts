import { describe, expect, it } from 'vitest';
import { LIMITE_LOTE, alternarSelecao, ordenarAlertas, validarLote } from '../useAlertasPendentes';

describe('alertas pendentes', () => {
  it('lote exige ao menos um e respeita o teto', () => {
    expect(validarLote([])).toMatch(/ao menos um/);
    expect(validarLote(Array.from({ length: LIMITE_LOTE + 1 }, (_, i) => String(i)))).toMatch(/no máximo 200/);
    expect(validarLote(['a'])).toBeNull();
    expect(validarLote(Array.from({ length: LIMITE_LOTE }, (_, i) => String(i)))).toBeNull();
  });
  it('alternarSelecao adiciona e remove sem mutar a lista', () => {
    const base = ['a'];
    expect(alternarSelecao(base, 'b')).toEqual(['a', 'b']);
    expect(alternarSelecao(base, 'a')).toEqual([]);
    expect(base).toEqual(['a']);
  });
  it('ordenarAlertas: criticos/urgentes primeiro e empate pelo mais recente', () => {
    const lista = [
      { id: 'low', priority: 'low', created_at: '2026-12-09T10:00:00Z' },
      { id: 'critical', priority: 'critical', created_at: '2026-12-09T08:00:00Z' },
      { id: 'high-novo', priority: 'high', created_at: '2026-12-09T11:00:00Z' },
      { id: 'high-velho', priority: 'high', created_at: '2026-12-08T11:00:00Z' },
      { id: 'sem-prioridade', priority: null, created_at: null },
    ];
    expect(ordenarAlertas(lista).map((a) => a.id)).toEqual([
      'critical', 'high-novo', 'high-velho', 'low', 'sem-prioridade',
    ]);
    expect(lista[0].id).toBe('low');
  });
});
