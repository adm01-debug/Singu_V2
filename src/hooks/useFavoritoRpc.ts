import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import {
  lerResultadoFavorito,
  mensagemDeErro,
  validarFavorito,
  type TipoFavorito,
} from '@/hooks/notificacoesEventosRegras';

/** Mesma chave de useFavoriteEntities: a sidebar e este botão compartilham o cache. */
const CHAVE_LISTA = 'user-favorites';
const CHAVE_STATUS = 'favorito-status';

/**
 * Estado de favorito de UM registro + alternância pela RPC toggle_favorite
 * (adiciona se não existe, remove se existe, tudo na mesma transação).
 */
export function useFavoritoRpc(tipo: TipoFavorito, entidadeId: string) {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const userId = user?.id;

  const estado = useQuery({
    queryKey: [CHAVE_STATUS, tipo, entidadeId, userId],
    enabled: Boolean(userId && entidadeId),
    staleTime: 60_000,
    queryFn: async (): Promise<boolean> => {
      const { data, error } = await supabase
        .from('favorites')
        .select('id')
        .eq('user_id', userId as string)
        .eq('entity_type', tipo)
        .eq('entity_id', entidadeId)
        .maybeSingle();
      if (error) throw error;
      return Boolean(data);
    },
  });

  const alternar = useMutation({
    mutationFn: async (): Promise<boolean> => {
      const v = validarFavorito(tipo, entidadeId, userId);
      const { data, error } = await supabase.rpc('toggle_favorite', {
        p_entity_type: v.tipo,
        p_entity_id: v.entidadeId,
        p_user_id: v.userId,
      });
      if (error) throw error;
      return lerResultadoFavorito(data);
    },
    onSuccess: (favorito) => {
      toast.success(favorito ? 'Adicionado aos favoritos.' : 'Removido dos favoritos.');
      queryClient.setQueryData([CHAVE_STATUS, tipo, entidadeId, userId], favorito);
      void queryClient.invalidateQueries({ queryKey: [CHAVE_LISTA, tipo] });
    },
    onError: (erro) => {
      logger.error('Falha ao alternar favorito', { erro });
      toast.error(mensagemDeErro(erro, 'Não foi possível atualizar o favorito.'));
    },
  });

  return {
    favorito: estado.data ?? false,
    carregando: estado.isLoading,
    alternando: alternar.isPending,
    alternar: alternar.mutate,
  };
}
