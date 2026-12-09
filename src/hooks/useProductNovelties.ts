import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import type { Tables } from '@/integrations/supabase/types';

export type ProductNovelty = Tables<'product_novelties'>;

export interface NoveltyRow extends ProductNovelty {
  product_name: string;
  product_sku: string | null;
  product_category: string | null;
}

export const NOVELTY_SOURCE_LABEL: Record<string, string> = {
  manual: 'Manual',
  import: 'Importação',
  pipeline_auto: 'Pipeline automático',
  pipeline_backfill: 'Carga histórica',
  migration_from_supplier: 'Migração de fornecedor',
  spot_new_product: 'Spot — produto novo',
  spot_catalogo_novidades: 'Spot — catálogo de novidades',
  xbz_recently_promoted: 'XBZ',
  asia_recently_promoted: 'Ásia',
  sm_recently_promoted: 'SM',
  '88brindes_recently_promoted': '88 Brindes',
};

/** Regra de negócio: novidade só vale enquanto ativa e não expirada. */
export function isNoveltyLive(n: Pick<ProductNovelty, 'is_active' | 'expires_at'>, now = Date.now()): boolean {
  if (!n.is_active) return false;
  return !n.expires_at || new Date(n.expires_at).getTime() > now;
}

/** Dias restantes até expirar (null = sem prazo). */
export function daysLeft(n: Pick<ProductNovelty, 'expires_at'>, now = Date.now()): number | null {
  if (!n.expires_at) return null;
  return Math.max(0, Math.ceil((new Date(n.expires_at).getTime() - now) / 86_400_000));
}

/** Destaques primeiro; depois as mais recentes. */
export function sortNovelties<T extends Pick<ProductNovelty, 'is_highlighted' | 'detected_at'>>(rows: T[]): T[] {
  return [...rows].sort((a, b) => {
    if (a.is_highlighted !== b.is_highlighted) return a.is_highlighted ? -1 : 1;
    return new Date(b.detected_at).getTime() - new Date(a.detected_at).getTime();
  });
}

export function useProductNovelties() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['product-novelties'],
    enabled: !!user,
    queryFn: async (): Promise<NoveltyRow[]> => {
      const { data, error } = await supabase.from('product_novelties').select('*')
        .order('detected_at', { ascending: false }).limit(500);
      if (error) throw error;
      const rows = data ?? [];
      if (rows.length === 0) return [];
      const productIds = [...new Set(rows.map((r) => r.product_id))];
      const prod = await supabase.from('products').select('id, name, sku, category').in('id', productIds);
      if (prod.error) throw prod.error;
      const pById = new Map((prod.data ?? []).map((p) => [p.id, p]));
      return rows.map((r) => {
        const p = pById.get(r.product_id);
        return {
          ...r,
          product_name: p?.name ?? 'Produto removido',
          product_sku: p?.sku ?? null,
          product_category: p?.category ?? null,
        };
      });
    },
    staleTime: 60_000,
  });
}
