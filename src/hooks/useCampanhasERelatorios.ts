import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { avisarErro } from './relatoriosAgendadosErro';
import {
  validarEmailEmMassa,
  validarImportacao,
  validarReativacao,
  type EntradaEmailMassa,
  type EntradaImportacao,
  type EntradaReativacao,
} from './relatoriosAgendadosRegras';

/* ---------- Modelos de e-mail e empresas (seleção) ---------- */

export interface ModeloEmail {
  id: string;
  name: string;
  subject: string | null;
}

export function useModelosEmail() {
  return useQuery({
    queryKey: ['relatorios-agendados', 'modelos-email'],
    queryFn: async (): Promise<ModeloEmail[]> => {
      const { data, error } = await supabase
        .from('interaction_templates')
        .select('id, name, subject')
        .eq('type', 'email')
        .order('name')
        .limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export interface EmpresaOpcao {
  id: string;
  nome_crm: string;
  nome_fantasia: string | null;
}

/** Remove caracteres que têm sentido na sintaxe de filtro do PostgREST. */
export function limparBusca(termo: string): string {
  return termo.replace(/[%,()*\\]/g, ' ').replace(/\s+/g, ' ').trim();
}

export function useBuscaEmpresas(termo: string) {
  const busca = limparBusca(termo);
  return useQuery({
    queryKey: ['relatorios-agendados', 'empresas', busca],
    enabled: busca.length >= 2,
    queryFn: async (): Promise<EmpresaOpcao[]> => {
      const { data, error } = await supabase
        .from('companies')
        .select('id, nome_crm, nome_fantasia')
        .is('deleted_at', null)
        .ilike('nome_crm', `%${busca}%`)
        .order('nome_crm')
        .limit(20);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/* ---------- schedule_mass_email ---------- */

const respostaEmailMassa = z.object({
  success: z.boolean(),
  scheduled_count: z.number(),
  scheduled_for: z.string(),
});
export type ResultadoEmailMassa = z.infer<typeof respostaEmailMassa>;

/**
 * RPC schedule_mass_email: registra, na linha do tempo de cada empresa, um e-mail de saída
 * datado no futuro, copiando assunto e conteúdo do modelo. Não dispara e-mail.
 */
export function useAgendarEmailEmMassa() {
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (entrada: EntradaEmailMassa): Promise<ResultadoEmailMassa> => {
      if (!user?.id) throw new Error('Usuário não autenticado');
      const v = validarEmailEmMassa(entrada);
      const { data, error } = await supabase.rpc('schedule_mass_email', {
        p_template_id: v.templateId,
        p_company_ids: v.idsEmpresas,
        p_scheduled_for: v.quandoIso,
        p_user_id: user.id,
      });
      if (error) throw error;
      return respostaEmailMassa.parse(data);
    },
    onSuccess: (r) => toast.success(`${r.scheduled_count} e-mail(s) agendado(s).`),
    onError: (e) => avisarErro('Falha ao agendar e-mail em massa', e, 'Não foi possível agendar os e-mails.'),
  });
}

/* ---------- create_reactivation_campaign ---------- */

const respostaReativacao = z.object({
  campaign: z.string(),
  candidates: z.number(),
  value: z.number(),
});
export type ResultadoReativacao = z.infer<typeof respostaReativacao>;

/** RPC create_reactivation_campaign: só calcula candidatos (clientes sem interação) e o valor ganho; não grava nada. */
export function useSimularReativacao() {
  return useMutation({
    mutationFn: async (entrada: EntradaReativacao): Promise<ResultadoReativacao> => {
      const v = validarReativacao(entrada);
      const { data, error } = await supabase.rpc('create_reactivation_campaign', {
        p_name: v.nome,
        p_days: v.dias,
      });
      if (error) throw error;
      return respostaReativacao.parse(data);
    },
    onError: (e) => avisarErro('Falha ao simular campanha de reativação', e, 'Não foi possível simular a campanha.'),
  });
}

/* ---------- create_import_job ---------- */

export interface TrabalhoImportacao {
  id: string;
  name: string;
  entity_type: string;
  status: string | null;
  file_name: string | null;
  total_rows: number | null;
  processed_rows: number | null;
  error_rows: number | null;
  created_at: string | null;
}

const CHAVE_IMPORTACOES = ['relatorios-agendados', 'importacoes'] as const;

export function useTrabalhosImportacao() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CHAVE_IMPORTACOES, user?.id],
    enabled: !!user?.id,
    queryFn: async (): Promise<TrabalhoImportacao[]> => {
      const { data, error } = await supabase
        .from('import_jobs')
        .select('id, name, entity_type, status, file_name, total_rows, processed_rows, error_rows, created_at')
        .eq('created_by', user!.id)
        .order('created_at', { ascending: false })
        .limit(50);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** RPC create_import_job: registra o trabalho de importação (status inicial "pending"). */
export function useCriarTrabalhoImportacao() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaImportacao): Promise<string> => {
      if (!user?.id) throw new Error('Usuário não autenticado');
      const v = validarImportacao(entrada);
      const { data, error } = await supabase.rpc('create_import_job', {
        p_name: v.nome,
        p_entity_type: v.entidade,
        p_file_name: v.arquivo,
        p_total_rows: v.totalLinhas,
        p_mapping: v.mapeamento,
        p_user_id: user.id,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Importação registrada.');
      void qc.invalidateQueries({ queryKey: CHAVE_IMPORTACOES });
    },
    onError: (e) => avisarErro('Falha ao registrar importação', e, 'Não foi possível registrar a importação.'),
  });
}
