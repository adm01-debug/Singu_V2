import { cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { CasoRevisao } from '@/hooks/useFilaRevisao';

/**
 * Renderiza a PÁGINA inteira da Fila de Revisão (não só o cartão), com o cliente Supabase
 * simulado no contrato das RPCs: a lista sai de `revisao_fila_listar` e a decisão passa por
 * `revisao_decidir`; o estado é mantido aqui para provar que o caso sai dos pendentes.
 */
const estado = vi.hoisted(() => ({
  casos: [] as CasoRevisao[],
  papeis: ['inteligencia_comercial'] as string[],
  chamadasRpc: [] as { fn: string; args?: Record<string, unknown> }[],
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u-1' } }) }));
vi.mock('react-helmet-async', () => ({ Helmet: ({ children }: { children?: React.ReactNode }) => <>{children}</> }));
vi.mock('@/components/feedback/AriaLiveRegion', () => ({ useAriaLiveRegion: () => ({ announce: () => {} }) }));

function caso(id: string, titulo: string, tipo = 'lead_bitrix_vinculo'): CasoRevisao {
  return {
    id, tipo, chave_origem: `chave-${id}`, origem: 'ligar_leads_bitrix',
    payload: { titulo, motivo_texto: 'Empresa ligada só pelo domínio do e-mail', proposta: { Empresa: 'Acme Brindes', Ação: 'ligar empresa' }, prova: { Domínio: 'acme.com.br' }, referencias: { company_id: 'emp-1' } },
    status: 'pendente', decidido_por: null, decidido_em: null, motivo: null, created_at: '2026-12-25T10:00:00Z',
  };
}

function rpc(fn: string, args?: Record<string, unknown>) {
  estado.chamadasRpc.push({ fn, args });
  if (fn === 'revisao_fila_contagem') {
    const conta = estado.casos.map((c) => c.status);
    return {
      data: [{ tipo: 'lead_bitrix_vinculo', pendentes: conta.filter((s) => s === 'pendente').length, aprovadas: conta.filter((s) => s === 'aprovada').length, recusadas: conta.filter((s) => s === 'recusada').length }],
      error: null,
    };
  }
  if (fn === 'revisao_fila_listar') {
    const status = (args?.p_status as string | null) ?? null;
    const lista = estado.casos.filter((c) => !status || c.status === status);
    return { data: lista.map((c) => ({ ...c })), error: null };
  }
  if (fn === 'revisao_decidir') {
    const p = args as { p_id: string; p_decisao: 'aprovada' | 'recusada'; p_motivo: string | null };
    estado.casos = estado.casos.map((c) => c.id === p.p_id ? { ...c, status: p.p_decisao, decidido_por: 'u-1', decidido_em: '2027-01-02T10:00:00Z', motivo: p.p_motivo } : c);
    return { data: { status: 'success' }, error: null };
  }
  return { data: [], error: null };
}

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    auth: { onAuthStateChange: () => ({ data: { subscription: { unsubscribe: () => {} } } }), getSession: () => Promise.resolve({ data: { session: null } }) },
    rpc: (fn: string, args?: Record<string, unknown>) => Promise.resolve(rpc(fn, args)),
    from: () => ({
      select: () => ({ eq: () => ({ order: () => Promise.resolve({ data: [], error: null }) }) }),
    }),
  },
}));

vi.mock('@/hooks/useRBAC', () => ({
  useRBAC: () => ({ hasRole: (r: string) => estado.papeis.includes(r), hasPermission: () => true, hasModuleAccess: () => true, isLoading: false, isError: false, userRoles: estado.papeis }),
}));

const { default: FilaRevisao } = await import('@/pages/FilaRevisao');

function renderizar() {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={qc}>
      <MemoryRouter>
        <FilaRevisao />
      </MemoryRouter>
    </QueryClientProvider>,
  );
}

