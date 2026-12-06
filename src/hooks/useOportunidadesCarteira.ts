import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

const upsellSchema = z.array(
  z.object({
    company_id: z.string(),
    name: z.string().nullable(),
    last_deal_value: z.coerce.number().nullable(),
    suggested_value: z.coerce.number().nullable(),
  }),
);

const esfriandoSchema = z.array(
  z.object({
    company_id: z.string(),
    name: z.string().nullable(),
    days_since_touch: z.coerce.number().nullable(),
    touchpoints_total: z.coerce.number(),
    revenue: z.coerce.number(),
  }),
);

export type CandidatoUpsell = z.infer<typeof upsellSchema>[number];
export type ClienteEsfriando = z.infer<typeof esfriandoSchema>[number];

export function useCandidatosUpsell(dias = 90) {
  return useQuery({
    queryKey: ['oportunidades-carteira', 'upsell', dias],
    queryFn: async (): Promise<CandidatoUpsell[]> => {
      const { data, error } = await supabase.rpc('get_upsell_candidates', { p_days: dias });
      if (error) throw error;
      return upsellSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}

export function useClientesEsfriando(minDias = 14) {
  return useQuery({
    queryKey: ['oportunidades-carteira', 'esfriando', minDias],
    queryFn: async (): Promise<ClienteEsfriando[]> => {
      const { data, error } = await supabase.rpc('get_low_touch_customers', { p_min_days: minDias });
      if (error) throw error;
      return esfriandoSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}
