import { useQuery } from '@tanstack/react-query';
import { queryExternalData } from '@/lib/externalData';

/**
 * vw_companies_duplicatas nao tem coluna user_id: o filtro por dono derrubava a
 * query e a lista ficava vazia. O escopo vem da RLS de companies (view
 * security_invoker, listada em USER_RLS_READ_ONLY_TABLES no external-data).
 */
export function useCompaniesDuplicatasView(limit = 50) {
  return useQuery({
    queryKey: ['vw-companies-duplicatas', limit],
    queryFn: async () => {
      const { data, error } = await queryExternalData({
        table: 'vw_companies_duplicatas',
        select: '*',
        range: { from: 0, to: limit - 1 },
      });
      if (error) throw error;
      return data || [];
    },
    staleTime: 10 * 60 * 1000,
  });
}
