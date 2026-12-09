import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

/** Regra de negócio: empresa excluída fica recuperável por 90 dias; depois disso o aviso muda de tom. */
export const PRAZO_RECUPERACAO_DIAS = 90;

export function diasRestantes(diasExcluida: number): number {
  return Math.max(PRAZO_RECUPERACAO_DIAS - Math.max(diasExcluida, 0), 0);
}

export function rotuloPrazo(diasExcluida: number): string {
  const d = diasRestantes(diasExcluida);
  if (d === 0) return 'Prazo de recuperação encerrado';
  return d === 1 ? '1 dia restante' : `${d} dias restantes`;
}

export function useEmpresasExcluidas(limite = 100) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresas-excluidas', user?.id, limite],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('list_deleted_companies', { p_limit: limite });
      if (error) throw new Error(error.message);
      return data ?? [];
    },
  });
}

export function useRestaurarEmpresa() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (companyId: string) => {
      const { data, error } = await supabase.rpc('restore_company', { p_company_id: companyId });
      if (error) throw new Error(error.message);
      const r = (data ?? {}) as { success?: boolean; message?: string };
      if (r.success === false) throw new Error(r.message ?? 'Não foi possível restaurar a empresa.');
    },
    onSuccess: () => {
      toast.success('Empresa restaurada com contatos e clientes.');
      void qc.invalidateQueries({ queryKey: ['empresas-excluidas'] });
      void qc.invalidateQueries({ queryKey: ['companies'] });
    },
    onError: (e) => {
      logger.error('[restore_company] falha', e);
      toast.error(e instanceof Error ? e.message : 'Não foi possível restaurar a empresa.');
    },
  });
}
