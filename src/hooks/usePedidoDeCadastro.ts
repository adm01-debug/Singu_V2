import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useActionToast } from '@/hooks/useActionToast';
import { parseApiError } from '@/lib/errorMessages';
import type { PapelEmpresa } from '@/hooks/useEmpresaPapeis';

/** Tipo da fila de revisão em que aprovar cria a empresa (migration 20270101100000). */
export const TIPO_PEDIDO_CADASTRO = 'cadastro_empresa';

export type PedidoDeCadastro = { nome: string; papel: PapelEmpresa; cnpj: string; email: string; motivo: string };

const RespostaSchema = z.object({ status: z.string(), message: z.string().optional() });
const CHAVE = ['pedidos-de-cadastro'] as const;

export function usePedirCadastro() {
  const qc = useQueryClient();
  const toast = useActionToast();
  return useMutation({
    mutationFn: async (p: PedidoDeCadastro) => {
      const { data, error } = await supabase.rpc('cadastro_pedir', {
        p_nome: p.nome, p_papel: p.papel, p_cnpj: p.cnpj || undefined, p_email: p.email || undefined, p_motivo: p.motivo || undefined,
      });
      if (error) throw error;
      return RespostaSchema.parse(data);
    },
    onSuccess: (r) => {
      if (r.status === 'success') toast.success('Pedido enviado', 'Você é avisado aqui quando for aprovado ou recusado.');
      else toast.error('O pedido não foi enviado', r.message);
      void qc.invalidateQueries({ queryKey: CHAVE });
    },
    onError: (e) => toast.error('O pedido não foi enviado', parseApiError(e)),
  });
}

export function useMeusPedidos() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CHAVE, 'meus', user?.id],
    enabled: Boolean(user),
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('cadastro_meus_pedidos');
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** Empresas parecidas com a do pedido, por CNPJ, nome e domínio do e-mail. Só quem decide recebe. */
export function useParecidas(pedidoId: string, ativo: boolean) {
  return useQuery({
    queryKey: [...CHAVE, 'parecidas', pedidoId],
    enabled: ativo,
    // Outra pessoa pode cadastrar a mesma empresa enquanto o pedido espera.
    staleTime: 0,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('cadastro_pedido_parecidas', { p_id: pedidoId });
      if (error) throw error;
      return data ?? [];
    },
  });
}
