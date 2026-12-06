import { useQuery } from '@tanstack/react-query';
import { queryExternalData } from '@/lib/externalData';

/**
 * vw_companies_completo nao tem coluna user_id: o filtro por dono derrubava a
 * query e o card ficava vazio. O escopo vem da RLS de companies, porque a view
 * e security_invoker e o external-data a trata como USER_RLS_READ_ONLY_TABLES.
 */
export function useCompaniesCompletoView(companyId?: string) {
  return useQuery({
    queryKey: ['vw-companies-completo', companyId],
    queryFn: async () => {
      const { data, error } = await queryExternalData({
        table: 'vw_companies_completo',
        select: '*',
        filters: [{ type: 'eq', column: 'id', value: companyId! }],
        range: { from: 0, to: 0 },
      });
      if (error) throw error;
      return data?.[0] || null;
    },
    enabled: !!companyId,
    staleTime: 10 * 60 * 1000,
  });
}
