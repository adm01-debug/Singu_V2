import React, { type PropsWithChildren } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  montarArgsCriarTarefa, useAllTasks, useContactTasks, useCreateTask,
  useDeleteTask, useOverdueTasks, usePendingTasks, useUpdateTask,
} from '@/hooks/useTasks';

const state = vi.hoisted(() => ({
  user: { id: 'usuario-A' } as { id: string } | null,
  rpc: vi.fn(), query: vi.fn(), update: vi.fn(), remove: vi.fn(),
  success: vi.fn(), error: vi.fn(), warn: vi.fn(), logError: vi.fn(),
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: state.user }) }));
vi.mock('sonner', () => ({ toast: { success: state.success, error: state.error } }));
vi.mock('@/lib/logger', () => ({ logger: { warn: state.warn, error: state.logError } }));
vi.mock('@/lib/externalData', () => ({
  callExternalRpc: state.rpc, queryExternalData: state.query,
  updateExternalData: state.update, deleteExternalData: state.remove,
}));

let cache: QueryClient;
const wrapper = ({ children }: PropsWithChildren) => <QueryClientProvider client={cache}>{children}</QueryClientProvider>;

beforeEach(() => {
  vi.clearAllMocks();
  state.user = { id: 'usuario-A' };
  cache = new QueryClient({ defaultOptions: { queries: { retry: false, gcTime: Infinity } } });
});

describe('montarArgsCriarTarefa', () => {
  it('converte os nomes do Task para os parametros p_ da RPC', () => {
    const args = montarArgsCriarTarefa({ title: ' Ligar ', due_date: '2026-12-20T10:00:00.000Z', company_id: 'e1' });
    expect(args).toEqual({
      p_title: ' Ligar ',
      p_due_date: '2026-12-20',
      p_company_id: 'e1',
      p_task_type: 'todo',
      p_priority: 'medium',
      p_description: null,
      p_contact_id: null,
    });
  });

  it('usa hoje quando a tarefa nao tem vencimento e recusa entrada invalida', () => {
    expect(montarArgsCriarTarefa({ title: 'Sem data' }).p_due_date).toBe(new Date().toISOString().slice(0, 10));
    expect(() => montarArgsCriarTarefa({ title: '   ' })).toThrow(/obrigatório/);
    expect(() => montarArgsCriarTarefa({ title: 'x', due_date: 'data-ruim' })).toThrow(/inválida/);
  });
});

