import { describe, expect, it } from 'vitest';
import { diasRestantes, rotuloPrazo } from '../useEmpresasExcluidas';
import { alternarSelecao, ordenarAlertas, validarLote } from '../useAlertasPendentes';

describe('lixeira de empresas', () => {
  it('conta o prazo de 90 dias', () => {
    expect(diasRestantes(0)).toBe(90);
    expect(diasRestantes(89)).toBe(1);
    expect(diasRestantes(200)).toBe(0);
  });
  it('rotula o prazo', () => {
    expect(rotuloPrazo(89)).toBe('1 dia restante');
    expect(rotuloPrazo(10)).toBe('80 dias restantes');
    expect(rotuloPrazo(91)).toMatch(/encerrado/);
  });
});

describe('alertas em lote', () => {
  it('valida o tamanho do lote', () => {
    expect(validarLote([])).toMatch(/ao menos um/);
    expect(validarLote(Array.from({ length: 201 }, (_, i) => String(i)))).toMatch(/200/);
    expect(validarLote(['a'])).toBeNull();
  });
  it('alterna seleção', () => {
    expect(alternarSelecao(['a'], 'b')).toEqual(['a', 'b']);
    expect(alternarSelecao(['a', 'b'], 'a')).toEqual(['b']);
  });
  it('ordena por prioridade e depois recência', () => {
    const r = ordenarAlertas([
      { priority: 'low', created_at: '2026-12-09' },
      { priority: 'high', created_at: '2026-12-01' },
      { priority: 'high', created_at: '2026-12-05' },
      { priority: null, created_at: '2026-12-09' },
    ]);
    expect(r.map((x) => `${x.priority}-${x.created_at}`)).toEqual(['high-2026-12-05', 'high-2026-12-01', 'low-2026-12-09', 'null-2026-12-09']);
  });
});
