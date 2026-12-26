import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { useEffect } from 'react';
import { act, render, renderHook } from '@testing-library/react';
import { useTraceDaRota } from '@/hooks/useTraceDaRota';
import { useAskCrm } from '@/hooks/useAskCrm';
import { persistErrorToDatabase } from '@/lib/errorLogSink';
import { captureError, clearUserContext } from '@/lib/errorReporting';
import { callExternalRpc, resetExternalDataCircuitBreakers } from '@/lib/externalData';
import { setLogUser, setRequestId } from '@/lib/logger';
import { currentTraceId, setCurrentTraceId } from '@/lib/requestId';
import { invokeWithTrace } from '@/lib/supabaseInvoke';

const mocks = vi.hoisted(() => ({ insert: vi.fn(), invoke: vi.fn(), getSession: vi.fn(), fetch: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: () => ({ insert: mocks.insert }),
    functions: { invoke: mocks.invoke },
    auth: { getSession: mocks.getSession, onAuthStateChange: vi.fn() },
  },
}));

const TRACE = '11111111-2222-4333-8444-555555555555';
const URL_COM_TOKEN = '/reset-password#access_token=segredo&type=recovery';
const cabecalhos = (chamada: number) => mocks.fetch.mock.calls[chamada][1].headers as Record<string, string>;

beforeEach(() => {
  vi.clearAllMocks();
  clearUserContext();
  resetExternalDataCircuitBreakers();
  setRequestId(TRACE);
  setCurrentTraceId(TRACE);
  setLogUser('dono');
  window.history.replaceState(null, '', URL_COM_TOKEN);
  mocks.insert.mockResolvedValue({ error: null });
  mocks.invoke.mockResolvedValue({ data: {}, error: null });
  mocks.getSession.mockResolvedValue({ data: { session: { access_token: 'jwt', user: { id: 'dono' } } } });
  mocks.fetch.mockImplementation(async () => new Response(JSON.stringify({ data: 1 }), { status: 200 }));
  vi.stubGlobal('fetch', mocks.fetch);
});

afterEach(() => {
  setRequestId('');
  setCurrentTraceId(null);
  setLogUser(null);
  window.history.replaceState(null, '', '/');
  vi.unstubAllEnvs();
  vi.unstubAllGlobals();
});

describe('registro de erros', () => {
  it('logger grava a URL sem token e o trace da rota', async () => {
    await persistErrorToDatabase('falhou', 'error', []);
    const [linha] = mocks.insert.mock.calls[0][0];
    expect(linha.url).toBe(`${window.location.origin}/reset-password`);
    expect(linha.context.traceId).toBe(TRACE);
  });

  it('coletor global grava a URL sem token', async () => {
    vi.stubEnv('DEV', false);
    vi.stubEnv('VITE_SUPABASE_URL', 'https://canonical.supabase.co');
    vi.stubEnv('VITE_SUPABASE_PUBLISHABLE_KEY', 'publica');
    for (let i = 0; i < 10; i++) captureError(new Error(`E${i}`));
    await vi.waitFor(() => expect(mocks.fetch).toHaveBeenCalledTimes(1));
    const linhas = JSON.parse(mocks.fetch.mock.calls[0][1].body);
    expect(linhas[0].url).toBe(`${window.location.origin}/reset-password`);
    expect(mocks.fetch.mock.calls[0][1].body).not.toContain('segredo');
  });

  it('coletor global tira o token público da rota e da queryKey e grava o trace', async () => {
    vi.stubEnv('DEV', false);
    vi.stubEnv('VITE_SUPABASE_URL', 'https://canonical.supabase.co');
    vi.stubEnv('VITE_SUPABASE_PUBLISHABLE_KEY', 'publica');
    window.history.replaceState(null, '', '/dr/tokenpublico123');
    const contexto = { route: window.location.pathname, queryKey: ['deal_rooms', 'public', 'tokenpublico123'] };
    for (let i = 0; i < 10; i++) captureError(new Error(`Q${i}`), undefined, contexto);
    await vi.waitFor(() => expect(mocks.fetch).toHaveBeenCalledTimes(1));
    const corpo = mocks.fetch.mock.calls[0][1].body as string;
    expect(corpo).not.toContain('tokenpublico123');
    const [linha] = JSON.parse(corpo);
    expect(linha.context.route).toBe('/dr/removido');
    expect(linha.context.queryKey).toEqual(['deal_rooms', 'public', 'removido']);
    expect(linha.context.traceId).toBe(TRACE);
  });
});

describe('x-trace-id', () => {
  it('invokeWithTrace envia o trace da rota e respeita o informado', async () => {
    await invokeWithTrace('health');
    expect(mocks.invoke.mock.calls[0][1].headers['x-trace-id']).toBe(TRACE);
    await invokeWithTrace('health', { traceId: 'outro' });
    expect(mocks.invoke.mock.calls[1][1].headers['x-trace-id']).toBe('outro');
  });

  it('vai na edge external-data, mas não na RPC direta via REST', async () => {
    await callExternalRpc('rpc_qualquer');
    await callExternalRpc('reopen_task');
    expect(mocks.fetch.mock.calls[0][0]).toContain('/functions/v1/external-data');
    expect(cabecalhos(0)['x-trace-id']).toBe(TRACE);
    expect(mocks.fetch.mock.calls[1][0]).toContain('/rest/v1/rpc/reopen_task');
    expect(cabecalhos(1)).not.toHaveProperty('x-trace-id');
  });

  it('vai na chamada do ask-crm', async () => {
    const { result } = renderHook(() => useAskCrm());
    await act(() => result.current.ask('quantos contatos?'));
    expect(cabecalhos(0)['x-trace-id']).toBe(TRACE);
  });

  it('o trace da rota já vale nos efeitos da página e muda na navegação', () => {
    const vistos: string[] = [];
    function Pagina({ rota }: { rota: string }) {
      useEffect(() => { vistos.push(currentTraceId()); }, [rota]);
      return null;
    }
    function Layout({ rota }: { rota: string }) {
      useTraceDaRota(rota);
      return <Pagina rota={rota} />;
    }
    const { rerender } = render(<Layout rota="/a" />);
    rerender(<Layout rota="/b" />);
    expect(vistos).toHaveLength(2);
    expect(vistos[0]).not.toBe(TRACE);
    expect(vistos[1]).not.toBe(vistos[0]);
    expect(vistos[1]).toBe(currentTraceId());
  });
});
