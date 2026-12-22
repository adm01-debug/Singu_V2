import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';

export const PAPEIS_TRIAGEM = {
  cliente: 'Cliente',
  fornecedor: 'Fornecedor',
  prestador: 'Prestador de serviço',
  transportadora: 'Transportadora',
  parceiro: 'Parceiro',
  concorrente: 'Concorrente',
  outro: 'Outro (equipe, engano, propaganda)',
} as const;

export type PapelTriagem = keyof typeof PAPEIS_TRIAGEM;

const papelSchema = z.enum(['cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro', 'concorrente', 'outro']);

const triagemSchema = z.array(
  z.object({
    contact_id: z.string(),
    nome: z.string().nullable(),
    telefone: z.string().nullable(),
    origem: z.string(),
    status: z.enum(['aguardando', 'sugerido']),
    papel: papelSchema.nullable(),
    confianca: z.enum(['alta', 'media', 'baixa']).nullable(),
    prova: z.string().nullable(),
    empresa_citada: z.string().nullable(),
    company_id: z.string().nullable(),
    empresa_nome: z.string().nullable(),
    created_at: z.string(),
  }),
);

export type CadastroEmTriagem = z.infer<typeof triagemSchema>[number];

/** Quem escreveu ou ligou sem cadastro, com a sugestao da IA. A RLS limita ao que o usuario ve. */
export function useTriagemCadastros(limite = 20) {
  return useQuery({
    queryKey: ['triagem-cadastros', limite],
    queryFn: async (): Promise<CadastroEmTriagem[]> => {
      const { data, error } = await supabase.rpc('get_triagem_cadastros' as never, { p_limit: limite } as never);
      if (error) throw error;
      return triagemSchema.parse(data ?? []);
    },
    staleTime: 60_000,
  });
}

export function useConfirmarTriagem() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (v: { contactId: string; papel: PapelTriagem; companyId: string | null }) => {
      const { error } = await supabase.rpc(
        'triagem_confirmar' as never,
        { p_contact_id: v.contactId, p_papel: v.papel, p_company_id: v.companyId } as never,
      );
      if (error) throw error;
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['triagem-cadastros'] });
      void queryClient.invalidateQueries({ queryKey: ['contatos-sem-empresa'] });
    },
  });
}
