import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { calcularConversaoPorDISC } from '@/lib/conversaoPorDISC';
import { lerTodasAsPaginas } from '@/lib/lerTodasAsPaginas';

async function buscarConversaoPorDISC(userId: string) {
  const [contatos, negocios] = await Promise.all([
    lerTodasAsPaginas((de, ate) => supabase
      .from('contacts')
      .select('id, behavior, relationship_stage')
      .eq('user_id', userId)
      .is('deleted_at', null)
      .or('behavior->>discProfile.not.is.null,behavior->>disc.not.is.null')
      .order('id')
      .range(de, ate)),
    lerTodasAsPaginas((de, ate) => supabase
      .from('deals')
      .select('contact_id, status, created_at, closed_at')
      .eq('user_id', userId)
      .order('id')
      .range(de, ate)),
  ]);
  return calcularConversaoPorDISC(contatos, negocios);
}

export function useDISCConversionMetrics() {
  const { user } = useAuth();

  const { data: metrics = [], isLoading: loading, isError, refetch } = useQuery({
    queryKey: ['disc-conversion-metrics', user?.id],
    queryFn: () => buscarConversaoPorDISC(user!.id),
    enabled: !!user,
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  const totalContacts = metrics.reduce((sum, m) => sum + m.total_contacts, 0);
  const totalConverted = metrics.reduce((sum, m) => sum + m.converted_count, 0);
  const overallConversionRate = totalContacts > 0 ? Math.round((totalConverted / totalContacts) * 100) : 0;
  const bestProfile = totalConverted > 0 ? metrics[0] : null;

  return { metrics, loading, isError, bestProfile, totalContacts, totalConverted, overallConversionRate, refetch };
}
