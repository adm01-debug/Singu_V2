import type { PropsWithChildren } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { HelmetProvider } from 'react-helmet-async';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { ContactTasksPanel } from '@/components/contact-detail/ContactTasksPanel';
import Inbox from '../Inbox';
import Tarefas from '../Tarefas';

const m = vi.hoisted(() => ({
  rpc: vi.fn(), query: vi.fn(), avisoDesfazer: vi.fn(), avisoErro: vi.fn(),
  inter: { interactions: [] as unknown[], loading: false, error: null as Error | null, fetchInteractions: vi.fn() },
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('@/hooks/useInteractions', () => ({ useInteractions: () => m.inter }));
vi.mock('@/hooks/useActionToast', () => ({ useActionToast: () => ({ destructive: m.avisoDesfazer }) }));
vi.mock('@/components/layout/Header', () => ({ Header: ({ subtitle }: { subtitle?: string }) => <p>{subtitle}</p> }));
vi.mock('@/components/seo/SEOHead', () => ({ SEOHead: () => null }));
vi.mock('@/lib/logger', () => ({ logger: { warn: vi.fn(), error: vi.fn(), info: vi.fn(), debug: vi.fn() } }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: m.avisoErro } }));
vi.mock('@/lib/externalData', () => ({
  callExternalRpc: m.rpc, queryExternalData: m.query, updateExternalData: vi.fn(), deleteExternalData: vi.fn(),
}));

const tarefa = { id: 't1', title: 'Ligar para a Aurora', status: 'pending', priority: 'high', due_date: '2026-12-01', created_at: '2026-12-01' };
const falha = { data: null, error: new Error('500') };

function abrir(tela: JSX.Element) {
  const cache = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const Casca = ({ children }: PropsWithChildren) => (
    <HelmetProvider><QueryClientProvider client={cache}><MemoryRouter>{children}</MemoryRouter></QueryClientProvider></HelmetProvider>
  );
  return render(tela, { wrapper: Casca });
}

/** Responde cada RPC pelo nome; o que não estiver no mapa volta vazio. */
const responder = (mapa: Record<string, unknown>) =>
  m.rpc.mockImplementation((nome: string) => mapa[nome] ?? Promise.resolve({ data: [], error: null }));

beforeEach(() => {
  vi.clearAllMocks();
  m.query.mockResolvedValue(falha);
  Object.assign(m.inter, { interactions: [], loading: false, error: null });
});

describe('Tarefas', () => {
  it('mostra erro, e não "nenhuma tarefa", quando a busca falha, e recupera ao tentar de novo', async () => {
    m.rpc.mockResolvedValue(falha);
    abrir(<Tarefas />);
    expect(await screen.findByText('Não foi possível carregar as tarefas')).toBeInTheDocument();
    expect(screen.queryByText('Nenhuma tarefa pendente')).toBeNull();
    expect(screen.getAllByText('-')).toHaveLength(4);

    responder({ get_all_tasks: Promise.resolve({ data: [tarefa], error: null }) });
    fireEvent.click(screen.getByRole('button', { name: 'Tentar de novo' }));
    expect(await screen.findByText('Ligar para a Aurora')).toBeInTheDocument();
  });

  it('só avisa "Tarefa concluída" depois que o servidor grava', async () => {
    const servidor: { responder?: (v: unknown) => void } = {};
    responder({
      get_all_tasks: Promise.resolve({ data: [tarefa], error: null }),
      complete_task: new Promise((r) => { servidor.responder = r; }),
    });
    abrir(<Tarefas />);
    await screen.findByText('Ligar para a Aurora');
    fireEvent.click(screen.getByRole('button', { name: 'Marcar tarefa como concluída' }));
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('complete_task', expect.anything()));
    expect(m.avisoDesfazer).not.toHaveBeenCalled();
    servidor.responder?.({ data: true, error: null });
    await waitFor(() => expect(m.avisoDesfazer).toHaveBeenCalledWith(expect.objectContaining({ message: 'Tarefa concluída' })));
  });

  it('com a gravação recusada, mostra só o erro', async () => {
    responder({
      get_all_tasks: Promise.resolve({ data: [tarefa], error: null }),
      complete_task: Promise.resolve(falha),
    });
    abrir(<Tarefas />);
    await screen.findByText('Ligar para a Aurora');
    fireEvent.click(screen.getByRole('button', { name: 'Marcar tarefa como concluída' }));
    await waitFor(() => expect(m.avisoErro).toHaveBeenCalledWith('Erro ao concluir tarefa'));
    expect(m.avisoDesfazer).not.toHaveBeenCalled();
    expect(await screen.findByText('Ligar para a Aurora')).toBeInTheDocument();
  });
});

describe('Inbox', () => {
  it('não diz "Inbox Zero" quando a busca falha', async () => {
    m.rpc.mockResolvedValue(falha);
    abrir(<Inbox />);
    expect(await screen.findByText('Não foi possível carregar suas pendências')).toBeInTheDocument();
    expect(screen.getByText('Não foi possível carregar')).toBeInTheDocument();
    expect(screen.queryByText(/Inbox Zero/)).toBeNull();
  });

  it('com parte das buscas em erro, mantém a lista e avisa', async () => {
    responder({ get_overdue_tasks: Promise.resolve({ data: [tarefa], error: null }), get_pending_tasks: Promise.resolve(falha) });
    abrir(<Inbox />);
    expect(await screen.findByText('Parte das pendências não carregou.')).toBeInTheDocument();
    expect(screen.getAllByText('Ligar para a Aurora').length).toBeGreaterThan(0);
  });

  it('continua dizendo "Inbox Zero" quando tudo carregou e não há nada', async () => {
    responder({});
    abrir(<Inbox />);
    expect(await screen.findByText(/Inbox Zero/)).toBeInTheDocument();
  });
});

describe('Tarefas na ficha do contato', () => {
  it('mostra erro, e não "nenhuma tarefa", quando a busca falha', async () => {
    m.rpc.mockResolvedValue(falha);
    abrir(<ContactTasksPanel contactId="c1" />);
    expect(await screen.findByText('Não foi possível carregar as tarefas')).toBeInTheDocument();
    expect(screen.queryByText('Nenhuma tarefa para este contato.')).toBeNull();
  });
});
