import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';

export type FavoriteEntityType = 'company' | 'contact';

export interface FavoriteEntity {
  entityId: string;
  name: string;
}

/**
 * PD-2.2: favoritos de Empresas/Contatos (tabela `favorites`, entity_type +
 * entity_id — o mesmo modelo que o banco já expõe via RPC get_favorites).
 * O nome é resolvido em `companies`/`contacts`/`vw_search_contacts` para o
 * mega menu da sidebar mostrar rótulo legível.
 */
const FAVORITES_QUERY_KEY = 'user-favorites';

async function fetchFavorites(userId: string, type: FavoriteEntityType): Promise<FavoriteEntity[]> {
  const { data: rows, error } = await supabase
    .from('favorites')
    .select('entity_id, created_at')
    .eq('user_id', userId)
    .eq('entity_type', type)
    .order('created_at', { ascending: false })
    .limit(20);
  if (error) throw error;
  const ids = (rows || []).map(r => r.entity_id);
  if (ids.length === 0) return [];

  const names = new Map<string, string>();
  if (type === 'company') {
    const { data } = await supabase.from('companies').select('id, nome_crm, nome_fantasia').in('id', ids);
    for (const c of data || []) names.set(c.id, c.nome_crm || c.nome_fantasia || '');
  } else {
    const { data } = await supabase.from('contacts').select('id, first_name, last_name, email').in('id', ids);
    for (const c of data || []) {
      names.set(c.id, `${c.first_name ?? ''} ${c.last_name ?? ''}`.trim() || c.email || '');
    }
  }
  return ids.filter(id => names.get(id)).map(id => ({ entityId: id, name: names.get(id) as string }));
}

export function useFavoriteEntities(type: FavoriteEntityType, options: { enabled?: boolean } = {}) {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const enabled = (options.enabled ?? true) && Boolean(user);
  const queryKey = [FAVORITES_QUERY_KEY, type, user?.id];

  const { data: favorites = [], isLoading } = useQuery({
    queryKey,
    queryFn: () => fetchFavorites(user!.id, type),
    enabled,
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  const toggle = useMutation({
    mutationFn: async (entityId: string) => {
      if (!user) throw new Error('Not authenticated');
      const isFav = favorites.some(f => f.entityId === entityId);
      if (isFav) {
        const { error } = await supabase
          .from('favorites')
          .delete()
          .eq('user_id', user.id)
          .eq('entity_type', type)
          .eq('entity_id', entityId);
        if (error) throw error;
      } else {
        const { error } = await supabase
          .from('favorites')
          .insert([{ user_id: user.id, entity_type: type, entity_id: entityId }]);
        if (error) throw error;
      }
      return { entityId, added: !isFav };
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [FAVORITES_QUERY_KEY, type] });
    },
  });

  return {
    favorites,
    isFavorite: (entityId: string) => favorites.some(f => f.entityId === entityId),
    toggle: toggle.mutate,
    isToggling: toggle.isPending,
    isLoading,
  };
}