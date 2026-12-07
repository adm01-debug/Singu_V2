import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';
import type { Tables } from '@/integrations/supabase/types';

export type CompanyRegimeTributario = Tables<'company_regime_tributario'>;

export const REGIME_TRIBUTARIO_LABELS: Record<string, string> = {
  mei: 'MEI',
  simples_nacional: 'Simples Nacional',
  lucro_presumido: 'Lucro Presumido',
  lucro_real: 'Lucro Real',
  lucro_arbitrado: 'Lucro Arbitrado',
  imune_isenta: 'Imune/Isenta',
};

export const REGIME_FONTE_LABELS: Record<string, string> = {
  receita_simples: 'Receita Federal - Simples/MEI',
  receita_regime: 'Receita Federal - Regime tributario',
  cnpja: 'CNPJa',
  bigquery: 'BigQuery (dados abertos)',
  manual: 'Informado pelo vendedor',
  outro: 'Outro',
};

/** Regime tributario da empresa por ano-base, exercicio mais recente primeiro. */
export function useCompanyRegimeTributario(companyId: string | undefined) {
  const query = useQuery({
    queryKey: ['company-regime-tributario', companyId],
    enabled: !!companyId,
    retry: false,
    queryFn: async () => {
      if (!companyId) return [];
      const { data, error } = await supabase
        .from('company_regime_tributario')
        .select('*')
        .eq('company_id', companyId)
        .order('ano_base', { ascending: false });
      if (error) throw error;
      return (data ?? []) as CompanyRegimeTributario[];
    },
  });

  const historico = query.data ?? [];

  return {
    historico,
    atual: historico[0] ?? null,
    isLoading: query.isLoading,
  };
}

export function useCompanyRegimeTributarioMutations(companyId: string | undefined) {
  const { user } = useAuth();
  const queryClient = useQueryClient();

  const invalidate = () => {
    queryClient.invalidateQueries({ queryKey: ['company-regime-tributario', companyId] });
    queryClient.invalidateQueries({ queryKey: ['company', companyId] });
    queryClient.invalidateQueries({ queryKey: ['companies'] });
  };

  const salvarRegime = useMutation({
    mutationFn: async (
      data: Pick<CompanyRegimeTributario, 'ano_base' | 'regime'> &
        Partial<Pick<CompanyRegimeTributario, 'opcao_simples' | 'opcao_mei' | 'fonte' | 'fonte_url' | 'observacoes'>>,
    ) => {
      if (!user || !companyId) throw new Error('Empresa invalida');
      const { error } = await supabase.from('company_regime_tributario').upsert(
        {
          ...data,
          fonte: data.fonte ?? 'manual',
          company_id: companyId,
        },
        { onConflict: 'company_id,ano_base' },
      );
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Regime tributario registrado');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao registrar regime: ${parseApiError(e)}`),
  });

  const removerAno = useMutation({
    mutationFn: async (anoBase: number) => {
      if (!companyId) throw new Error('Empresa invalida');
      const { error } = await supabase
        .from('company_regime_tributario')
        .delete()
        .eq('company_id', companyId)
        .eq('ano_base', anoBase);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Ano-base removido');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao remover ano-base: ${parseApiError(e)}`),
  });

  return { salvarRegime, removerAno };
}