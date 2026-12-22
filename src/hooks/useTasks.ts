import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { callExternalRpc, queryExternalData } from '@/lib/externalData';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';

type TaskListSnapshot = { queryKey: readonly unknown[]; data: Task[] | undefined }[];

export interface Task {
  id: string;
  contact_id?: string;
  contact_name?: string;
  company_id?: string;
  company_name?: string;
  title: string;
  description?: string;
  status?: string;
  priority?: string;
  due_date?: string;
  completed_at?: string;
  assigned_to?: string;
  task_type?: string;
  notes?: string;
  created_at: string;
  updated_at?: string;
  [key: string]: unknown;
}

export function usePendingTasks() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['tasks', 'pending', user?.id],
    enabled: !!user,
    queryFn: async () => {
      try {
        const { data, error } = await callExternalRpc<Task[]>('get_pending_tasks', { p_user_id: user?.id ?? '' });
        if (error) {
          logger.warn('[Tasks] get_pending_tasks RPC failed, falling back to table query:', error);
          // Fallback: query tasks table directly
          const result = await queryExternalData<Task>({
            table: 'tasks',
            filters: [
              { type: 'neq', column: 'status', value: 'completed' },
              { type: 'neq', column: 'status', value: 'done' },
            ],
            order: { column: 'due_date', ascending: true },
            range: { from: 0, to: 99 },
          });
          if (result.error) throw result.error;
          return result.data || [];
        }
        return (Array.isArray(data) ? data : []).map((t) => ({
          ...t,
          id: (t.id ?? t.task_id) as string,
        })) as Task[];
      } catch (e) {
        logger.warn('[Tasks] Fetch pending failed:', e);
        return [] as Task[];
      }
    },
    staleTime: 5 * 60 * 1000,
  });
}

export function useOverdueTasks() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['tasks', 'overdue', user?.id],
    enabled: !!user,
    queryFn: async () => {
      try {
        const { data, error } = await callExternalRpc<Task[]>('get_overdue_tasks', {});
        if (error) {
          logger.warn('[Tasks] get_overdue_tasks RPC failed:', error);
          return [] as Task[];
        }
        return (Array.isArray(data) ? data : []).map((t) => {
          const kind = t.task_type === 'reminder' ? 'Lembrete' : 'Follow-up';
          const company = t.company_name ? `: ${t.company_name}` : '';
          return {
            ...t,
            id: (t.id ?? t.task_id) as string,
            title: (t.title as string | undefined) ?? `${kind}${company}`,
            created_at: (t.created_at ?? t.due_date) as string,
          };
        }) as Task[];
      } catch (e) {
        logger.warn('[Tasks] Fetch overdue failed:', e);
        return [] as Task[];
      }
    },
    staleTime: 5 * 60 * 1000,
  });
}

export function useAllTasks(statusFilter?: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['tasks', 'all', statusFilter, user?.id],
    enabled: !!user,
    queryFn: async () => {
      try {
        const { data, error } = await callExternalRpc<Task[]>('get_all_tasks', {});
        if (error) {
          logger.warn('[Tasks] get_all_tasks RPC failed, falling back:', error);
          const filters: Array<{ type: 'eq' | 'neq'; column: string; value: unknown }> = [];
          if (statusFilter && statusFilter !== 'all') {
            filters.push({ type: 'eq', column: 'status', value: statusFilter });
          }
          const result = await queryExternalData<Task>({
            table: 'tasks',
            filters,
            order: { column: 'due_date', ascending: true },
            range: { from: 0, to: 199 },
          });
          if (result.error) throw result.error;
          return result.data || [];
        }
        const tasks = (Array.isArray(data) ? data : []) as Task[];
        if (statusFilter && statusFilter !== 'all') {
          return tasks.filter(t => t.status === statusFilter);
        }
        return tasks;
      } catch (e) {
        logger.warn('[Tasks] Fetch all failed:', e);
        return [] as Task[];
      }
    },
    staleTime: 5 * 60 * 1000,
  });
}

/**
 * Monta os argumentos de `create_task` a partir de um Task parcial.
 *
 * A RPC em producao e
 * `create_task(p_title text, p_due_date date, p_company_id uuid,
 *              p_task_type text, p_priority text, p_description text,
 *              p_contact_id uuid, p_deal_id uuid, p_user_id uuid)`
 * — argumentos com prefixo `p_`, dos quais so os dois primeiros nao tem
 * valor padrao. O objeto Task usa nomes sem prefixo (`title`, `due_date`) e
 * `callExternalRpc` repassa as chaves como estao, entao o PostgREST procurava
 * uma funcao `create_task(title => ...)` que nao existe e toda criacao de
 * tarefa falhava. Chaves que a RPC nao recebe (`status`, `nba_id`,
 * `script_context`) tambem derrubavam a chamada e por isso ficam de fora.
 *
 * `p_deal_id` e `p_user_id` ficam com o padrao da propria RPC
 * (`NULL` e `auth.uid()`).
 */
