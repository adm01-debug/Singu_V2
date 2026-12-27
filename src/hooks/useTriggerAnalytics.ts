import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import type { Tables } from '@/integrations/supabase/types';
import { calcularEficaciaPorCanal } from '@/lib/eficaciaPorCanal';
import { lerTodasAsPaginas } from '@/lib/lerTodasAsPaginas';

export function useTriggerAnalytics(contactId?: string) {
  const { user } = useAuth();

  // Calculado na leitura: nada grava em trigger_channel_effectiveness.
  const canais = useQuery({
    queryKey: ['trigger-channel-effectiveness', contactId, user?.id],
    queryFn: async () => calcularEficaciaPorCanal(await lerTodasAsPaginas((de, ate) => {
      const usos = supabase.from('trigger_usage_history').select('channel, result').eq('user_id', user!.id);
      return (contactId ? usos.eq('contact_id', contactId) : usos).order('id').range(de, ate);
    })),
    enabled: !!user,
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  const { data, isLoading: loading } = useQuery({
    queryKey: ['trigger-analytics', contactId, user?.id],
    queryFn: async () => {
      const abQuery = contactId
        ? supabase.from('trigger_ab_tests').select('*').eq('user_id', user!.id).eq('contact_id', contactId).order('created_at', { ascending: false }).limit(50)
        : supabase.from('trigger_ab_tests').select('*').eq('user_id', user!.id).order('created_at', { ascending: false }).limit(50);

      const [abRes, buRes, intRes] = await Promise.all([
        abQuery,
        supabase.from('trigger_bundles').select('*').eq('user_id', user!.id).order('success_rate', { ascending: false }).limit(20),
        contactId
          ? supabase.from('trigger_intensity_history').select('*').eq('user_id', user!.id).eq('contact_id', contactId).order('created_at', { ascending: false }).limit(30)
          : Promise.resolve({ data: [] as Tables<'trigger_intensity_history'>[] }),
      ]);

      return {
        abTests: (abRes.data || []) as Tables<'trigger_ab_tests'>[],
        bundles: (buRes.data || []) as Tables<'trigger_bundles'>[],
        intensityHistory: (intRes.data || []) as Tables<'trigger_intensity_history'>[],
      };
    },
    enabled: !!user,
    staleTime: 5 * 60 * 1000,
    gcTime: 10 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  return {
    abTests: data?.abTests || [],
    channelEffectiveness: canais.data || [],
    channelLoading: canais.isLoading,
    channelError: canais.isError,
    refetchChannels: canais.refetch,
    bundles: data?.bundles || [],
    intensityHistory: data?.intensityHistory || [],
    loading,
  };
}
