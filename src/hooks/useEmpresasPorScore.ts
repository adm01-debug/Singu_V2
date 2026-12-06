import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

const distribuicaoSchema = z.object({
  total: z.coerce.number(),
  avg_score: z.coerce.number().nullable(),
  grade_a: z.coerce.number(),
  grade_b: z.coerce.number(),
  grade_c: z.coerce.number(),
  grade_d: z.coerce.number(),
  grade_f: z.coerce.number(),
});

export type DistribuicaoGrade = z.infer<typeof distribuicaoSchema>;

const empresasSchema = z.array(
  z.object({
    company_id: z.string(),
    nome_crm: z.string().nullable(),
    lead_score: z.coerce.number(),
    grade: z.string(),
    status: z.string().nullable(),
    is_customer: z.boolean().nullable(),
    last_interaction: z.string().nullable(),
  }),
);

export type EmpresaPorScore = z.infer<typeof empresasSchema>[number];

export const GRADES_EMPRESA = ['A', 'B', 'C', 'D', 'F'] as const;
export type GradeEmpresa = (typeof GRADES_EMPRESA)[number];

/**
 * Distribuicao por grade das empresas ativas, calculada em companies.lead_score.
 * Dimensao diferente de lead_scores (que e por contato e alimentada pela edge lead-scorer).
 */
export function useDistribuicaoGradeEmpresas() {
  return useQuery({
    queryKey: ['distribuicao-grade-empresas'],
    queryFn: async (): Promise<DistribuicaoGrade> => {
      const { data, error } = await supabase.rpc('get_lead_grade_distribution');
      if (error) throw error;
      return distribuicaoSchema.parse(data);
    },
    staleTime: 5 * 60_000,
  });
}

/** Empresas com score minimo, opcionalmente filtradas por grade. */
export function useEmpresasPorScore(grade: GradeEmpresa | 'todas', limite = 50) {
  return useQuery({
    queryKey: ['empresas-por-score', grade, limite],
    queryFn: async (): Promise<EmpresaPorScore[]> => {
      // p_grade tem DEFAULT NULL no banco: omitir a chave devolve todas as grades
      const { data, error } = await supabase.rpc('get_leads_by_score', {
        p_min_score: 0,
        p_limit: limite,
        ...(grade === 'todas' ? {} : { p_grade: grade }),
      });
      if (error) throw error;
      return empresasSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}
