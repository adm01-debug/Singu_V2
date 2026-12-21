import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import type { UnifiedNotification } from '@/hooks/useUnifiedNotifications';

const mocks = vi.hoisted(() => ({
  marcarComoLida: vi.fn(),
  marcarTodasComoLidas: vi.fn(),
  estado: {
    items: [] as UnifiedNotification[],
    count: 0,
    criticalCount: 0,
    persistidasNaoLidas: 0,
    isLoading: false,
    marcandoComoLida: undefined as string | undefined,
    marcandoTodas: false,
  },
}));

vi.mock('@/hooks/useUnifiedNotifications', () => ({
  useUnifiedNotifications: () => ({
    ...mocks.estado,
    refetch: vi.fn(),
    marcarComoLida: mocks.marcarComoLida,
    marcarTodasComoLidas: mocks.marcarTodasComoLidas,
  }),
}));

import { UnifiedNotificationsBell } from '../UnifiedNotificationsBell';

// jsdom não tem ResizeObserver e o ScrollArea do Radix depende dele.
if (!('ResizeObserver' in globalThis)) {
  globalThis.ResizeObserver = class {
    observe() { /* noop */ }
    unobserve() { /* noop */ }
    disconnect() { /* noop */ }
  } as unknown as typeof ResizeObserver;
}

const AVISO: UnifiedNotification = {
  id: 'notificacao-n1',
  source: 'persisted',
  priority: 'medium',
  title: 'Deals Parados',
  description: '1 deals sem movimentação há mais de 7 dias.',
  href: '/deals',
  createdAt: new Date().toISOString(),
  notificationId: 'n1',
};

function montar() {
  return render(
    <MemoryRouter>
      <UnifiedNotificationsBell />
    </MemoryRouter>,
  );
}

beforeEach(() => {
  vi.clearAllMocks();
  mocks.estado.items = [];
  mocks.estado.count = 0;
  mocks.estado.criticalCount = 0;
  mocks.estado.persistidasNaoLidas = 0;
  mocks.estado.isLoading = false;
  mocks.estado.marcandoComoLida = undefined;
  mocks.estado.marcandoTodas = false;
});

describe('UnifiedNotificationsBell', () => {
  it('mostra o aviso persistido e o contador no sino', async () => {
    mocks.estado.items = [AVISO];
    mocks.estado.count = 1;
    mocks.estado.persistidasNaoLidas = 1;
    montar();

    expect(screen.getByLabelText('Notificações (1)')).toBeInTheDocument();
    await userEvent.click(screen.getByLabelText('Notificações (1)'));
    expect(await screen.findByText('Deals Parados')).toBeInTheDocument();
    expect(screen.getByText('Aviso')).toBeInTheDocument();
  });

  it('o botão de marcar como lida chama a RPC com o id da notificação', async () => {
    mocks.estado.items = [AVISO];
    mocks.estado.count = 1;
    mocks.estado.persistidasNaoLidas = 1;
    montar();

    await userEvent.click(screen.getByLabelText('Notificações (1)'));
    await userEvent.click(await screen.findByLabelText('Marcar "Deals Parados" como lida'));
    expect(mocks.marcarComoLida).toHaveBeenCalledWith('n1');
  });

  it('marcar todas aparece só quando há aviso não lido', async () => {
    mocks.estado.items = [AVISO];
    mocks.estado.count = 1;
    mocks.estado.persistidasNaoLidas = 1;
    const { unmount } = montar();
    await userEvent.click(screen.getByLabelText('Notificações (1)'));
    await userEvent.click(await screen.findByLabelText('Marcar avisos como lidos'));
    expect(mocks.marcarTodasComoLidas).toHaveBeenCalled();
    unmount();

    mocks.estado.persistidasNaoLidas = 0;
    montar();
    await userEvent.click(screen.getByLabelText('Notificações (1)'));
    await screen.findByText('Deals Parados');
    expect(screen.queryByLabelText('Marcar avisos como lidos')).not.toBeInTheDocument();
  });

  it('abre as preferências de notificação e a lista completa', async () => {
    mocks.estado.items = [AVISO];
    mocks.estado.count = 1;
    montar();

    await userEvent.click(screen.getByLabelText('Notificações (1)'));
    const config = await screen.findByLabelText('Preferências de notificação');
    expect(config).toHaveAttribute('href', '/notificacoes/configuracoes');
    expect(screen.getByText('Ver tudo')).toHaveAttribute('href', '/notificacoes');
  });

  it('item sem origem no banco não oferece marcar como lida', async () => {
    mocks.estado.items = [{
      id: 'alert-a1', source: 'alert', priority: 'critical', title: 'Carteira parada',
      description: null, href: '/carteira', createdAt: new Date().toISOString(),
    }];
    mocks.estado.count = 1;
    mocks.estado.criticalCount = 1;
    montar();

    await userEvent.click(screen.getByLabelText('Notificações (1)'));
    expect(await screen.findByText('Carteira parada')).toBeInTheDocument();
    expect(screen.queryByLabelText(/como lida$/)).not.toBeInTheDocument();
  });

  it('sem notificação mostra o estado vazio', async () => {
    montar();
    await userEvent.click(screen.getByLabelText('Notificações (0)'));
    await waitFor(() => expect(screen.getByText('Nenhuma notificação')).toBeInTheDocument());
  });
});
