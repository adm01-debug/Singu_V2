import { describe, expect, it } from 'vitest';
import { coerceArgs, toRows, type RpcArgumento } from '@/hooks/useRpcCatalog';

const args = (...lista: RpcArgumento[]) => lista;

describe('coerceArgs', () => {
  it('omite campo vazio que tem DEFAULT e manda null quando não tem', () => {
    const out = coerceArgs(
      args(
        { nome: 'p_days', tipo: 'integer', tem_default: true },
        { nome: 'p_id', tipo: 'uuid', tem_default: false },
      ),
      { p_days: '', p_id: '' },
    );
    expect(out).toEqual({ p_id: null });
  });

  it('converte número, booleano e jsonb', () => {
    const out = coerceArgs(
      args(
        { nome: 'p_days', tipo: 'integer', tem_default: true },
        { nome: 'p_flag', tipo: 'boolean', tem_default: true },
        { nome: 'p_meta', tipo: 'jsonb', tem_default: true },
        { nome: 'p_tags', tipo: 'text[]', tem_default: true },
      ),
      { p_days: '30', p_flag: 'false', p_meta: '{"a":1}', p_tags: '["x"]' },
    );
    expect(out).toEqual({ p_days: 30, p_flag: false, p_meta: { a: 1 }, p_tags: ['x'] });
  });

  it('recusa número inválido e JSON inválido', () => {
    expect(() => coerceArgs(args({ nome: 'p_days', tipo: 'integer', tem_default: true }), { p_days: 'abc' }))
      .toThrow('"p_days" espera um número');
    expect(() => coerceArgs(args({ nome: 'p_meta', tipo: 'jsonb', tem_default: true }), { p_meta: '{' }))
      .toThrow('"p_meta" espera JSON válido');
  });

  it('mantém texto e uuid como string', () => {
    const out = coerceArgs(
      args({ nome: 'p_nome', tipo: 'text', tem_default: false }, { nome: 'p_id', tipo: 'uuid', tem_default: false }),
      { p_nome: ' Acme ', p_id: 'abc-123' },
    );
    expect(out).toEqual({ p_nome: 'Acme', p_id: 'abc-123' });
  });
});

describe('toRows', () => {
  it('normaliza null, escalar, objeto e array', () => {
    expect(toRows(null)).toEqual([]);
    expect(toRows(42)).toEqual([{ valor: 42 }]);
    expect(toRows({ total: 1 })).toEqual([{ total: 1 }]);
    expect(toRows([{ a: 1 }, 'x'])).toEqual([{ a: 1 }, { valor: 'x' }]);
  });
});
