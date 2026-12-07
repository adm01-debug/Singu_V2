import { beforeEach, describe, expect, it, vi } from 'vitest';
import { act, renderHook } from '@testing-library/react';
import { useEdgeFunctionActions } from '../useEdgeFunctionActions';

const mocks = vi.hoisted(() => ({ invoke: vi.fn(), success: vi.fn(), error: vi.fn() }));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-teste' } }) }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { functions: { invoke: (...args: unknown[]) => mocks.invoke(...args) } },
}));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));
vi.mock('sonner', () => ({ toast: { success: mocks.success, error: mocks.error } }));

beforeEach(() => {
  vi.clearAllMocks();
  mocks.invoke.mockResolvedValue({ data: { ok: true }, error: null });
});

describe('scrapeProfile → social-profile-scraper', () => {
  it('envia platform e profileUrl no contrato da edge', async () => {
    const { result } = renderHook(() => useEdgeFunctionActions());
    await act(async () => { await result.current.scrapeProfile('contato-1', 'linkedin.com/in/fulano'); });
    expect(mocks.invoke).toHaveBeenCalledWith('social-profile-scraper', {
      body: {
        contactId: 'contato-1',
        platform: 'linkedin',
        profileUrl: 'https://linkedin.com/in/fulano',
        userId: 'usuario-teste',
      },
    });
  });

  it('não chama a edge e avisa quando a URL não é de rede suportada', async () => {
    const { result } = renderHook(() => useEdgeFunctionActions());
    let retorno: unknown = 'x';
    await act(async () => { retorno = await result.current.scrapeProfile('contato-1', 'https://facebook.com/fulano'); });
    expect(retorno).toBeNull();
    expect(mocks.invoke).not.toHaveBeenCalled();
    expect(mocks.error).toHaveBeenCalledWith('Use o link de um perfil do LinkedIn, X/Twitter ou Instagram');
  });
});
