import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor, act } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

// supabase.rpc tipado cobre centenas de RPCs e estoura o verificador (TS2589);
// por isso o mock fica em vi.hoisted, fora de vi.mocked.
const mocks = vi.hoisted(() => ({
  rpc: vi.fn(),
  from: vi.fn(),
  user: { id: 'usuario-A' } as { id: string } | null,
  logError: vi.fn(),
  toastError: vi.fn(),
  toastSuccess: vi.fn(),
}));

vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc, from: mocks.from } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: mocks.user }) }));
vi.mock('@/lib/logger', () => ({ logger: { error: mocks.logError, warn: vi.fn(), info: vi.fn() } }));
vi.mock('sonner', () => ({ toast: { error: mocks.toastError, success: mocks.toastSuccess } }));

import { useUnifiedNotifications } from '../useUnifiedNotifications';

interface Resposta { data: unknown; error: unknown }
interface Construtor {
  select: () => Construtor;
  eq: () => Construtor;
  in: () => Construtor;
  order: () => Construtor;
  limit: () => Promise<Resposta>;
}

const VAZIO: Resposta = { data: [], error: null };

function construtor(resposta: Resposta): Construtor {
  const corrente: Construtor = {
    select: () => corrente,
    eq: () => corrente,
    in: () => corrente,
    order: () => corrente,
    limit: () => Promise.resolve(resposta),
  };
  return corrente;
}

function responder(porTabela: Record<string, Resposta>) {
  mocks.from.mockImplementation((tabela: string) => construtor(porTabela[tabela] ?? VAZIO));
}

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
}

const aviso = (extra: Record<string, unknown> = {}) => ({
  id: 'n1', type: 'info', title: 'Deals Parados', message: '1 deals sem movimentação há mais de 7 dias.',
  action_url: null, entity_type: 'deal', entity_id: null,
  created_at: '2026-12-17T01:46:03.424344+00:00', ...extra,
});

beforeEach(() => {
  vi.clearAllMocks();
  mocks.user = { id: 'usuario-A' };
  mocks.from.mockReset();
  mocks.rpc.mockReset();
});

describe('useUnifiedNotifications — avisos persistidos', () => {
  it('traz a tabela notifications como fonte do sino', async () => {
    responder({ notifications: { data: [aviso()], error: null } });
    const { result } = renderHook(() => useUnifiedNotifications(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.isLoading).toBe(false));

    expect(result.current.persistidasNaoLidas).toBe(1);
    expect(result.current.count).toBe(1);
    expect(result.current.items[0]).toMatchObject({
      source: 'persisted',
      title: 'Deals Parados',
      priority: 'medium',
      href: '/notificacoes',
      notificationId: 'n1',
    });
  });

  it('usa o type do banco para a prioridade e o action_url como destino', async () => {
    responder({
      notifications: {
        data: [
          aviso({ id: 'n-erro', type: 'error', title: 'Falha de integração', action_url: '/admin/conexoes' }),
          aviso({ id: 'n-ok', type: 'success', title: 'Importação concluída' }),
          aviso({ id: 'n-contato', type: 'action_required', title: 'Cadastro sem telefone', entity_type: 'contact', entity_id: 'c-9' }),
        ],
        error: null,
      },
    });
    const { result } = renderHook(() => useUnifiedNotifications(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.count).toBe(3));

    // ordenado por prioridade: error (critical) > action_required (high) > success (low)
    expect(result.current.items.map((i) => i.title)).toEqual([
      'Falha de integração', 'Cadastro sem telefone', 'Importação concluída',
    ]);
    expect(result.current.items[0].href).toBe('/admin/conexoes');
    expect(result.current.items[1].href).toBe('/contatos/c-9');
    expect(result.current.criticalCount).toBe(2);
  });

  it('marca uma notificação como lida pela RPC mark_notification_read', async () => {
    responder({ notifications: { data: [aviso()], error: null } });
    mocks.rpc.mockResolvedValue({ data: true, error: null });
    const { result } = renderHook(() => useUnifiedNotifications(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.count).toBe(1));

    await act(async () => { result.current.marcarComoLida('n1'); });
    await waitFor(() => expect(mocks.rpc).toHaveBeenCalledWith('mark_notification_read', {
      p_notification_id: 'n1',
      p_user_id: 'usuario-A',
    }));
  });

  it('marca todas como lidas e avisa quantas foram', async () => {
    responder({ notifications: { data: [aviso(), aviso({ id: 'n2' })], error: null } });
    mocks.rpc.mockResolvedValue({ data: 2, error: null });
    const { result } = renderHook(() => useUnifiedNotifications(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.persistidasNaoLidas).toBe(2));

    await act(async () => { result.current.marcarTodasComoLidas(); });
    await waitFor(() => expect(mocks.rpc).toHaveBeenCalledWith('mark_all_notifications_read', { p_user_id: 'usuario-A' }));
    expect(mocks.toastSuccess).toHaveBeenCalledWith('2 notificações marcadas como lidas.');
  });

  it('erro da RPC vira aviso na tela e log, sem derrubar o sino', async () => {
    responder({ notifications: { data: [aviso()], error: null } });
    mocks.rpc.mockResolvedValue({ data: null, error: new Error('policy recusou') });
    const { result } = renderHook(() => useUnifiedNotifications(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.count).toBe(1));

    await act(async () => { result.current.marcarComoLida('n1'); });
    await waitFor(() => expect(mocks.toastError).toHaveBeenCalled());
    expect(mocks.logError).toHaveBeenCalled();
    expect(result.current.items).toHaveLength(1);
  });

  it('sem usuário autenticado não consulta nada', async () => {
    mocks.user = null;
    responder({ notifications: { data: [aviso()], error: null } });
    const { result } = renderHook(() => useUnifiedNotifications(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.count).toBe(0));
    expect(mocks.from).not.toHaveBeenCalled();
  });

  it('mantém as demais fontes (alertas) junto dos avisos persistidos', async () => {
    responder({
      notifications: { data: [aviso()], error: null },
      alerts: {
        data: [{ id: 'a1', title: 'Carteira parada', description: null, priority: 'critical', contact_id: 'c-1', action_url: null, created_at: '2026-12-16T10:00:00+00:00' }],
        error: null,
      },
    });
    const { result } = renderHook(() => useUnifiedNotifications(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.count).toBe(2));
    expect(result.current.items.map((i) => i.source)).toEqual(['alert', 'persisted']);
    expect(result.current.persistidasNaoLidas).toBe(1);
  });
});
