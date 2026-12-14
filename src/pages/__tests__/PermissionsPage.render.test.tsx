import { render, screen } from '@testing-library/react';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';

type Row = { id: string; module: string | null; name: string; action: string; description: string | null; created_at: string };

const estado = vi.hoisted(() => ({ rows: [] as Row[], erro: null as { message: string } | null }));

vi.mock('@/hooks/useIsAdmin', () => ({ useIsAdmin: () => ({ isAdmin: true, isLoading: false }) }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u-1' } }) }));
vi.mock('react-helmet-async', () => ({ Helmet: () => null }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: () => ({
      select: () => ({
        order: () => ({ limit: () => Promise.resolve({ data: estado.rows, error: estado.erro }) }),
      }),
    }),
  },
}));

const { default: PermissionsPage } = await import('@/pages/PermissionsPage');

const renderPage = () => {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={qc}>
      <PermissionsPage />
    </QueryClientProvider>,
  );
};

describe('PermissionsPage', () => {
  beforeEach(() => {
    estado.rows = [];
    estado.erro = null;
  });

  it('lista as permissões agrupadas por módulo', async () => {
    estado.rows = [
      { id: 'p1', module: 'vendas', name: 'view_sales', action: 'read', description: 'Ver vendas', created_at: '2026-01-01' },
    ];
    renderPage();

    expect(await screen.findByText('view_sales')).toBeInTheDocument();
    expect(screen.getByText('vendas')).toBeInTheDocument();
    expect(screen.getByText('Ver vendas')).toBeInTheDocument();
  });

  it('mostra estado vazio quando a matriz RBAC não tem permissão', async () => {
    renderPage();

    expect(await screen.findByText('Nenhuma permissão cadastrada')).toBeInTheDocument();
  });

  it('mostra o erro em vez de uma lista vazia silenciosa', async () => {
    estado.erro = { message: 'permission denied for table permissions' };
    renderPage();

    expect(await screen.findByText('Não foi possível carregar as permissões')).toBeInTheDocument();
    expect(screen.queryByText('Nenhuma permissão cadastrada')).not.toBeInTheDocument();
  });
});
