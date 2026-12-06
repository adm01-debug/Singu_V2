import { useMutation, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';

/**
 * Recalculos em lote que existiam no banco sem nenhuma entrada na UI: o health score
 * dos clientes (customer_health_scores, lido pelo mapa de empresas) e o RFM por empresa
 * (company_rfm_scores, lido na ficha da empresa). Sao mutacoes pesadas, por isso rodam
 * apenas por acao explicita do usuario — nunca no render.
 */

const retornoHealth = z.object({
  success: z.boolean(),
  customers_processed: z.number().int().nonnegative(),
});

/** batch_calculate_customer_health(p_limit): recalcula o health score dos clientes ativos. */
export function useRecalcularHealthScores(limite = 500) {
  const qc = useQueryClient();

  return useMutation({
    mutationFn: async () => {
      const { data, error } = await supabase.rpc('batch_calculate_customer_health', { p_limit: limite });
      if (error) throw error;
      return retornoHealth.parse(data);
    },
    onSuccess: (resultado) => {
      qc.invalidateQueries({ queryKey: ['cs-accounts'] });
      qc.invalidateQueries({ queryKey: ['cs-account'] });
      qc.invalidateQueries({ queryKey: ['companies-map-data'] });
      if (resultado.customers_processed === 0) {
        toast.info('Nenhum cliente ativo elegível para recálculo de health score');
        return;
      }
      toast.success(`Health score recalculado para ${resultado.customers_processed} cliente(s)`);
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });
}

/**
 * calculate_all_rfm(): recalcula o RFM das empresas cujo score tem mais de 7 dias,
 * ate 1000 por chamada. Retorna quantas empresas foram processadas.
 */
export function useRecalcularRfmEmpresas() {
  const qc = useQueryClient();

  return useMutation({
    mutationFn: async () => {
      const { data, error } = await supabase.rpc('calculate_all_rfm');
      if (error) throw error;
      return z.number().int().nonnegative().parse(data);
    },
    onSuccess: (processadas) => {
      qc.invalidateQueries({ queryKey: ['company_rfm_scores'] });
      if (processadas === 0) {
        toast.info('Nenhuma empresa pendente: todas foram recalculadas nos últimos 7 dias');
        return;
      }
      toast.success(`RFM recalculado para ${processadas} empresa(s)`);
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });
}
