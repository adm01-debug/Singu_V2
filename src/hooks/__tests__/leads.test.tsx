import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor, act } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

const mocks = vi.hoisted(() => ({
  from: vi.fn(),
  chamadas: [] as Array<{ metodo: string; args: unknown[] }>,
  resposta: { data: [] as unknown[], error: null as unknown, count: 0 },
  user: { id: 'usuario-A' } as { id: string } | null,
  logError: vi.fn(),
  toastError: vi.fn(),
  toastSuccess: vi.fn(),
}));

vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: mocks.user }) }));
vi.mock('@/lib/logger', () => ({ logger: { error: mocks.logError, warn: vi.fn(), info: vi.fn() } }));
vi.mock('sonner', () => ({ toast: { error: mocks.toastError, success: mocks.toastSuccess } }));

import {
  nomeDoLead, termoDeBusca, useAtualizarStatusLead, useLeads, TAMANHO_PAGINA, type LeadLinha,
} from '../useLeads';

interface Construtor extends PromiseLike<typeof mocks.resposta> {
  select: (...args: unknown[]) => Construtor;
  is: (...args: unknown[]) => Construtor;
  eq: (...args: unknown[]) => Construtor;
  not: (...args: unknown[]) => Construtor;
  or: (...args: unknown[]) => Construtor;
  order: (...args: unknown[]) => Construtor;
  range: (...args: unknown[]) => Construtor;
  update: (...args: unknown[]) => Construtor;
}

function construtor(tabela: string): Construtor {
  const registrar = (metodo: string) => (...args: unknown[]) => {
    mocks.chamadas.push({ metodo: `${tabela}.${metodo}`, args });
    return corrente;
  };
  const corrente: Construtor = {
    select: registrar('select'),
    is: registrar('is'),
    eq: registrar('eq'),
    not: registrar('not'),
    or: registrar('or'),
    order: registrar('order'),
    range: registrar('range'),
    update: registrar('update'),
    then: (ok, erro) => Promise.resolve(mocks.resposta).then(ok, erro),
  };
  return corrente;
}

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
}

const linhaDaView = (extra: Record<string, unknown> = {}) => ({
  id: 'l1', codigo: 'B24-46294', status: 'novo',
  empresa_nome: 'Padaria do Zé', empresa_cnpj: null,
  contato_nome: 'Ze da Silva', contato_email: 'ze@exemplo.com', contato_telefone: '4499990000',
  source_nome: 'WhatsApp', stage_nome: 'Novo Lead',
  company_nome: null, contact_nome_vinculado: null,
  temperatura: 'morno', score: 0, valor_estimado: null,
  company_id: null, contact_id: null,
  created_at: '2026-12-08T13:17:41+00:00', data_ultimo_contato: null, motivo_desqualificacao: null,
  owner_id: 'usuario-A', created_by_id: null,
  ...extra,
});

function argumentos(metodo: string): unknown[][] {
  return mocks.chamadas.filter((c) => c.metodo === metodo).map((c) => c.args);
}

beforeEach(() => {
  vi.clearAllMocks();
  mocks.user = { id: 'usuario-A' };
  mocks.chamadas = [];
  mocks.resposta = { data: [], error: null, count: 0 };
  mocks.from.mockImplementation((tabela: string) => construtor(tabela));
});

describe('useLeads', () => {
  it('lê vw_leads_full com paginação no servidor e devolve o total', async () => {
    mocks.resposta = { data: [linhaDaView()], error: null, count: 137 };
    const { result } = renderHook(() => useLeads({ status: 'todos', busca: '', pagina: 2 }), { wrapper: envolver() });
    await waitFor(() => expect(result.current.carregando).toBe(false));

    expect(mocks.from).toHaveBeenCalledWith('vw_leads_full');
    expect(argumentos('vw_leads_full.range')[0]).toEqual([2 * TAMANHO_PAGINA, 3 * TAMANHO_PAGINA - 1]);
    expect(result.current.total).toBe(137);
    expect(result.current.paginas).toBe(Math.ceil(137 / TAMANHO_PAGINA));
    expect(result.current.leads[0]).toMatchObject({
      id: 'l1', status: 'novo', empresaNome: 'Padaria do Zé', origem: 'WhatsApp', etapa: 'Novo Lead',
    });
  });

  it('a fila traz só o que espera distribuição, do mais antigo para o mais novo', async () => {
    mocks.resposta = {
      data: [
        linhaDaView({ owner_id: null, origem_sistema: 'site', lead_captado_id: 'ped-1', na_fila_desde: '2026-12-27T13:00:00Z', motivo_fila: 'sem_vendedor', aceita_contato: null, pendencias: ['empresa', 'email'], divergencias: ['telefone'] }),
        linhaDaView({ id: 'l2' }),
      ],
      error: null, count: 2,
    };
    const { result } = renderHook(() => useLeads({ status: 'todos', busca: '', pagina: 0, fila: true }), { wrapper: envolver() });
    await waitFor(() => expect(result.current.leads).toHaveLength(2));
    expect(argumentos('vw_leads_full.not')).toEqual([['na_fila_desde', 'is', null]]);
    expect(argumentos('vw_leads_full.order')[0]).toEqual(['na_fila_desde', { ascending: true }]);
    expect(result.current.leads[0]).toMatchObject({
      meu: false, nomeInformado: 'Ze da Silva',
      entrada: { leadCaptadoId: 'ped-1', semVendedor: true, naoQuerMensagem: false, pendencias: ['empresa no cadastro', 'e-mail'], divergencias: ['telefone'] },
    });
    // lead antigo do Bitrix: sem entrada, e o dono continua mudando o status
    expect(result.current.leads[1]).toMatchObject({ meu: true, entrada: null });
  });

  it('filtra por status só quando o filtro não é "todos"', async () => {
    const { result } = renderHook(() => useLeads({ status: 'qualificado', busca: '', pagina: 0 }), { wrapper: envolver() });
    await waitFor(() => expect(result.current.carregando).toBe(false));
    expect(argumentos('vw_leads_full.eq')).toContainEqual(['status', 'qualificado']);
  });

  it('busca nos campos da captação e nos nomes do cadastro vinculado', async () => {
    const { result } = renderHook(() => useLeads({ status: 'todos', busca: 'padaria', pagina: 0 }), { wrapper: envolver() });
    await waitFor(() => expect(result.current.carregando).toBe(false));
    const filtro = String(argumentos('vw_leads_full.or')[0][0]);
    expect(filtro).toContain('contato_nome.ilike.%padaria%');
    expect(filtro).toContain('contact_nome_vinculado.ilike.%padaria%');
    expect(filtro).toContain('company_nome.ilike.%padaria%');
    expect(filtro).toContain('codigo.ilike.%padaria%');
  });

  it('o nome do cadastro vinculado vence o que veio na captação', async () => {
    mocks.resposta = {
      data: [linhaDaView({ contato_nome: '', contact_nome_vinculado: 'Maria Souza', company_nome: 'Mercado Central' })],
      error: null,
      count: 1,
    };
    const { result } = renderHook(() => useLeads({ status: 'todos', busca: '', pagina: 0 }), { wrapper: envolver() });
    await waitFor(() => expect(result.current.leads).toHaveLength(1));
    expect(result.current.leads[0].contatoNome).toBe('Maria Souza');
    expect(result.current.leads[0].empresaNome).toBe('Mercado Central');
  });

  it('sem usuário autenticado não consulta', async () => {
    mocks.user = null;
    const { result } = renderHook(() => useLeads({ status: 'todos', busca: '', pagina: 0 }), { wrapper: envolver() });
    await waitFor(() => expect(result.current.total).toBe(0));
    expect(mocks.from).not.toHaveBeenCalled();
  });
});

