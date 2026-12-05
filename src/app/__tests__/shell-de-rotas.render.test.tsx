import { createElement, type ReactNode } from 'react';
import { MemoryRouter } from 'react-router-dom';
import { render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

/**
 * UX-001, prova de wiring: a rota-pai <AppShell /> tem de entregar o conteúdo
 * da rota DENTRO do shell (Outlet + guardas na ordem certa), e tem de deixar
 * fora dele as rotas que não levam shell.
 *
 * O AppLayout real é trocado por um marcador: quem é o shell de verdade está
 * travado em shell-de-rotas.test.ts, aqui o que se mede é o aninhamento.
 */
vi.mock('@/components/layout/AppLayout', () => ({
  AppLayout: ({ children }: { children: ReactNode }) => (
    <div data-testid="shell">{children}</div>
  ),
}));
vi.mock('@/hooks/useAuth', () => ({
  RequireAuth: ({ children }: { children: ReactNode }) => <>{children}</>,
  useAuth: () => ({ user: { id: 'dono' }, signOut: vi.fn() }),
}));
vi.mock('@/pages/Index', () => ({ default: () => <div>pagina:Index</div> }));
vi.mock('@/hooks/useWebVitals', () => ({ useWebVitals: vi.fn() }));
vi.mock('@/hooks/useViewTransitions', () => ({ useViewTransitions: vi.fn() }));
vi.mock('@/hooks/useOnlineStatus', () => ({ useOnlineStatus: vi.fn() }));
vi.mock('@/hooks/useCircuitBreakerHandler', () => ({ useCircuitBreakerHandler: vi.fn() }));
vi.mock('@/components/auth/RequirePermission', () => ({
  RequirePermission: ({ children }: { children: ReactNode }) => <>{children}</>,
}));
// Toda página/guarda de lazyPages vira um stub: com children, repassa; sem, imprime o nome.
vi.mock('../lazyPages', async (importOriginal) => {
  const real = (await importOriginal()) as Record<string, unknown>;
  const stub = (nome: string) => ({ children }: { children?: ReactNode }) =>
    createElement('div', null, children ?? `pagina:${nome}`);
  return Object.fromEntries(Object.keys(real).map((nome) => [nome, stub(nome)]));
});

async function renderRota(rota: string) {
  const { AppRoutes } = await import('../AppRoutes');
  return render(
    <MemoryRouter initialEntries={[rota]}>
      <AppRoutes />
    </MemoryRouter>,
  );
}

describe('AppRoutes: aninhamento do shell', () => {
  it('/tarefas renderiza a página dentro do shell', async () => {
    await renderRota('/tarefas');
    const shell = await screen.findByTestId('shell');
    expect(shell).toContainElement(await screen.findByText('pagina:Tarefas'));
  });

  it('/admin/error-logs (rota de admin) também fica dentro do shell', async () => {
    await renderRota('/admin/error-logs');
    const shell = await screen.findByTestId('shell');
    expect(shell).toContainElement(await screen.findByText('pagina:AdminErrorLogs'));
  });

  it('/relatorio/:id fica fora do shell (view de impressão)', async () => {
    await renderRota('/relatorio/abc');
    expect(await screen.findByText('pagina:RelatorioContato')).toBeInTheDocument();
    expect(screen.queryByTestId('shell')).toBeNull();
  });

  it('/ entra na rota-pai e a pagina nao monta shell proprio', async () => {
    await renderRota('/');
    expect(await screen.findByText('pagina:Index')).toBeInTheDocument();
    expect(screen.getAllByTestId('shell')).toHaveLength(1);
  });
});
