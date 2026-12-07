import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

const empresaInativaSchema = z.array(
  z.object({
    company_id: z.string(),
    company_name: z.string().nullable(),
    last_interaction_date: z.string().nullable(),
    days_inactive: z.coerce.number().nullable(),
    is_customer: z.boolean().nullable(),
    total_revenue: z.coerce.number().nullable(),
    priority: z.string().nullable(),
  }),
);

const empresaParadaSchema = z.array(
  z.object({
    company_id: z.string(),
    company_name: z.string().nullable(),
    user_name: z.string().nullable(),
    days_stale: z.coerce.number().nullable(),
    last_activity: z.string().nullable(),
  }),
);

const empresaEngajadaSchema = z.array(
  z.object({
    ranking: z.coerce.number(),
    company_id: z.string(),
    nome_crm: z.string().nullable(),
    total_interacoes: z.coerce.number(),
    ultima_interacao: z.string().nullable(),
  }),
);

export type EmpresaInativa = z.infer<typeof empresaInativaSchema>[number];
export type EmpresaParada = z.infer<typeof empresaParadaSchema>[number];
export type EmpresaEngajada = z.infer<typeof empresaEngajadaSchema>[number];

/**
 * Empresas sem interacao ha pelo menos `dias`, com receita e prioridade.
 * RPC sem SECURITY DEFINER: a RLS limita o resultado ao que o usuario ve.
 */
export function useEmpresasInativas(dias = 180, limite = 20) {
  return useQuery({
    queryKey: ['empresas-inativas', dias, limite],
    queryFn: async (): Promise<EmpresaInativa[]> => {
      const { data, error } = await supabase.rpc('get_inactive_companies', {
        p_days: dias,
        p_limit: limite,
      });
      if (error) throw error;
      return empresaInativaSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}

/** Empresas sem nenhuma atividade ha pelo menos `dias`, com o responsavel atual. */
export function useEmpresasParadas(dias = 90, limite = 20) {
  return useQuery({
    queryKey: ['empresas-paradas', dias, limite],
    queryFn: async (): Promise<EmpresaParada[]> => {
      const { data, error } = await supabase.rpc('get_stale_companies', {
        p_days: dias,
        p_limit: limite,
      });
      if (error) throw error;
      return empresaParadaSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}

/** Ranking de empresas por numero de interacoes no periodo. */
export function useEmpresasMaisEngajadas(limite = 10, dias = 365) {
  return useQuery({
    queryKey: ['empresas-mais-engajadas', limite, dias],
    queryFn: async (): Promise<EmpresaEngajada[]> => {
      const { data, error } = await supabase.rpc('get_top_companies_by_interactions', {
        p_limit: limite,
        p_days: dias,
      });
      if (error) throw error;
      return empresaEngajadaSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}
