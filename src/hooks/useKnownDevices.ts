import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';
import { useAuth } from './useAuth';

export interface KnownDevice {
  id: string;
  device_name: string | null;
  device_type: string | null;
  os: string | null;
  browser: string | null;
  first_seen_at: string | null;
  last_seen_at: string | null;
  login_count: number | null;
  is_trusted: boolean | null;
  is_revoked: boolean | null;
}

/** Dispositivos reconhecidos da conta (public.user_known_devices, escopo do próprio usuário por RLS). */
export function useKnownDevices(habilitado = true) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const key = ['known-devices', user?.id];

  const query = useQuery({
    queryKey: key,
    enabled: habilitado && !!user,
    queryFn: async (): Promise<KnownDevice[]> => {
      const { data, error } = await supabase
        .from('user_known_devices')
        .select('id, device_name, device_type, os, browser, first_seen_at, last_seen_at, login_count, is_trusted, is_revoked')
        .order('last_seen_at', { ascending: false, nullsFirst: false })
        .limit(50);
      if (error) throw error;
      return (data ?? []) as KnownDevice[];
    },
    staleTime: 60_000,
  });

  const revogar = useMutation({
    mutationFn: async (id: string) => {
      const { error } = await supabase
        .from('user_known_devices')
        .update({ is_revoked: true, revoked_at: new Date().toISOString() })
        .eq('id', id);
      if (error) throw error;
      // is_revoked é só a marca na lista; quem derruba o acesso é o encerramento das sessões.
      // O Auth não encerra por aparelho: saem todas, menos a atual.
      const { error: erroSaida } = await supabase.auth.signOut({ scope: 'others' });
      if (erroSaida) {
        throw new Error('Dispositivo marcado como revogado, mas as sessões não foram encerradas. Use "Encerrar outras sessões".');
      }
    },
    onSuccess: () => toast.success('Dispositivo revogado e outras sessões encerradas.'),
    onError: (e: Error) => toast.error(parseApiError(e)),
    onSettled: () => qc.invalidateQueries({ queryKey: key }),
  });

  const encerrarOutrasSessoes = useMutation({
    mutationFn: async () => {
      const { error } = await supabase.auth.signOut({ scope: 'others' });
      if (error) throw error;
    },
    onSuccess: () => toast.success('As outras sessões foram encerradas.'),
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  return { ...query, revogar, encerrarOutrasSessoes };
}
