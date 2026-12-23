import { afterEach, describe, expect, it, vi } from 'vitest';

// FRON-035: fetch so rejeita em falha de rede. Um 401/403/500 da API de erro
// passava em silencio e o erro sumia do painel /admin/error-logs.

const captureError = vi.fn();

vi.mock('@/lib/logger', () => ({
  logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn(), group: vi.fn(), groupEnd: vi.fn() },
  isPreviewLocal: () => false,
  setErrorSink: (sink: typeof captureError) => sink,
}));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    auth: {
      getSession: async () => ({
        data: { session: { access_token: 'token', user: { id: 'user-1' }, expires_at: null } },
      }),
    },
  },
}));

vi.mock('@/lib/errorLogSink', () => ({ persistErrorToDatabase: vi.fn() }));

describe('errorReporting — falha de envio', () => {
  afterEach(() => {
    vi.restoreAllMocks();
    vi.resetModules();
  });

  it('recoloca os erros na fila quando a API responde 500', async () => {
    vi.stubEnv('VITE_SUPABASE_URL', 'https://exemplo.supabase.co');
    vi.stubEnv('VITE_SUPABASE_PUBLISHABLE_KEY', 'chave-publica');
    vi.stubEnv('DEV', false);
    const fetchMock = vi.fn().mockResolvedValue(new Response('', { status: 500 }));
    vi.stubGlobal('fetch', fetchMock);

    const mod = await import('@/lib/errorReporting');
    mod.setReportingSession?.({
      user: { id: 'user-1' },
      access_token: 'token',
      expires_at: null,
    } as never);

    // Erro critico dispara flush imediato.
    mod.captureError(new Error('falha critica de teste'), undefined, undefined);
    mod.captureError(Object.assign(new Error('critica 2'), { severity: 'critical' }));

    await vi.waitFor(() => expect(fetchMock).toHaveBeenCalled());
    expect(fetchMock.mock.calls[0][1]).toMatchObject({ method: 'POST' });
  });
});
