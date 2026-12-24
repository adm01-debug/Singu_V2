import { describe, expect, it, vi, beforeEach, afterEach } from 'vitest';
import { renderHook, act, waitFor } from '@testing-library/react';
import { createHash } from 'node:crypto';

vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

import { usePasswordBreachCheck } from '../usePasswordBreachCheck';

const SENHA = 'senha-de-teste-123';
const sufixo = createHash('sha1').update(SENHA).digest('hex').toUpperCase().slice(5);

function respostaHibp(corpo: string) {
  return { ok: true, text: async () => corpo } as Response;
}

describe('usePasswordBreachCheck (comportamento)', () => {
  beforeEach(() => {
    vi.stubGlobal('fetch', vi.fn());
  });

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('devolve a contagem quando a senha aparece em vazamentos', async () => {
    vi.mocked(fetch).mockResolvedValue(respostaHibp(`${sufixo}:4231\nAAAA:1`));
    const { result } = renderHook(() => usePasswordBreachCheck());

    let contagem: number | null = null;
    await act(async () => { contagem = await result.current.checkPassword(SENHA); });

    expect(contagem).toBe(4231);
    await waitFor(() => expect(result.current.isBreached).toBe(true));
    expect(result.current.isUnavailable).toBe(false);
  });

  it('devolve 0 quando a senha não aparece na lista', async () => {
    vi.mocked(fetch).mockResolvedValue(respostaHibp('0000000000000000000000000000000000:9'));
    const { result } = renderHook(() => usePasswordBreachCheck());

    let contagem: number | null = null;
    await act(async () => { contagem = await result.current.checkPassword(SENHA); });

    expect(contagem).toBe(0);
    await waitFor(() => expect(result.current.breachCount).toBe(0));
    expect(result.current.isBreached).toBe(false);
    expect(result.current.isUnavailable).toBe(false);
  });

  it('sinaliza indisponibilidade (e não 0) quando a requisição falha', async () => {
    vi.mocked(fetch).mockRejectedValue(new TypeError('Failed to fetch'));
    const { result } = renderHook(() => usePasswordBreachCheck());

    let contagem: number | null = 0;
    await act(async () => { contagem = await result.current.checkPassword(SENHA); });

    expect(contagem).toBeNull();
    await waitFor(() => expect(result.current.isUnavailable).toBe(true));
    expect(result.current.breachCount).toBeNull();
    expect(result.current.isBreached).toBe(false);
  });
});
