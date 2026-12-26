import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, waitFor, fireEvent } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { TeamDashboardPanel } from '../TeamDashboardPanel';

/**
 * O painel lia `sales_team_members` (0 linhas, nenhuma tela grava) e por isso nunca aparecia.
 * A equipe agora vem dos perfis (`fn_listar_colegas` + o próprio) e a visibilidade segue a RLS:
 * só o papel manager lê negócios e interações dos outros.
 */
type Linha = Record<string, unknown>;
const banco = vi.hoisted(() => ({
  papeisDoUsuario: [] as string[],
  tabelas: {} as Record<string, Record<string, unknown>[]>,
  colegas: [] as { id: string; nome: string }[],
  erroEm: null as string | null,
  lidas: [] as string[],
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'eu' } }) }));

vi.mock('@/integrations/supabase/client', () => {
  const consulta = (tabela: string) => {
    let faixa: [number, number] = [0, 999];
    const resposta = () => {
      if (banco.erroEm === tabela) return { data: null, error: { message: 'falhou' } };
      return { data: (banco.tabelas[tabela] ?? []).slice(faixa[0], faixa[1] + 1), error: null };
    };
    const q = {
      select: () => q, eq: () => q, in: () => q, gte: () => q, order: () => q, limit: () => q,
      range: (de: number, ate: number) => { faixa = [de, ate]; return q; },
      maybeSingle: async () => ({ data: (banco.tabelas[tabela] ?? [])[0] ?? null, error: null }),
      then: (ok: (v: unknown) => unknown) => Promise.resolve(resposta()).then(ok),
    };
    return q;
  };
  return {
    supabase: {
      from: (tabela: string) => { banco.lidas.push(tabela); return consulta(tabela); },
      rpc: async (fn: string, args?: Linha) => {
        if (fn === 'has_role') return { data: banco.papeisDoUsuario.includes(args?._role as string), error: null };
        return { data: banco.colegas, error: null };
      },
    },
  };
});

const montar = () => render(
  <QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}>
    <MemoryRouter><TeamDashboardPanel /></MemoryRouter>
  </QueryClientProvider>,
);

beforeEach(() => {
  banco.papeisDoUsuario = [];
  banco.erroEm = null;
  banco.lidas = [];
  banco.colegas = [{ id: 'ana', nome: 'Ana Souza' }, { id: 'teste', nome: 'Conta de Teste' }];
  banco.tabelas = {
    profiles: [{ full_name: 'Bruno Lima' }],
    user_roles: [{ user_id: 'eu' }, { user_id: 'ana' }],
    deals: [
      { user_id: 'ana', valor: 30000, status: 'ganho' },
      { user_id: 'ana', valor: 5000, status: 'aberto' },
    ],
    // Mais de uma página, para o total não parar em 1000.
    interactions: Array.from({ length: 1200 }, () => ({ user_id: 'eu' })),
  };
});

describe('painel de performance do time', () => {
  it('gestor vê a equipe vinda dos perfis, com totais além de uma página', async () => {
    banco.papeisDoUsuario = ['manager'];
    montar();

    expect(await screen.findByText('Performance do Time (3 membros)')).toBeInTheDocument();
    expect(screen.getByText('Ana Souza')).toBeInTheDocument();
    expect(screen.getByText('Bruno Lima')).toBeInTheDocument();
    expect(screen.getByText('R$ 30.000')).toBeInTheDocument();
    expect(screen.getByText('R$ 5.0k')).toBeInTheDocument();
    expect(screen.getAllByText('1200').length).toBeGreaterThan(0);
    expect(banco.lidas).not.toContain('sales_team_members');
    expect(banco.lidas).not.toContain('user_roles');
  });

  it('admin que também é gestor não lista conta sem papel e sem atividade', async () => {
    banco.papeisDoUsuario = ['admin', 'manager'];
    montar();

    expect(await screen.findByText('Performance do Time (2 membros)')).toBeInTheDocument();
    expect(screen.queryByText('Conta de Teste')).not.toBeInTheDocument();
  });

  it('admin sem papel de gestor recebe a explicação, sem números que a RLS zeraria', async () => {
    banco.papeisDoUsuario = ['admin'];
    montar();

    const link = await screen.findByRole('link', { name: 'Gerenciar papéis' });
    expect(link).toHaveAttribute('href', '/admin/roles');
    expect(screen.queryByText('Ranking de Vendas')).not.toBeInTheDocument();
    expect(banco.lidas).not.toContain('deals');
  });

  it('vendedor não vê o painel', async () => {
    const { container } = montar();

    await waitFor(() => expect(container).toBeEmptyDOMElement());
    expect(banco.lidas).toEqual([]);
  });

  it('falha de leitura aparece como erro e permite tentar de novo', async () => {
    banco.papeisDoUsuario = ['manager'];
    banco.erroEm = 'deals';
    montar();

    const botao = await screen.findByRole('button', { name: 'Tentar novamente' });
    banco.erroEm = null;
    fireEvent.click(botao);
    expect(await screen.findByText('Ana Souza')).toBeInTheDocument();
  });
});
