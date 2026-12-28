import { beforeEach, describe, expect, it, vi } from 'vitest';
import { z } from 'zod';
import { invokeEdge } from './invokeEdge';

const mocks = vi.hoisted(() => ({ invoke: vi.fn(), logError: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { functions: { invoke: mocks.invoke } } }));
vi.mock('@/lib/logger', () => ({ logger: { error: mocks.logError, warn: vi.fn() } }));

const schema = z.object({ total: z.number() });

describe('invokeEdge', () => {
  beforeEach(() => vi.clearAllMocks());

  it('devolve a resposta que confere com o schema, ignorando campos extras', async () => {
    mocks.invoke.mockResolvedValue({ data: { total: 3, traceId: 'abc' }, error: null });
    await expect(invokeEdge('resumo', { dias: 30 }, schema)).resolves.toEqual({ total: 3 });
    expect(mocks.invoke).toHaveBeenCalledWith('resumo', { body: { dias: 30 } });
  });

  it('repassa o erro de transporte sem trocar o objeto', async () => {
    const erro = new Error('502');
    mocks.invoke.mockResolvedValue({ data: null, error: erro });
    await expect(invokeEdge('resumo', {}, schema)).rejects.toBe(erro);
  });

  it('transforma { error } em erro', async () => {
    mocks.invoke.mockResolvedValue({ data: { error: 'sem cota' }, error: null });
    await expect(invokeEdge('resumo', {}, schema)).rejects.toThrow('sem cota');
  });

  it.each([null, {}, { total: '3' }])('recusa o formato inesperado %j sem registrar os valores', async data => {
    mocks.invoke.mockResolvedValue({ data, error: null });
    await expect(invokeEdge('resumo', {}, schema)).rejects.toThrow('resposta inesperada');
    expect(mocks.logError).toHaveBeenCalledWith('[invokeEdge] resposta inesperada de resumo', { campos: expect.any(Array) });
  });
});
