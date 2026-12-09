import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { avisarErro } from './relatoriosAgendadosErro';
import {
  validarRelatorioAgendado,
  validarRelatorioSalvo,
  type EntradaRelatorioAgendado,
  type EntradaRelatorioSalvo,
} from './relatoriosAgendadosRegras';

export interface RelatorioAgendado {
  id: string;
  name: string;
  report_type: string;
  schedule_cron: string;
  recipients: string[];
  format: string | null;
  is_active: boolean | null;
  last_run_at: string | null;
  next_run_at: string | null;
  created_at: string | null;
}

export const CHAVE_RELATORIOS_AGENDADOS = 'relatorios-agendados';

/** Lista os relatórios recorrentes do usuário (tabela scheduled_reports, RLS por created_by). */
export function useRelatoriosAgendadosLista() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_RELATORIOS_AGENDADOS, user?.id],
    enabled: !!user?.id,
    queryFn: async (): Promise<RelatorioAgendado[]> => {
      const { data, error } = await supabase
        .from('scheduled_reports')
        .select('id, name, report_type, schedule_cron, recipients, format, is_active, last_run_at, next_run_at, created_at')
        .eq('created_by', user!.id)
        .order('created_at', { ascending: false })
        .limit(100);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** RPC schedule_recurring_report: grava o agendamento (o banco fixa a 1ª execução em agora + 1 dia). */
export function useAgendarRelatorioRecorrente() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaRelatorioAgendado): Promise<string> => {
      if (!user?.id) throw new Error('Usuário não autenticado');
      const v = validarRelatorioAgendado(entrada);
      const { data, error } = await supabase.rpc('schedule_recurring_report', {
        p_name: v.nome,
        p_report_type: v.tipo,
        p_schedule_cron: v.cron,
        p_recipients: v.destinatarios,
        p_parameters: {},
        p_format: v.formato,
        p_user_id: user.id,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Relatório agendado.');
      void qc.invalidateQueries({ queryKey: [CHAVE_RELATORIOS_AGENDADOS] });
    },
    onError: (e) => avisarErro('Falha ao agendar relatório recorrente', e, 'Não foi possível agendar o relatório.'),
  });
}

/** Pausa/reativa um agendamento existente. */
export function useAlternarRelatorioAgendado() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ id, ativo }: { id: string; ativo: boolean }): Promise<void> => {
      const { error } = await supabase.from('scheduled_reports').update({ is_active: ativo }).eq('id', id);
      if (error) throw error;
    },
    onSuccess: (_d, v) => {
      toast.success(v.ativo ? 'Agendamento reativado.' : 'Agendamento pausado.');
      void qc.invalidateQueries({ queryKey: [CHAVE_RELATORIOS_AGENDADOS] });
    },
    onError: (e) => avisarErro('Falha ao alterar agendamento', e, 'Não foi possível alterar o agendamento.'),
  });
}

export interface EntradaSalvarRelatorio extends EntradaRelatorioSalvo {
  entidade: string;
  publico: boolean;
  rotulosColunas: Record<string, string>;
}

/** RPC save_custom_report: grava a definição (entidade + colunas) em custom_reports. */
export function useSalvarRelatorioPersonalizado() {
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (entrada: EntradaSalvarRelatorio): Promise<string> => {
      if (!user?.id) throw new Error('Usuário não autenticado');
      const v = validarRelatorioSalvo(entrada);
      const { data, error } = await supabase.rpc('save_custom_report', {
        p_name: v.nome,
        p_description: v.descricao,
        p_report_type: v.tipo,
        p_query_config: { entity: entrada.entidade, filters: [] },
        p_columns: v.colunas.map((key) => ({ key, label: entrada.rotulosColunas[key] ?? key })),
        p_is_public: entrada.publico,
        p_user_id: user.id,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => toast.success('Relatório salvo.'),
    onError: (e) => avisarErro('Falha ao salvar relatório personalizado', e, 'Não foi possível salvar o relatório.'),
  });
}