describe('consultas de tarefas', () => {
  it('normaliza id/task_id nas tarefas pendentes devolvidas pela RPC', async () => {
    state.rpc.mockResolvedValue({ data: [{ task_id: 't1', title: 'A' }], error: null });
    const { result } = renderHook(usePendingTasks, { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(state.rpc).toHaveBeenCalledWith('get_pending_tasks', { p_user_id: 'usuario-A' });
    expect(result.current.data).toEqual([{ task_id: 't1', id: 't1', title: 'A' }]);
  });

  it('cai na tabela quando a RPC de pendentes falha', async () => {
    state.rpc.mockResolvedValue({ data: null, error: new Error('sem rpc') });
    state.query.mockResolvedValue({ data: [{ id: 't2', title: 'B' }], error: null });
    const { result } = renderHook(usePendingTasks, { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(state.query).toHaveBeenCalledWith(expect.objectContaining({ table: 'tasks' }));
    expect(result.current.data).toEqual([{ id: 't2', title: 'B' }]);
  });

  it('avisa erro, e nao lista vazia, quando a queda para a tabela tambem falha', async () => {
    state.rpc.mockResolvedValue({ data: null, error: new Error('sem rpc') });
    state.query.mockResolvedValue({ data: null, error: new Error('sem tabela') });
    const { result } = renderHook(usePendingTasks, { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.data).toBeUndefined();
  });

  it('avisa erro quando a busca de tarefas atrasadas falha', async () => {
    state.rpc.mockResolvedValue({ data: null, error: new Error('sem rpc') });
    const { result } = renderHook(useOverdueTasks, { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('monta titulo legivel nas tarefas atrasadas', async () => {
    state.rpc.mockResolvedValue({ data: [
      { id: 't1', task_type: 'reminder', company_name: 'Empresa Um', due_date: '2026-12-01' },
      { id: 't2', title: 'Ja tem titulo', due_date: '2026-12-02' },
    ], error: null });
    const { result } = renderHook(useOverdueTasks, { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0]).toMatchObject({ title: 'Lembrete: Empresa Um', created_at: '2026-12-01' });
    expect(result.current.data?.[1]).toMatchObject({ title: 'Ja tem titulo' });
  });

  it('filtra por status no cliente e cai na tabela com filtro quando a RPC falha', async () => {
    state.rpc.mockResolvedValue({ data: [{ id: 't1', title: 'A', status: 'done' }, { id: 't2', title: 'B', status: 'todo' }], error: null });
    const filtrado = renderHook(() => useAllTasks('done'), { wrapper });
    await waitFor(() => expect(filtrado.result.current.isSuccess).toBe(true));
    expect(filtrado.result.current.data).toEqual([{ id: 't1', title: 'A', status: 'done' }]);

    vi.clearAllMocks();
    state.rpc.mockResolvedValue({ data: null, error: new Error('sem rpc') });
    state.query.mockResolvedValue({ data: [{ id: 't3', title: 'C' }], error: null });
    const queda = renderHook(() => useAllTasks('todo'), { wrapper });
    await waitFor(() => expect(queda.result.current.isSuccess).toBe(true));
    expect(state.query).toHaveBeenCalledWith(expect.objectContaining({
      filters: [{ type: 'eq', column: 'status', value: 'todo' }],
    }));
  });

  it('carrega as tarefas de um contato pela RPC e pela tabela', async () => {
    state.rpc.mockResolvedValue({ data: [{ id: 't1', title: 'A' }], error: null });
    const porRpc = renderHook(() => useContactTasks('c1'), { wrapper });
    await waitFor(() => expect(porRpc.result.current.isSuccess).toBe(true));
    expect(state.rpc).toHaveBeenCalledWith('get_tasks_by_contact', { p_contact_id: 'c1' });

    vi.clearAllMocks();
    state.rpc.mockResolvedValue({ data: null, error: new Error('sem rpc') });
    state.query.mockResolvedValue({ data: [{ id: 't2', title: 'B' }], error: null });
    const porTabela = renderHook(() => useContactTasks('c2'), { wrapper });
    await waitFor(() => expect(porTabela.result.current.isSuccess).toBe(true));
    expect(state.query).toHaveBeenCalledWith(expect.objectContaining({
      filters: [{ type: 'eq', column: 'contact_id', value: 'c2' }],
    }));
  });

  it('nao consulta sem usuario logado', () => {
    state.user = null;
    const { result } = renderHook(() => usePendingTasks(), { wrapper });
    expect(result.current.fetchStatus).toBe('idle');
    expect(state.rpc).not.toHaveBeenCalled();
  });
});

describe('mutacoes de tarefas', () => {
  it('cria a tarefa pela RPC e avisa o usuario', async () => {
    state.rpc.mockResolvedValue({ data: { id: 't1' }, error: null });
    const { result } = renderHook(useCreateTask, { wrapper });
    await act(async () => { await result.current.mutateAsync({ title: 'Nova' }); });
    expect(state.rpc).toHaveBeenCalledWith('create_task', expect.objectContaining({ p_title: 'Nova' }));
    expect(state.success).toHaveBeenCalled();
  });

  it('mostra erro quando a criacao falha no banco', async () => {
    state.rpc.mockResolvedValue({ data: null, error: new Error('recusada') });
    const { result } = renderHook(useCreateTask, { wrapper });
    await act(async () => { await expect(result.current.mutateAsync({ title: 'Nova' })).rejects.toThrow('recusada'); });
    expect(state.error).toHaveBeenCalled();
    expect(state.logError).toHaveBeenCalled();
  });

  it('atualiza e exclui tarefa com sucesso', async () => {
    state.update.mockResolvedValue({ data: { id: 't1', title: 'Editada' }, error: null });
    state.remove.mockResolvedValue({ success: true, error: null });
    const atualizar = renderHook(useUpdateTask, { wrapper });
    await act(async () => { await atualizar.result.current.mutateAsync({ taskId: 't1', updates: { title: 'Editada' } }); });
    expect(state.update).toHaveBeenCalledWith('tasks', 't1', { title: 'Editada' });

    const excluir = renderHook(useDeleteTask, { wrapper });
    await act(async () => { await excluir.result.current.mutateAsync('t1'); });
    expect(state.remove).toHaveBeenCalledWith('tasks', 't1');
    expect(state.success).toHaveBeenCalledTimes(2);
  });

  it('propaga falha de atualizacao e de exclusao', async () => {
    state.update.mockResolvedValue({ data: null, error: new Error('update ruim') });
    state.remove.mockResolvedValue({ success: false, error: new Error('delete ruim') });
    const atualizar = renderHook(useUpdateTask, { wrapper });
    await act(async () => { await expect(atualizar.result.current.mutateAsync({ taskId: 't1', updates: {} })).rejects.toThrow('update ruim'); });
    const excluir = renderHook(useDeleteTask, { wrapper });
    await act(async () => { await expect(excluir.result.current.mutateAsync('t1')).rejects.toThrow('delete ruim'); });
    expect(state.error).toHaveBeenCalledTimes(2);
  });
});
