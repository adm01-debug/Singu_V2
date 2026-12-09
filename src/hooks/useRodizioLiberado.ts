import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import { interpretarRespostaLiberado, lerLiberado } from '@/hooks/rodizioLiberado.regras';

const CHAVE = ['rodizio-liberado'];

/** Estado atual da chave geral RODIZIO_LIBERADO em config_regras_negocio. */
export function useRodizioLiberado() {
  return useQuery({
    queryKey: CHAVE,
    queryFn: async (): Promise<boolean> => {
      const { data, error } = await supabase.from('config_regras_negocio').select('valor').eq('chave', 'RODIZIO_LIBERADO').maybeSingle();
      if (error) throw error;
      return lerLiberado(data?.valor);
    },
    staleTime: 30_000,
  });
}

/** Liga ou desliga o rodízio automático (RPC rodizio_definir_liberado; só admin ou gestor). */
export function useDefinirRodizioLiberado() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (liberado: boolean) => {
      const { data, error } = await supabase.rpc('rodizio_definir_liberado', { p_liberado: liberado });
      if (error) throw error;
      return interpretarRespostaLiberado(data);
    },
    onSuccess: (r) => {
      qc.setQueryData(CHAVE, r.liberado);
      void qc.invalidateQueries({ queryKey: ['rodizio-config-flags'] });
      toast.success(r.liberado ? 'Rodízio automático ligado.' : 'Rodízio automático desligado.');
      if (r.liberado && r.trava) toast.warning(`Mesmo ligado, há trava ativa: ${r.trava}`);
    },
    onError: (e) => {
      logger.error('[rodizio] falha ao definir RODIZIO_LIBERADO', e);
      toast.error(e instanceof Error ? e.message : 'Não foi possível alterar o rodízio.');
    },
  });
}