export function montarArgsCriarTarefa(task: Partial<Task>): Record<string, unknown> {
  if (!task.title?.trim()) throw new Error('Título da tarefa é obrigatório');
  const vencimento = task.due_date ? new Date(task.due_date) : new Date();
  if (Number.isNaN(vencimento.getTime())) throw new Error('Data de vencimento inválida');
  return {
    p_title: task.title,
    // p_due_date e `date`: enviar só a parte do dia evita conversão de fuso.
    p_due_date: vencimento.toISOString().slice(0, 10),
    p_company_id: task.company_id ?? null,
    p_task_type: task.task_type ?? 'todo',
    p_priority: task.priority ?? 'medium',
    p_description: task.description ?? null,
    p_contact_id: task.contact_id ?? null,
  };
}

/**
 * Tarefas de um contato.
 *
 * `get_tasks_by_contact(p_contact_id uuid)` já existe, checa acesso ao contato
 * (`assert_contact_access`) e devolve `SETOF tasks` ordenado por vencimento.
 * Antes não havia nenhum chamador no front, e a ficha do contato não mostrava
 * as tarefas daquele contato.
 */
export function useContactTasks(contactId?: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['tasks', 'contact', contactId, user?.id],
    enabled: !!user && !!contactId,
    queryFn: async (): Promise<Task[]> => {
      try {
        const { data, error } = await callExternalRpc<Task[]>('get_tasks_by_contact', {
          p_contact_id: contactId,
        });
        if (error) {
          logger.warn('[Tasks] get_tasks_by_contact RPC failed, falling back:', error);
          const result = await queryExternalData<Task>({
            table: 'tasks',
            filters: [{ type: 'eq', column: 'contact_id', value: contactId }],
            order: { column: 'due_date', ascending: true },
            range: { from: 0, to: 199 },
          });
          if (result.error) throw result.error;
          return result.data || [];
        }
        return (Array.isArray(data) ? data : []) as Task[];
      } catch (e) {
        logger.warn('[Tasks] Fetch by contact failed:', e);
        return [] as Task[];
      }
    },
    staleTime: 60 * 1000,
    retry: false,
  });
}

export function useCreateTask() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (task: Partial<Task>) => {
      const { data, error } = await callExternalRpc<Task>('create_task', montarArgsCriarTarefa(task));
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['tasks'] });
      toast.success('✅ Tarefa criada com sucesso');
    },
    onError: (err) => {
      logger.error('[Tasks] Create failed:', err);
      toast.error('Erro ao criar tarefa');
    },
  });
}

export function useUpdateTask() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ taskId, updates }: { taskId: string; updates: Partial<Task> }) => {
      const { updateExternalData } = await import('@/lib/externalData');
      const { data, error } = await updateExternalData<Task>('tasks', taskId, updates);
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['tasks'] });
      toast.success('✅ Tarefa atualizada');
    },
    onError: (err) => {
      logger.error('[Tasks] Update failed:', err);
      toast.error('Erro ao atualizar tarefa');
    },
  });
}

export function useDeleteTask() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (taskId: string) => {
      const { deleteExternalData } = await import('@/lib/externalData');
      const { success, error } = await deleteExternalData('tasks', taskId);
      if (error) throw error;
      return success;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['tasks'] });
      toast.success('✅ Tarefa excluída');
    },
    onError: (err) => {
      logger.error('[Tasks] Delete failed:', err);
      toast.error('Erro ao excluir tarefa');
    },
  });
}

