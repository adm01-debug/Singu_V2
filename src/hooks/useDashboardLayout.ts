import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { queryExternalData, insertExternalData, updateExternalData } from '@/lib/externalData';
import { useAuth } from '@/hooks/useAuth';

const TABLE = 'dashboard_layouts';
const LAYOUT_NAME = 'bi-avancado';

interface DashboardLayoutRow {
  id: string;
  layout_name: string;
  widgets: string[];
}

export function useDashboardLayout() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const key = ['dashboard-layout', LAYOUT_NAME, user?.id];

  const query = useQuery({
    queryKey: key,
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await queryExternalData<DashboardLayoutRow>({
        table: TABLE,
        select: 'id, layout_name, widgets',
        filters: [
          { type: 'eq', column: 'layout_name', value: LAYOUT_NAME },
        ],
        range: { from: 0, to: 0 },
      });
      if (error) throw error;
      const row = (data || [])[0];
      return row ? { id: row.id, widgets: Array.isArray(row.widgets) ? row.widgets : [] } : null;
    },
    staleTime: 5 * 60 * 1000,
  });

  const save = useMutation({
    mutationFn: async (widgets: string[]) => {
      if (!user) throw new Error('N\u00e3o autenticado');
      if (query.data?.id) {
        const { error } = await updateExternalData(TABLE, query.data.id, { widgets });
        if (error) throw error;
        return;
      }
      const { error } = await insertExternalData(TABLE, {
        layout_name: LAYOUT_NAME,
        widgets,
        is_active: true,
      });
      if (error) throw error;
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: key }),
  });

  return {
    savedWidgets: query.data?.widgets ?? null,
    isLoading: query.isLoading,
    save,
  };
}