describe('FilaRevisao — página inteira', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    estado.chamadasRpc = [];
    estado.papeis = ['inteligencia_comercial'];
    estado.casos = [caso('c1', 'Lead 18 → Untitled'), caso('c2', 'Lead 50 → Cristielly Gouveia')];
  });
  afterEach(cleanup);

  it('mostra título, contagem por tipo, os casos da lista e os botões', async () => {
    renderizar();
    expect(await screen.findByRole('heading', { name: 'Fila de revisão' })).toBeInTheDocument();
    expect(await screen.findByText('Pendentes por tipo (2)')).toBeInTheDocument();
    const cartao1 = await screen.findByRole('article', { name: 'Lead 18 → Untitled' });
    expect(within(cartao1).getByText('Proposta')).toBeInTheDocument();
    expect(within(cartao1).getByText('Prova')).toBeInTheDocument();
    expect(within(cartao1).getByRole('button', { name: /Aprovar/ })).toBeInTheDocument();
    expect(within(cartao1).getByRole('button', { name: /Recusar/ })).toBeInTheDocument();
    expect(screen.getByRole('article', { name: 'Lead 50 → Cristielly Gouveia' })).toBeInTheDocument();
    expect(estado.chamadasRpc.some((c) => c.fn === 'revisao_fila_listar' && c.args?.p_status === 'pendente')).toBe(true);
  });

  it('aprovar pela tela chama revisao_decidir com id e decisão certos e o caso sai dos pendentes', async () => {
    renderizar();
    const cartao1 = await screen.findByRole('article', { name: 'Lead 18 → Untitled' });
    fireEvent.click(within(cartao1).getByRole('button', { name: /Aprovar/ }));
    await waitFor(() => expect(estado.chamadasRpc.some((c) => c.fn === 'revisao_decidir')).toBe(true));
    const chamada = estado.chamadasRpc.find((c) => c.fn === 'revisao_decidir')!;
    expect(chamada.args).toEqual({ p_id: 'c1', p_decisao: 'aprovada', p_motivo: null });
    await waitFor(() => expect(screen.queryByRole('article', { name: 'Lead 18 → Untitled' })).not.toBeInTheDocument());
    expect(screen.getByRole('article', { name: 'Lead 50 → Cristielly Gouveia' })).toBeInTheDocument();
    expect(await screen.findByText('Pendentes por tipo (1)')).toBeInTheDocument();
  });

  it('recusar com motivo pela tela chama revisao_decidir com o motivo e o caso sai dos pendentes', async () => {
    renderizar();
    const cartao2 = await screen.findByRole('article', { name: 'Lead 50 → Cristielly Gouveia' });
    fireEvent.click(within(cartao2).getByRole('button', { name: /Recusar/ }));
    fireEvent.change(screen.getByLabelText('Motivo (obrigatório)'), { target: { value: 'Empresa errada' } });
    const confirmar = screen.getAllByRole('button', { name: 'Recusar' }).at(-1)!;
    // confirmar só habilita com motivo (verificado no teste do cartão)
    fireEvent.click(confirmar);
    await waitFor(() => expect(estado.chamadasRpc.some((c) => c.fn === 'revisao_decidir')).toBe(true));
    const chamada = estado.chamadasRpc.find((c) => c.fn === 'revisao_decidir')!;
    expect(chamada.args).toEqual({ p_id: 'c2', p_decisao: 'recusada', p_motivo: 'Empresa errada' });
    await waitFor(() => expect(screen.queryByRole('article', { name: 'Lead 50 → Cristielly Gouveia' })).not.toBeInTheDocument());
    expect(screen.getByRole('article', { name: 'Lead 18 → Untitled' })).toBeInTheDocument();
  });

  it('quem não decide só acompanha a página', async () => {
    estado.papeis = [];
    renderizar();
    const cartao1 = await screen.findByRole('article', { name: 'Lead 18 → Untitled' });
    expect(within(cartao1).queryByRole('button', { name: /Aprovar/ })).not.toBeInTheDocument();
    expect(screen.getByText(/Só admin, gestor ou Inteligência Comercial decidem/)).toBeInTheDocument();
  });
});
