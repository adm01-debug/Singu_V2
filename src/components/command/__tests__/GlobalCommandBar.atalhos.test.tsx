import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { GlobalCommandBar } from '@/components/command/GlobalCommandBar';

/**
 * UX-003: a command bar navegava para `?new=1`, mas as páginas escutam `novo`.
 * Nenhum dos três atalhos abria formulário. Este teste trava o nome do
 * parâmetro nos dois lados.
 */
const navigate = vi.hoisted(() => vi.fn());

vi.mock('react-router-dom', async () => {
  const actual = await vi.importActual<typeof import('react-router-dom')>('react-router-dom');
  return { ...actual, useNavigate: () => navigate };
});

vi.mock('@/hooks/useRBAC', () => ({
  useRBAC: () => ({
    userRoles: ['admin'],
    permissions: [],
    hasPermission: () => true,
    isLoading: false,
    isError: false,
  }),
}));

vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'u-1' } }),
}));

vi.mock('@/hooks/useGlobalDensity', () => ({
  useGlobalDensity: () => ({ toggle: vi.fn(), isCompact: false }),
}));

describe('GlobalCommandBar — atalhos de criação', () => {
  beforeEach(() => {
    navigate.mockClear();
    window.localStorage.clear();
    // cmdk observa o container da lista; jsdom não implementa.
    vi.stubGlobal('ResizeObserver', class {
      observe() {}
      unobserve() {}
      disconnect() {}
    });
    Element.prototype.scrollIntoView = vi.fn();
    render(
      <MemoryRouter>
        <GlobalCommandBar open onOpenChange={vi.fn()} />
      </MemoryRouter>,
    );
    // As acoes rapidas so aparecem no modo "Acoes"; o padrao e "Navegar".
    fireEvent.click(screen.getByRole('button', { name: 'Ações' }));
  });

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it.each([
    ['Novo contato', '/contatos?novo=1'],
    ['Nova interação', '/interacoes?novo=1'],
    ['Nova empresa', '/empresas?novo=1'],
  ])('%s navega para %s', (label, destino) => {
    fireEvent.click(screen.getByText(label));
    expect(navigate).toHaveBeenCalledWith(destino);
  });
});