describe('termoDeBusca', () => {
  it('tira vírgula e parênteses, que são sintaxe do or() do PostgREST', () => {
    expect(termoDeBusca('  pão, (quente) 100% ')).toBe('pão quente 100');
    expect(termoDeBusca('   ')).toBe('');
  });
});

describe('nomeDoLead', () => {
  const base: LeadLinha = {
    id: 'l1', codigo: 'B24-1', status: 'novo', empresaNome: null, empresaCnpj: null,
    contatoNome: null, contatoEmail: null, contatoTelefone: null, origem: null, etapa: null,
    temperatura: null, score: null, valorEstimado: null, companyId: null, contactId: null,
    criadoEm: null, ultimoContatoEm: null, motivoDesqualificacao: null, meu: true, nomeInformado: null, abreContato: true, entrada: null,
  };

  it('cai do contato para a empresa, telefone e código antes de desistir', () => {
    expect(nomeDoLead({ ...base, contatoNome: 'Ana' })).toBe('Ana');
    expect(nomeDoLead({ ...base, empresaNome: 'Mercado' })).toBe('Mercado');
    expect(nomeDoLead({ ...base, contatoTelefone: '4499' })).toBe('4499');
    expect(nomeDoLead(base)).toBe('B24-1');
    expect(nomeDoLead({ ...base, codigo: null })).toBe('Lead sem identificação');
  });
});

describe('useAtualizarStatusLead', () => {
  it('grava na tabela leads e carimba a data do contato', async () => {
    const { result } = renderHook(() => useAtualizarStatusLead(), { wrapper: envolver() });
    await act(async () => { result.current.mutate({ id: 'l1', status: 'contatado' }); });
    await waitFor(() => expect(mocks.toastSuccess).toHaveBeenCalled());

    expect(mocks.from).toHaveBeenCalledWith('leads');
    const campos = argumentos('leads.update')[0][0] as Record<string, string>;
    expect(campos.status).toBe('contatado');
    expect(campos.data_ultimo_contato).toBeTruthy();
    expect(argumentos('leads.eq')[0]).toEqual(['id', 'l1']);
  });

  it('desqualificar guarda o motivo e qualificar carimba a data de qualificação', async () => {
    const { result } = renderHook(() => useAtualizarStatusLead(), { wrapper: envolver() });
    await act(async () => { result.current.mutate({ id: 'l1', status: 'desqualificado', motivo: 'sem fit' }); });
    await waitFor(() => expect(mocks.toastSuccess).toHaveBeenCalled());
    expect((argumentos('leads.update')[0][0] as Record<string, string>).motivo_desqualificacao).toBe('sem fit');

    mocks.chamadas = [];
    await act(async () => { result.current.mutate({ id: 'l2', status: 'qualificado' }); });
    await waitFor(() => expect(argumentos('leads.update').length).toBe(1));
    expect((argumentos('leads.update')[0][0] as Record<string, string>).data_qualificacao).toBeTruthy();
  });

  it('erro do banco vira aviso na tela e log', async () => {
    mocks.resposta = { data: [], error: new Error('policy recusou'), count: 0 };
    const { result } = renderHook(() => useAtualizarStatusLead(), { wrapper: envolver() });
    await act(async () => { result.current.mutate({ id: 'l1', status: 'contatado' }); });
    await waitFor(() => expect(mocks.toastError).toHaveBeenCalled());
    expect(mocks.logError).toHaveBeenCalled();
  });
});
