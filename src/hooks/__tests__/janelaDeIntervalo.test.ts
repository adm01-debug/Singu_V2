import { describe, it, expect } from 'vitest';
import { janelaDeIntervalo } from '../useActivityOverview';

const d = (iso: string) => new Date(iso);

describe('janelaDeIntervalo (REV-041)', () => {
  it('usa bucket diario em intervalo curto, semanal no medio e mensal no longo', () => {
    expect(janelaDeIntervalo(d('2026-11-01T00:00:00Z'), d('2026-11-08T00:00:00Z')).bucket).toBe('day');
    expect(janelaDeIntervalo(d('2026-10-01T00:00:00Z'), d('2026-11-01T00:00:00Z')).bucket).toBe('week');
    expect(janelaDeIntervalo(d('2026-01-01T00:00:00Z'), d('2026-11-01T00:00:00Z')).bucket).toBe('month');
  });

  it('aceita as datas invertidas sem devolver janela negativa', () => {
    const a = janelaDeIntervalo(d('2026-11-10T00:00:00Z'), d('2026-11-01T00:00:00Z'));
    expect(a.de).toBe('2026-11-01T00:00:00.000Z');
    expect(a.ate).toBe('2026-11-10T00:00:00.000Z');
  });

  it('o deslocamento 1 devolve o intervalo anterior de mesmo tamanho, encostado no inicio', () => {
    const atual = janelaDeIntervalo(d('2026-11-01T00:00:00Z'), d('2026-11-11T00:00:00Z'), 0);
    const anterior = janelaDeIntervalo(d('2026-11-01T00:00:00Z'), d('2026-11-11T00:00:00Z'), 1);
    expect(atual.de).toBe('2026-11-01T00:00:00.000Z');
    expect(anterior.ate).toBe(atual.de);
    expect(anterior.de).toBe('2026-10-22T00:00:00.000Z');
    // Mesmo tamanho nas duas janelas, senao a comparacao "vs anterior" mente.
    const tam = (j: { de: string; ate: string }) => Date.parse(j.ate) - Date.parse(j.de);
    expect(tam(anterior)).toBe(tam(atual));
  });

  it('um intervalo de um unico dia nao vira janela de duracao zero', () => {
    const j = janelaDeIntervalo(d('2026-11-05T00:00:00Z'), d('2026-11-05T00:00:00Z'));
    expect(Date.parse(j.ate) - Date.parse(j.de)).toBeGreaterThan(0);
    expect(j.bucket).toBe('day');
  });
});
