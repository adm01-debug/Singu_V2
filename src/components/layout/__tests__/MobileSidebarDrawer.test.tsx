import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { MobileSidebarDrawer } from '@/components/layout/MobileSidebarDrawer';

const estado = vi.hoisted(() => ({ isAdmin: false, userRoles: [] as string[] }));

vi.mock('@/hooks/useRBAC', () => ({
  useRBAC: () => ({
    userRoles: estado.userRoles,
    permissions: [] as string[],
    hasPermission: () => true,
    isLoading: false,
    isError: false,
  }),
}));

vi.mock('@/hooks/useIsAdmin', () => ({
  useIsAdmin: () => ({ isAdmin: estado.isAdmin, isLoading: false }),
}));

vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { email: 'vendedor@singu.com.br', user_metadata: {} }, signOut: vi.fn() }),
}));

function abrir() {
  render(
    <MemoryRouter>
      <MobileSidebarDrawer open onClose={vi.fn()} />
    </MemoryRouter>,
  );
}

describe('gaveta de menu no celular', () => {
  beforeEach(() => {
    estado.isAdmin = false;
    estado.userRoles = ['salesperson'];
  });

  it('mostra as telas que antes só abriam pelo Ctrl+K', () => {
    abrir();
    for (const rotulo of [
      'Previsão de vendas', 'Ganhos e perdas', 'RevOps', 'Intent Data',
      'Customer Success', 'Salas de negociação', 'Playbooks',
      'Base de conhecimento', 'Nutrição', 'Catálogo ERP',
      'Relatórios customizáveis', 'Construtor de relatórios', 'Campanhas',
    ]) {
      expect(screen.getByText(rotulo), `${rotulo} fora da gaveta`).toBeTruthy();
    }
  });

  it('mostra as 4 seções do menu do desktop', () => {
    abrir();
    for (const secao of ['Principal', 'Análise', 'Operacional', 'Configuração']) {
      expect(screen.getByText(secao)).toBeTruthy();
    }
  });

  it('esconde o item com papel exigido de quem não tem o papel', () => {
    abrir();
    expect(screen.queryByText('Fila da IC')).toBeNull();
  });

  it('não mostra Administração para quem não é administrador', () => {
    abrir();
    expect(screen.queryByText('Administração')).toBeNull();
  });

  it('administrador vê a seção Administração e o painel', () => {
    estado.isAdmin = true;
    estado.userRoles = ['admin'];
    abrir();
    expect(screen.getByText('Administração')).toBeTruthy();
    expect(screen.getByText('Painel administrativo')).toBeTruthy();
  });
});
