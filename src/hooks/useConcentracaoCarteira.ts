import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

const clienteTopSchema = z.object({
  nome_crm: z.string().nullable(),
  valor_total_compras: z.coerce.number().nullable(),
  percentual: z.coerce.number().nullable(),
});

const concentracaoSchema = z.object({
  timestamp: z.string(),
  valor_total: z.coerce.number(),
  top_10_percentual: z.coerce.number().nullable(),
  top_20_percentual: z.coerce.number().nullable(),
  risco_concentracao: z.enum(['alto', 'medio', 'baixo']),
  top_5_clientes: z.array(clienteTopSchema).nullable(),
});

export type ConcentracaoCarteira = z.infer<typeof concentracaoSchema>;

const paretoSchema = z.array(
  z.object({
    company_id: z.string(),
    name: z.string().nullable(),
    revenue: z.coerce.number(),
    cumulative_pct: z.coerce.number(),
    pareto_group: z.string(),
  }),
);

export type ClientePareto = z.infer<typeof paretoSchema>[number];

/**
 * Concentracao de receita da carteira: base customers.valor_total_compras.
 * O RPC nao e SECURITY DEFINER, logo a RLS limita o resultado ao que o usuario ve.
 */
export function useConcentracaoCarteira() {
  return useQuery({
    queryKey: ['concentracao-carteira'],
    queryFn: async (): Promise<ConcentracaoCarteira> => {
      const { data, error } = await supabase.rpc('get_customer_concentration');
      if (error) throw error;
      return concentracaoSchema.parse(data);
    },
    staleTime: 5 * 60_000,
  });
}

/** Curva ABC (Pareto) por negocios ganhos das empresas marcadas como cliente. */
export function useClientesPareto() {
  return useQuery({
    queryKey: ['clientes-pareto'],
    queryFn: async (): Promise<ClientePareto[]> => {
      const { data, error } = await supabase.rpc('get_pareto_customers');
      if (error) throw error;
      return paretoSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}
