import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';

type Permissao = { id: string; module: string | null; name: string; action: string };
type Vinculo = { role: string; permission_id: string };

const estado = vi.hoisted(() => ({
  permissoes: [] as Permissao[],
  vinculos: [] as Vinculo[],
  escrito: [] as Array<{ tipo: 'insert' | 'delete'; role?: string; permission_id?: string }>,
  erroEscrita: null as { message: string } | null,
  erroPermissoes: null as { message: string } | null,
}));

const resposta = (dados: unknown, erro: unknown) => Promise.resolve({ data: dados, error: erro });

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (tabela: string) => {
      if (tabela === 'permissions') {
        return {
          select: () => ({
            order: () => ({ limit: () => resposta(estado.permissoes, estado.erroPermissoes) }),
          }),
        };
      }
      if (tabela === 'role_permissions') {
        return {
          select: () => ({ limit: () => resposta(estado.vinculos, null) }),
          delete: () => ({
            eq: (coluna: string, valor: string) => ({
              eq: (_coluna2: string, valor2: string) => {
                estado.escrito.push({ tipo: 'delete', [coluna]: valor, permission_id: valor2 });
                return Promise.resolve({ error: estado.erroEscrita });
              },
            }),
          }),
          insert: (linha: { role: string; permission_id: string }) => {
            estado.escrito.push({ tipo: 'insert', ...linha });
            return Promise.resolve({ error: estado.erroEscrita });
          },
        };
      }
      return { select: () => ({ limit: () => resposta([], null) }) };
    },
    rpc: () => Promise.resolve({ data: true, error: null }),
  },
}));

vi.mock('@/hooks/useIsAdmin', () => ({ useIsAdmin: () => ({ isAdmin: true, isLoading: false }) }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u-1' } }) }));
vi.mock('react-helmet-async', () => ({ Helmet: () => null }));
vi.mock('@/hooks/use-toast', () => ({ useToast: () => ({ toast: vi.fn() }) }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (tabela: string) => {
      if (tabela === 'permissions') {
        return encadeavel(() => ({ data: estado.permissoes, error: estado.erroPermissoes }));
      }
      if (tabela === 'role_permissions') {
        const obj = encadeavel(() => ({ data: estado.vinculos, error: null }));
        obj.select = () => ({
          limit: () => Promise.resolve({ data: estado.vinculos, error: null }),
        });
        obj.delete = () => ({
          eq: (coluna: string, valor: string) => ({
            eq: (_c: string, valor2: string) => {
              estado.escrito.push({ tipo: 'delete', [coluna]: valor, permission_id: valor2 });
              return Promise.resolve({ error: estado.erroEscrita });
            },
          }),
        });
        obj.insert = (linha: { role: string; permission_id: string }) => {
          estado.escrito.push({ tipo: 'insert', ...linha });
          return Promise.resolve({ error: estado.erroEscrita });
        };
        return obj;
      }
      return encadeavel(() => ({ data: [], error: null }));
    },
    rpc: () => Promise.resolve({ data: true, error: null }),
  },
}));

const { default: RolePermissionsPage } = await import('@/pages/RolePermissionsPage');

const renderPage = () => {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={qc}>
      <RolePermissionsPage />
    </QueryClientProvider>,
  );
};

describe('RolePermissionsPage (editor)', () => {
  beforeEach(() => {
    estado.permissoes = [{ id: 'p1', module: 'vendas', name: 'view_sales', action: 'read' }];
    estado.vinculos = [{ role: 'manager', permission_id: 'p1' }];
    estado.escrito = [];
    estado.erroEscrita = null;
    estado.erroPermissoes = null;
  });

  it('mostra um interruptor ligado para o papel que já tem a permissão', async () => {
    renderPage();

    const ligado = await screen.findByRole('switch', { name: /Remover view_sales para manager/i });
    expect(ligado).toHaveAttribute('data-state', 'checked');
    const desligado = screen.getByRole('switch', { name: /Conceder view_sales para salesperson/i });
    expect(desligado).toHaveAttribute('data-state', 'unchecked');
  });

  it('concede a permissão inserindo role_permissions', async () => {
    renderPage();

    await userEvent.click(await screen.findByRole('switch', { name: /Conceder view_sales para salesperson/i }));

    await waitFor(() => {
      expect(estado.escrito).toContainEqual({ tipo: 'insert', role: 'salesperson', permission_id: 'p1' });
    });
    await waitFor(() => {
      expect(screen.getByRole('switch', { name: /Remover view_sales para salesperson/i })).toHaveAttribute('data-state', 'checked');
    });
  });

  it('remove a permissão apagando o vínculo do papel', async () => {
    renderPage();

    await userEvent.click(await screen.findByRole('switch', { name: /Remover view_sales para manager/i }));

    await waitFor(() => {
      expect(estado.escrito).toContainEqual({ tipo: 'delete', role: 'manager', permission_id: 'p1' });
    });
  });
});
