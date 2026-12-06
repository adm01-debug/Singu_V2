import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

const clienteRiscoSchema = z.object({
  company_id: z.string(),
  nome_crm: z.string().nullable(),
  ultima_interacao: z.string().nullable(),
  valor_total_compras: z.coerce.number().nullable(),
});

const riscoChurnSchema = z.object({
  data_corte: z.string(),
  dias_inatividade: z.coerce.number(),
  total_clientes_ativos: z.coerce.number(),
  clientes_inativos: z.coerce.number(),
  taxa_churn_potencial: z.coerce.number(),
  top_10_risco: z.array(clienteRiscoSchema).nullable(),
});

export type RiscoChurn = z.infer<typeof riscoChurnSchema>;
export type ClienteEmRisco = z.infer<typeof clienteRiscoSchema>;

/**
 * Clientes sem interacao no periodo: base customers + interactions.
 * O RPC nao e SECURITY DEFINER, logo a RLS limita o resultado ao que o usuario ve.
 */
export function useRiscoChurn(diasInatividade = 90) {
  return useQuery({
    queryKey: ['risco-churn', diasInatividade],
    queryFn: async (): Promise<RiscoChurn> => {
      const { data, error } = await supabase.rpc('get_churn_analysis', {
        p_days_inactive: diasInatividade,
      });
      if (error) throw error;
      return riscoChurnSchema.parse(data);
    },
    staleTime: 5 * 60_000,
  });
}
