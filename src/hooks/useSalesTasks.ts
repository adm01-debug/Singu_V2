import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import { ErroDeRegra, exigirAlteracao } from '@/lib/erroDeRegra';
import type { Tables, TablesInsert } from '@/integrations/supabase/types';

export type SalesTask = Tables<'sales_tasks'>;
export type TaskStatus = SalesTask['status'];
export type TaskType = SalesTask['type'];
export type TaskPriority = SalesTask['priority'];

export const TASK_TYPES: ReadonlyArray<{ value: TaskType; label: string }> = [
  { value: 'call', label: 'Ligação' }, { value: 'meeting', label: 'Reunião' },
  { value: 'follow_up', label: 'Follow-up' }, { value: 'email', label: 'E-mail' },
  { value: 'proposal', label: 'Proposta' }, { value: 'other', label: 'Outra' },
];
export const TASK_PRIORITIES: ReadonlyArray<{ value: TaskPriority; label: string }> = [
  { value: 'high', label: 'Alta' }, { value: 'medium', label: 'Média' }, { value: 'low', label: 'Baixa' },
];
export const TASK_STATUS_LABEL: Record<TaskStatus, string> = {
  pending: 'Pendente', in_progress: 'Em andamento', completed: 'Concluída', cancelled: 'Cancelada',
};

const TRANSICOES: Record<TaskStatus, TaskStatus[]> = {
  pending: ['in_progress', 'completed', 'cancelled'],
  in_progress: ['pending', 'completed', 'cancelled'],
  completed: ['pending'],
  cancelled: ['pending'],
};

/** Regra de negócio: tarefa concluída/cancelada só pode ser reaberta (volta a pendente). */
export function transicoesPermitidas(atual: TaskStatus): TaskStatus[] {
  return TRANSICOES[atual];
}

export interface TarefaInput {
  title: string;
  description: string;
  type: TaskType;
  priority: TaskPriority;
  /** yyyy-MM-dd */
  due: string;
  clientId: string;
  salespersonId: string;
}

/** Título 3–200; descrição até 2000; prazo não pode estar no passado ao criar. */
export function validarTarefa(t: TarefaInput, hoje: string): string | null {
  const titulo = t.title.trim();
  if (titulo.length < 3) return 'Informe o título (ao menos 3 caracteres).';
  if (titulo.length > 200) return 'O título pode ter no máximo 200 caracteres.';
  if (t.description.length > 2000) return 'A descrição pode ter no máximo 2000 caracteres.';
  if (t.due && t.due < hoje) return 'O prazo precisa ser hoje ou depois.';
  return null;
}

export function estaAtrasada(t: Pick<SalesTask, 'due_date' | 'status'>, agora: Date): boolean {
  if (!t.due_date || t.status === 'completed' || t.status === 'cancelled') return false;
  const prazo = new Date(t.due_date);
  if (Number.isNaN(prazo.getTime())) return false;
  // O dia do prazo inteiro é válido: só atrasa a partir da meia-noite seguinte (fuso local).
  const inicioDoDiaSeguinte = new Date(prazo.getFullYear(), prazo.getMonth(), prazo.getDate() + 1);
  return agora.getTime() >= inicioDoDiaSeguinte.getTime();
}

const PESO: Record<TaskPriority, number> = { high: 0, medium: 1, low: 2 };

/** Abertas antes das encerradas; depois prioridade; depois prazo mais próximo (sem prazo por último). */
export function ordenarTarefas(lista: SalesTask[]): SalesTask[] {
  const aberta = (t: SalesTask) => (t.status === 'completed' || t.status === 'cancelled' ? 1 : 0);
  return [...lista].sort((a, b) => {
    if (aberta(a) !== aberta(b)) return aberta(a) - aberta(b);
    if (PESO[a.priority] !== PESO[b.priority]) return PESO[a.priority] - PESO[b.priority];
    const da = a.due_date ? new Date(a.due_date).getTime() : Infinity;
    const db = b.due_date ? new Date(b.due_date).getTime() : Infinity;
    return da - db;
  });
}

export function useSalesTasks() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['sales-tasks', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('sales_tasks').select('*').is('deleted_at', null).limit(500);
      if (error) throw error;
      return ordenarTarefas(data ?? []);
    },
  });
}

export function useSalespeople() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['salespeople-ativos', user?.id],
    enabled: !!user,
    staleTime: 10 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('salespeople').select('id, name').eq('is_active', true).order('name');
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useSalesTaskActions() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const refresh = () => { void qc.invalidateQueries({ queryKey: ['sales-tasks'] }); };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[sales_tasks] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : `Não foi possível ${acao}.`);
  };

  const criar = useMutation({
    mutationFn: async (t: TarefaInput) => {
      const row: TablesInsert<'sales_tasks'> = {
        title: t.title.trim(),
        description: t.description.trim() || null,
        type: t.type,
        priority: t.priority,
        due_date: t.due ? new Date(`${t.due}T12:00:00`).toISOString() : null,
        client_id: t.clientId || null,
        salesperson_id: t.salespersonId || null,
      };
      const { error } = await supabase.from('sales_tasks').insert(row);
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Tarefa criada.'); refresh(); },
    onError: falha('criar a tarefa'),
  });

  const mudarStatus = useMutation({
    mutationFn: async ({ task, status }: { task: SalesTask; status: TaskStatus }) => {
      if (!transicoesPermitidas(task.status).includes(status)) throw new ErroDeRegra('Transição de status não permitida.');
      const { data, error } = await supabase.from('sales_tasks')
        .update({ status, completed_at: status === 'completed' ? new Date().toISOString() : null }).eq('id', task.id).select('id');
      if (error) throw error;
      exigirAlteracao(data);
    },
    onSuccess: () => { refresh(); },
    onError: falha('atualizar a tarefa'),
  });

  const excluir = useMutation({
    mutationFn: async ({ id, motivo }: { id: string; motivo: string }) => {
      if (motivo.trim().length < 3) throw new ErroDeRegra('Informe o motivo da exclusão.');
      if (!user) throw new Error('Faça login.');
      const { data, error } = await supabase.from('sales_tasks')
        .update({ deleted_at: new Date().toISOString(), deleted_by: user.id, delete_reason: motivo.trim() }).eq('id', id).select('id');
      if (error) throw error;
      exigirAlteracao(data);
    },
    onSuccess: () => { toast.success('Tarefa excluída.'); refresh(); },
    onError: falha('excluir a tarefa'),
  });

  return { criar, mudarStatus, excluir };
}
