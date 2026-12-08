import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';
import type { Tables } from '@/integrations/supabase/types';

export type CooperativaIndicador = Tables<'cooperativa_indicadores_ifdata'>;

export const TIPO_COOPERATIVA_LABELS: Record<string, string> = {
  CONFEDERACAO: 'Confederacao',
  CENTRAL: 'Central',
  SINGULAR: 'Singular',
  ENTIDADE_SISTEMA: 'Entidade do sistema',
  PAC: 'PAC',
};

export const FONTE_BUREAU_LABELS: Record<string, string> = {
  bcb_ifdata: 'BCB - IF.data',
  bureau_coop: 'Painel publico do Bureau',
  bi_coop: 'BI.COOP',
  manual: 'Manual',
};

/** Ultimo dia de um trimestre (31/03, 30/06, 30/09, 31/12) a partir de uma data qualquer. */
export function fimDoTrimestre(data: Date | string): string {
  const d = typeof data === 'string' ? new Date(data) : data;
  const ano = d.getUTCFullYear();
  const mes = d.getUTCMonth(); // 0..11
  const trimestre = Math.floor(mes / 3);
  const fim = new Date(Date.UTC(ano, trimestre * 3 + 3, 0));
  return fim.toISOString().slice(0, 10);
}

/** Histórico do Bureau (BCB/IF.data) da empresa, trimestre mais recente primeiro. */
export function useCooperativaIndicadores(companyId: string | undefined) {
  const query = useQuery({
    queryKey: ['cooperativa-indicadores', companyId],
    enabled: !!companyId,
    retry: false,
    queryFn: async () => {
      if (!companyId) return [];
      const { data, error } = await supabase
        .from('cooperativa_indicadores_ifdata')
        .select('*')
        .eq('company_id', companyId)
        .order('data_base', { ascending: false })
        .order('revisao', { ascending: false });
      if (error) throw error;
      return (data ?? []) as CooperativaIndicador[];
    },
  });

  const indicadores = query.data ?? [];

  // Vigente = maior revisao de cada data-base; o primeiro item ordenado por data_base desc.
  const vigentes = Object.values(
    indicadores.reduce<Record<string, CooperativaIndicador>>((acc, item) => {
      if (!acc[item.data_base]) acc[item.data_base] = item;
      return acc;
    }, {}),
  );

  return {
    indicadores,
    vigentes,
    atual: vigentes[0] ?? null,
    isLoading: query.isLoading,
  };
}

/**
 * Registro trimestral do Bureau. A tabela e append-only: corrigir um trimestre ja publicado se faz
 * com uma nova revisao, nunca com UPDATE (o banco bloqueia UPDATE e DELETE).
 */
export function useCooperativaIndicadoresMutations(companyId: string | undefined) {
  const { user } = useAuth();
  const queryClient = useQueryClient();

  const invalidate = () => {
    queryClient.invalidateQueries({ queryKey: ['cooperativa-indicadores', companyId] });
  };

  const registrarTrimestre = useMutation({
    mutationFn: async (
      data: Omit<CooperativaIndicador, 'id' | 'company_id' | 'created_at' | 'coletado_em' | 'indicadores_extra' | 'revisao'> &
        Partial<Pick<CooperativaIndicador, 'indicadores_extra'>> & { revisao?: number },
    ) => {
      if (!user || !companyId) throw new Error('Empresa invalida');

      const { data: existentes, error: erroConsulta } = await supabase
        .from('cooperativa_indicadores_ifdata')
        .select('revisao')
        .eq('company_id', companyId)
        .eq('data_base', data.data_base);
      if (erroConsulta) throw erroConsulta;

      const proximaRevisao = (existentes ?? []).reduce((max, r) => Math.max(max, r.revisao ?? 1), 0) + 1;

      const { error } = await supabase.from('cooperativa_indicadores_ifdata').insert({
        ...data,
        revisao: data.revisao ?? proximaRevisao,
        company_id: companyId,
        indicadores_extra: data.indicadores_extra ?? {},
      });
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Trimestre do Bureau registrado');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao registrar trimestre: ${parseApiError(e)}`),
  });

  return { registrarTrimestre };
}