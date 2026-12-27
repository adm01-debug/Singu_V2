import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';

/** Junção de cadastro pendente ao contato que já existe (migration 20270101170000). Só o gestor. */
const CHAVE = 'juncoes-de-pendente';
const RespostaSchema = z.object({
  fusao_id: z.string(),
  nao_movidos: z.number().optional(),
  leads_entregues: z.number().optional(),
  vendedor: z.string().nullish(),
  leads_na_fila: z.number().optional(),
  nao_devolvidos: z.array(z.object({ tabela: z.string() }).passthrough()).optional(),
});

/** Quem já existe com o mesmo e-mail, telefone ou nome do pendente. */
export function useParecidosDoPendente(contactId: string, ativo: boolean) {
  return useQuery({
    queryKey: [CHAVE, 'parecidos', contactId],
    enabled: ativo,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('contato_pendente_parecidos', { p_contact_id: contactId });
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** O pendente pediu para não receber contato? A junção pergunta se o pedido é da mesma pessoa. */
export function usePedidoDeSaida(contactId: string, ativo: boolean) {
  return useQuery({
    queryKey: [CHAVE, 'saida', contactId],
    enabled: ativo,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('contato_nao_contatar').select('id').eq('contact_id', contactId).in('situacao', ['valendo', 'a_confirmar']).limit(1);
      if (error) throw error;
      return data.length > 0;
    },
  });
}

/** As últimas junções, para poder voltar atrás. */
export function useJuncoesRecentes(ativo: boolean) {
  return useQuery({
    queryKey: [CHAVE, 'recentes'],
    enabled: ativo,
    staleTime: 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('contato_fusoes').select('id, nome_arquivado, nome_fica, contato_fica_id, feita_em')
        .is('desfeita_em', null).order('feita_em', { ascending: false }).limit(5);
      if (error) throw error;
      return data;
    },
  });
}

function useDepoisDeMudar() {
  const qc = useQueryClient();
  return () => {
    for (const chave of [CHAVE, 'triagem-cadastros', 'contatos-sem-empresa', 'leads-lista']) void qc.invalidateQueries({ queryKey: [chave] });
  };
}

export function useDesfazerJuncao() {
  const depois = useDepoisDeMudar();
  return useMutation({
    mutationFn: async (fusaoId: string) => {
      const { data, error } = await supabase.rpc('contato_fusao_desfazer', { p_fusao_id: fusaoId });
      if (error) throw error;
      return RespostaSchema.parse(data);
    },
    onSuccess: (r) => {
      if (r.nao_devolvidos?.length) toast.warning('Junção desfeita, com uma ressalva', { description: 'Parte do histórico já tinha sido levada para outro cadastro e ficou lá.' });
      else toast.success('Junção desfeita', { description: r.leads_na_fila ? 'O cadastro voltou para a triagem, e o pedido, para a fila de leads.' : 'O cadastro voltou para a triagem.' });
    },
    onError: (e) => toast.error(parseApiError(e)),
    onSettled: depois,
  });
}

export function useJuntarPendente() {
  const depois = useDepoisDeMudar();
  const desfazer = useDesfazerJuncao();
  return useMutation({
    mutationFn: async (v: { pendenteId: string; certoId: string; saidaNaoEDela?: string }) => {
      const { data, error } = await supabase.rpc('contato_juntar_pendente', {
        p_pendente: v.pendenteId,
        p_certo: v.certoId,
        ...(v.saidaNaoEDela !== undefined && { p_saida_vale: false, p_saida_motivo: v.saidaNaoEDela }),
      });
      if (error?.code === '57014') throw new Error('Este cadastro tem histórico demais para juntar pela tela. Nada foi alterado.');
      if (error) throw error;
      return RespostaSchema.parse(data);
    },
    onSuccess: (r) => {
      toast.success('Cadastros juntados', {
        description: r.leads_entregues && r.vendedor ? `O pedido foi para ${r.vendedor}, que cuida deste cliente.` : 'As conversas e os pedidos passaram para o cadastro certo.',
        action: { label: 'Desfazer', onClick: () => desfazer.mutate(r.fusao_id) },
      });
    },
    onError: (e) => toast.error(parseApiError(e)),
    onSettled: depois,
  });
}
