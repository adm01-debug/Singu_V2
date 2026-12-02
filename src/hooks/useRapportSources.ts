import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';

/**
 * Fonte de cada valor que entrou no perfil por sugestão aprovada, agrupada pelo tipo da
 * sugestão: fontes.hobby['Corrida'] === 'whatsapp'. A origem fica em
 * suggested_rapport_intel (é lá que useAIApprovals a deixa ao aprovar), não no contato.
 */
export type FontesDeRapport = Record<string, Record<string, string>>;

export const SEM_FONTES: FontesDeRapport = Object.freeze({});

export function montarFontes(
  linhas: ReadonlyArray<{ type: string | null; value: string | null; source: string | null }>,
): FontesDeRapport {
  const fontes: FontesDeRapport = {};
  for (const { type, value, source } of linhas) {
    if (!type || !value || !source) continue;
    fontes[type] ??= {};
    fontes[type][value] = source;
  }
  return fontes;
}

export function useRapportSources(contactId?: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['rapport-sources', contactId, user?.id],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('suggested_rapport_intel')
        .select('type, value, source')
        .eq('contact_id', contactId!)
        .eq('user_id', user!.id)
        .eq('status', 'approved')
        .limit(500);
      if (error) throw error;
      return montarFontes(data ?? []);
    },
    enabled: !!contactId && !!user,
    staleTime: 10 * 60 * 1000,
  });
}
