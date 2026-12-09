import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import {
  mensagemDeErro,
  textoConversasAtualizadas,
  validarSincronizacaoConversa,
} from '@/hooks/notificacoesEventosRegras';

export interface EmpresaOpcao {
  id: string;
  nome: string;
}

/**
 * Empresas da carteira do usuário. As RPCs assert_company_access exigem
 * companies.user_id = auth.uid(), então só estas podem ser usadas nas ações.
 */
export function useMinhasEmpresas(busca: string) {
  const { user } = useAuth();
  const userId = user?.id;
  const termo = busca.trim().replace(/[%,()]/g, ' ');
  return useQuery({
    queryKey: ['minhas-empresas-opcoes', userId, termo],
    enabled: Boolean(userId),
    staleTime: 60_000,
    queryFn: async (): Promise<EmpresaOpcao[]> => {
      let consulta = supabase
        .from('companies')
        .select('id, nome_crm')
        .eq('user_id', userId as string)
        .order('nome_crm', { ascending: true })
        .limit(50);
      if (termo) consulta = consulta.ilike('nome_crm', `%${termo}%`);
      const { data, error } = await consulta;
      if (error) throw error;
      return (data ?? []).map((e) => ({ id: e.id, nome: e.nome_crm }));
    },
  });
}

export interface SincronizacaoConversa {
  empresaId: string | null;
  novoStatus: string;
  canal: string;
}

/**
 * RPC sync_conversation_status: muda em lote o status das interações PENDENTES de
 * uma empresa em um canal. Retorna a quantidade de linhas afetadas.
 */
export function useSincronizarConversa() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: SincronizacaoConversa): Promise<number> => {
      const v = validarSincronizacaoConversa(entrada);
      const { data, error } = await supabase.rpc('sync_conversation_status', {
        p_company_id: v.empresaId,
        p_new_status: v.novoStatus,
        p_channel: v.canal,
      });
      if (error) throw error;
      return typeof data === 'number' ? data : 0;
    },
    onSuccess: (total) => {
      toast.success(textoConversasAtualizadas(total));
      void queryClient.invalidateQueries({ queryKey: ['interactions'] });
      void queryClient.invalidateQueries({ queryKey: ['company-interactions'] });
    },
    onError: (erro) => {
      logger.error('Falha ao sincronizar status das conversas', { erro });
      toast.error(mensagemDeErro(erro, 'Não foi possível atualizar as conversas.'));
    },
  });
}
