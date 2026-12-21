import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import {
  Sidebar, SidebarMenu, SidebarMenuItem, SidebarProvider,
} from '@/components/ui/sidebar';
import {
  AprovacoesPendentesBadge, NotificacoesPendentesBadge, TarefasAtrasadasBadge,
} from '../SidebarPendingBadge';
import { SIDEBAR_PENDING_BADGES } from '../sidebarPendingBadges';

const mocks = vi.hoisted(() => ({
  overdue: vi.fn(),
  approvals: vi.fn(),
  notifications: vi.fn(),
}));
vi.mock('@/hooks/useTasks', () => ({ useOverdueTasks: mocks.overdue }));
vi.mock('@/hooks/useFollowUpApprovals', () => ({ useFollowUpApprovals: mocks.approvals }));
vi.mock('@/hooks/useSmartNotifications', () => ({ useSmartNotifications: mocks.notifications }));

const lista = (n: number) => Array.from({ length: n }, (_, i) => ({ id: String(i) }));

function renderNoMenu(ui: React.ReactNode) {
  return render(
    <SidebarProvider>
      <Sidebar><SidebarMenu><SidebarMenuItem>{ui}</SidebarMenuItem></SidebarMenu></Sidebar>
    </SidebarProvider>,
  );
}

beforeEach(() => {
  mocks.overdue.mockReturnValue({ data: [], isLoading: false });
  mocks.approvals.mockReturnValue({ data: [], isLoading: false });
  mocks.notifications.mockReturnValue({ unreadCount: 0, isLoading: false });
});
afterEach(cleanup);

describe('Badge de pendência do menu lateral', () => {
  it('mostra a contagem de tarefas atrasadas', () => {
    mocks.overdue.mockReturnValue({ data: lista(3), isLoading: false });
    renderNoMenu(<TarefasAtrasadasBadge />);
    expect(screen.getByText('3')).toBeInTheDocument();
    expect(screen.getByLabelText('3 tarefa(s) atrasada(s)')).toBeInTheDocument();
  });

  it('corta em 9+ acima de nove', () => {
    mocks.approvals.mockReturnValue({ data: lista(12), isLoading: false });
    renderNoMenu(<AprovacoesPendentesBadge />);
    expect(screen.getByText('9+')).toBeInTheDocument();
    expect(screen.getByLabelText('12 follow-up(s) aguardando aprovação')).toBeInTheDocument();
  });

  it('não mostra nada com zero pendências — nunca um "0" na tela', () => {
    const { container } = renderNoMenu(<NotificacoesPendentesBadge />);
    expect(container.querySelector('[data-sidebar="menu-badge"]')).toBeNull();
  });

  it('não mostra nada enquanto carrega', () => {
    mocks.notifications.mockReturnValue({ unreadCount: 7, isLoading: true });
    const { container } = renderNoMenu(<NotificacoesPendentesBadge />);
    expect(container.querySelector('[data-sidebar="menu-badge"]')).toBeNull();
  });

  it('o mapa cobre exatamente as 3 rotas que têm contador', () => {
    expect(Object.keys(SIDEBAR_PENDING_BADGES).sort()).toEqual(
      ['/aprovacoes-follow-up', '/notificacoes', '/tarefas'],
    );
  });

  it('as 3 rotas do mapa existem no menu — renomear a URL não some com o badge', () => {
    const sidebar = readFileSync(join(process.cwd(), 'src/components/layout/navegacao.ts'), 'utf-8');
    for (const rota of Object.keys(SIDEBAR_PENDING_BADGES)) {
      expect(sidebar, `rota ${rota} saiu do menu (navegacao.ts)`).toContain(`url: "${rota}"`);
    }
  });
});
