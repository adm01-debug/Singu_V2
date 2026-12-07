import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

const vazamentosSchema = z.object({
  periodo_dias: z.coerce.number(),
  ativados_sem_compra: z.coerce.number(),
  empresas_sem_contato: z.coerce.number(),
  contatos_sem_ativacao: z.coerce.number(),
  empresas_inativas_30d: z.coerce.number(),
});

export type VazamentosFunil = z.infer<typeof vazamentosSchema>;

const candidatosSchema = z.array(
  z.object({
    company_id: z.string(),
    name: z.string().nullable(),
    days_inactive: z.coerce.number(),
    revenue: z.coerce.number(),
  }),
);

export type CandidatoReativacao = z.infer<typeof candidatosSchema>[number];

/** Pontos de perda do funil no periodo: ativacao sem compra, base sem contato, inatividade. */
export function useVazamentosFunil(dias = 90) {
  return useQuery({
    queryKey: ['vazamentos-funil', dias],
    queryFn: async (): Promise<VazamentosFunil> => {
      const { data, error } = await supabase.rpc('get_funnel_leakage_analysis', { p_days: dias });
      if (error) throw error;
      return vazamentosSchema.parse(data);
    },
    staleTime: 5 * 60_000,
  });
}

/** Empresas paradas ha mais de `dias`, ordenadas pela receita que ja geraram. */
export function useCandidatosReativacao(dias = 60, limite = 20) {
  return useQuery({
    queryKey: ['candidatos-reativacao', dias, limite],
    queryFn: async (): Promise<CandidatoReativacao[]> => {
      const { data, error } = await supabase.rpc('get_reactivation_candidates', {
        p_days: dias,
        p_limit: limite,
      });
      if (error) throw error;
      return candidatosSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}
