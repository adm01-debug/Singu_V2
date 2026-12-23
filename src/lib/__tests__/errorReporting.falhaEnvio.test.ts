import { afterEach, describe, expect, it, vi } from 'vitest';

// FRON-035: fetch so rejeita em falha de rede. Um 401/403/500 da API de erro
// passava em silencio e o erro sumia do painel /admin/error-logs.

const onAuthChange: { fn: ((event: string, session: unknown) => void) | null } = { fn: null };

vi.mock('@/lib/logger', () => ({
  logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn(), group: vi.fn(), groupEnd: vi.fn() },
  isPreviewLocal: () => false,
  setErrorSink: vi.fn(),
}));

vi.mock('@/lib/errorLogSink', () => ({ persistErrorToDatabase: vi.fn() }));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    auth: {
      onAuthStateChange: (fn: (event: string, session: unknown) => void) => {
        onAuthChange.fn = fn;
        return { data: { subscription: { unsubscribe: vi.fn() } } };
      },
      getSession: async () => ({
        data: { session: { access_token: 'token', user: { id: 'user-1' }, expires_at: null } },
      }),
    },
  },
}));

// O buffer so e esvaziado ao atingir MAX_BUFFER_SIZE (10) — nenhum erro nasce 'critical'.
function encherFila(mod: { captureError: (e: Error) => void }, sufixo = ''): void {
  for (let i = 0; i < 10; i += 1) mod.captureError(new Error(`falha numero ${i}${sufixo}`));
}

const SESSAO = { access_token: 'token', user: { id: 'user-1' }, expires_at: null };

async function preparar(statusHttp: number) {
  vi.stubEnv('MODE', 'production');
  vi.stubEnv('DEV', false);
  vi.stubEnv('PROD', true);
  vi.stubEnv('VITE_SUPABASE_URL', 'https://exemplo.supabase.co');
  vi.stubEnv('VITE_SUPABASE_PUBLISHABLE_KEY', 'chave-publica');
  const fetchMock = vi.fn().mockResolvedValue(new Response('', { status: statusHttp }));
  vi.stubGlobal('fetch', fetchMock);
  const mod = await import('@/lib/errorReporting');
  mod.initGlobalErrorHandlers();
  onAuthChange.fn?.('SIGNED_IN', SESSAO);
  return { mod, fetchMock };
}

describe('errorReporting — falha de envio', () => {
  afterEach(() => {
    vi.restoreAllMocks();
    vi.resetModules();
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    onAuthChange.fn = null;
  });

  it('envia o batch para error_logs quando a API aceita', async () => {
    const { mod, fetchMock } = await preparar(201);
    encherFila(mod);
    await vi.waitFor(() => expect(fetchMock.mock.calls.length).toBeGreaterThan(0));
    expect(fetchMock.mock.calls[0][1]).toMatchObject({ method: 'POST', keepalive: false });
  });

  it('recoloca os erros na fila quando a API responde 500', async () => {
    const { mod, fetchMock } = await preparar(500);
    encherFila(mod);
    await vi.waitFor(() => expect(fetchMock.mock.calls.length).toBeGreaterThan(0));

    // Sem a correcao o erro era descartado: a fila ficava vazia e nada mais era enviado.
    const { logger } = await import('@/lib/logger');
    await vi.waitFor(() => expect(logger.warn).toHaveBeenCalled());

    // Proximo flush deve tentar de novo com o erro devolvido a fila.
    encherFila(mod, 'depois');
    await vi.waitFor(() => expect(fetchMock.mock.calls.length).toBeGreaterThan(1));
    const corpo = JSON.parse(String(fetchMock.mock.calls[1][1]?.body)) as Array<{ message: string }>;
    expect(corpo.some(r => r.message === 'falha numero 0')).toBe(true);
  });
});
