import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';

export interface BloqueioDeAcesso {
  id: string;
  created_at: string;
  ip_address: string | null;
  country_code: string | null;
  city: string | null;
  block_reason: string;
  user_agent: string | null;
  attempted_endpoint: string | null;
  is_resolved: boolean | null;
}

/** SEGU-063: log de acessos recusados pela política de IP/país da conta. */
export function useAccessBlockedLog() {
  const { user } = useAuth();
  const qc = useQueryClient();

  const { data: bloqueios = [], isLoading } = useQuery({
    queryKey: ['access-blocked-log', user?.id],
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase
        .from('access_blocked_log')
        .select('id, created_at, ip_address, country_code, city, block_reason, user_agent, attempted_endpoint, is_resolved')
        .eq('user_id', user.id)
        .order('created_at', { ascending: false })
        .limit(50);
      if (error) return [];
      return (Array.isArray(data) ? data : []).map((linha) => ({
        ...linha,
        ip_address: typeof linha.ip_address === 'string' ? linha.ip_address : null,
      })) as BloqueioDeAcesso[];
    },
    enabled: !!user,
    staleTime: 60_000,
    refetchOnWindowFocus: false,
  });

  const resolver = useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase
        .from('access_blocked_log')
        .update({ is_resolved: true, resolved_at: new Date().toISOString() })
        .eq('user_id', user.id)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Bloqueio marcado como resolvido.');
      qc.invalidateQueries({ queryKey: ['access-blocked-log'] });
    },
    onError: () => toast.error('Erro ao marcar o bloqueio como resolvido.'),
  });

  const abertos = bloqueios.filter((b) => !b.is_resolved).length;
  return { bloqueios, isLoading, abertos, resolver };
}
