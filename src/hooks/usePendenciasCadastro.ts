import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

const contatoOrfaoSchema = z.array(
  z.object({
    contact_id: z.string(),
    nome: z.string().nullable(),
    created_at: z.string(),
  }),
);

const empresaSemCnpjSchema = z.array(
  z.object({
    company_id: z.string(),
    nome: z.string().nullable(),
    status: z.string().nullable(),
    created_at: z.string(),
  }),
);

export type ContatoOrfao = z.infer<typeof contatoOrfaoSchema>[number];
export type EmpresaSemCnpj = z.infer<typeof empresaSemCnpjSchema>[number];

/**
 * Contatos sem empresa vinculada. Os RPCs nao sao SECURITY DEFINER,
 * logo a RLS limita o resultado ao que o usuario ve.
 */
export function useContatosSemEmpresa(limite = 20) {
  return useQuery({
    queryKey: ['contatos-sem-empresa', limite],
    queryFn: async (): Promise<ContatoOrfao[]> => {
      const { data, error } = await supabase.rpc('get_orphan_contacts', { p_limit: limite });
      if (error) throw error;
      return contatoOrfaoSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}

/** Empresas ativas sem CNPJ, que nao podem ser enriquecidas nem conferidas na Receita. */
export function useEmpresasSemCnpj(limite = 20) {
  return useQuery({
    queryKey: ['empresas-sem-cnpj', limite],
    queryFn: async (): Promise<EmpresaSemCnpj[]> => {
      const { data, error } = await supabase.rpc('get_companies_without_cnpj', { p_limit: limite });
      if (error) throw error;
      return empresaSemCnpjSchema.parse(data ?? []);
    },
    staleTime: 5 * 60_000,
  });
}
