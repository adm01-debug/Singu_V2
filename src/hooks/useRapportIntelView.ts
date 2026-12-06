import { useQuery } from '@tanstack/react-query';
import { queryExternalData } from '@/lib/externalData';
import { useAuth } from '@/hooks/useAuth';

export interface RapportIntel {
  contact_id?: string;
  user_id?: string;
  full_name?: string;
  birthday?: string;
  family_info?: string;
  hobbies?: string[];
  interests?: string[];
  personal_notes?: string;
  top_values?: string[];
  positive_anchors?: string[];
  upcoming_events?: string[];
   relatives?: Record<string, unknown>[];
}

/**
 * `vw_singu_rapport_intel.positive_anchors` vem de `emotional_anchors` (anchor_type = 'positive')
 * como objetos `{trigger_word, emotional_state, strength}`; a UI trabalha com a lista de textos.
 */
export function normalizeRapportIntel(row: RapportIntel): RapportIntel {
  const raw: unknown = row.positive_anchors;
  if (!Array.isArray(raw)) return { ...row, positive_anchors: [] };
  const anchors = raw
    .map((a: unknown) => {
      if (typeof a === 'string') return a;
      if (a && typeof a === 'object' && typeof (a as { trigger_word?: unknown }).trigger_word === 'string') {
        return (a as { trigger_word: string }).trigger_word;
      }
      return null;
    })
    .filter((a): a is string => !!a);
  return { ...row, positive_anchors: anchors };
}

export function useRapportIntel(contactId?: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['rapport-intel', contactId, user?.id],
    queryFn: async () => {
      if (!contactId) return null;
      const { data, error } = await queryExternalData<RapportIntel>({
        table: 'vw_singu_rapport_intel',
        filters: [
          { type: 'eq', column: 'contact_id', value: contactId },
          { type: 'eq', column: 'user_id', value: user!.id },
        ],
        range: { from: 0, to: 0 },
      });
      if (error) throw error;
      return data?.[0] ? normalizeRapportIntel(data[0]) : null;
    },
    enabled: !!contactId && !!user,
    staleTime: 10 * 60 * 1000,
  });
}

export function useRapportIntelList() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['rapport-intel-list', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await queryExternalData<RapportIntel>({
        table: 'vw_singu_rapport_intel',
        filters: [{ type: 'eq', column: 'user_id', value: user!.id }],
        range: { from: 0, to: 99 },
      });
      if (error) throw error;
      return (data || []).map(normalizeRapportIntel);
    },
    staleTime: 10 * 60 * 1000,
  });
}