export function useCompleteTask() {
  const qc = useQueryClient();
  return useMutation<unknown, Error, string, { snapshot: TaskListSnapshot }>({
    mutationFn: async (taskId: string) => {
      const { data, error } = await callExternalRpc('complete_task', { p_task_id: taskId });
      if (error) throw error;
      return data;
    },
    // Optimistic update: marca como concluída em todas as queries de tasks instantaneamente
    onMutate: async (taskId) => {
      await qc.cancelQueries({ queryKey: ['tasks'] });
      const queries = qc.getQueriesData<Task[]>({ queryKey: ['tasks'] });
      const snapshot: TaskListSnapshot = queries.map(([key, data]) => ({ queryKey: key, data }));
      const nowIso = new Date().toISOString();
      for (const [key, data] of queries) {
        if (!Array.isArray(data)) continue;
        qc.setQueryData<Task[]>(
          key,
          data.map((t) => (t.id === taskId ? { ...t, status: 'completed', completed_at: nowIso } : t)),
        );
      }
      return { snapshot };
    },
    onError: (err, _taskId, context) => {
      logger.error('[Tasks] Complete failed:', err);
      // Rollback
      if (context?.snapshot) {
        for (const { queryKey, data } of context.snapshot) qc.setQueryData(queryKey, data);
      }
      toast.error('Erro ao concluir tarefa');
    },
    // sucesso silencioso — caller decide o feedback (ver useActionToast.destructive em Tarefas/Inbox)

    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['tasks'] });
    },
  });
}

/**
 * Reabre uma tarefa concluída (usado pelo Undo do toast destrutivo).
 */
export function useReopenTask() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (taskId: string) => {
      const { data, error } = await callExternalRpc('reopen_task', { p_task_id: taskId });
      if (error) {
        // Fallback: update direto na tabela
        const { updateExternalData } = await import('@/lib/externalData');
        const res = await updateExternalData('tasks', taskId, { status: 'pending', completed_at: null });
        if (res.error) throw res.error;
        return res.data;
      }
      return data;
    },
    onSuccess: () => toast.success('Tarefa reaberta'),
    onError: () => toast.error('Erro ao reabrir tarefa'),
    onSettled: () => {
      qc.invalidateQueries({ queryKey: ['tasks'] });
    },
  });
}

/** Data no fuso local (toISOString usaria UTC e adiantaria o dia a noite). */
function dataLocal(d: Date): string {
  const mes = String(d.getMonth() + 1).padStart(2, '0');
  const dia = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${mes}-${dia}`;
}

/**
 * Adia a data de vencimento de uma tarefa. A RPC do banco `snooze_task` espera o
 * id da linha em `tasks` (`p_task_type` e legado e so trata follow_up/reminder —
 * ver o corpo em producao), por isso aqui so somamos os dias em `due_date`.
 */
export function useAdiarTarefa() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ taskId, dias }: { taskId: string; dias: number }) => {
      const { data: atual, error: erroLeitura } = await supabase
        .from('tasks')
        .select('id, due_date')
        .eq('id', taskId)
        .maybeSingle();
      if (erroLeitura) throw erroLeitura;
      if (!atual) throw new Error('Tarefa não encontrada.');

      const [ano, mes, dia] = atual.due_date ? atual.due_date.split('-').map(Number) : [];
      const base = ano ? new Date(ano, mes - 1, dia) : new Date();
      const hoje = new Date();
      hoje.setHours(0, 0, 0, 0);
      const partida = base.getTime() < hoje.getTime() ? hoje : base;
      partida.setDate(partida.getDate() + dias);
      const novaData = dataLocal(partida);

      const { error } = await supabase.from('tasks').update({ due_date: novaData } as never).eq('id', taskId);
      if (error) throw error;
      return novaData;
    },
    onSuccess: (novaData) => {
      void qc.invalidateQueries({ queryKey: ['tasks'] });
      const dia = format(new Date(`${novaData}T12:00:00`), 'dd/MM', { locale: ptBR });
      toast.success(`Tarefa adiada para ${dia}`);
    },
    onError: (e: unknown) => {
      logger.error('[tarefas] falha ao adiar', e);
      toast.error('Não foi possível adiar a tarefa.');
    },
  });
}

export function useSnoozeReminder() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ reminderId, hours }: { reminderId: string; hours: number }) => {
      // `reminders` (a lista do Meu Dia) vive no banco do app, e a RPC
      // snooze_reminder(p_reminder_id uuid, p_hours integer) também: pelo proxy externo
      // a chamada iria para outro banco, onde esse lembrete não existe.
      const { data, error } = await supabase.rpc('snooze_reminder', {
        p_reminder_id: reminderId,
        p_hours: hours,
      });
      if (error) throw error;
      if (!data) throw new Error('Lembrete não encontrado.');
      return data;
    },
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['meu-dia-lembretes'] });
      toast.success('Lembrete adiado');
    },
    onError: (e: unknown) => {
      logger.error('[lembretes] falha ao adiar', e);
      toast.error('Não foi possível adiar o lembrete.');
    },
  });
}
