import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

export const LIMITE_LOTE = 200;

/** Regra de negócio: resolver em lote exige ao menos 1 alerta e no máximo 200 por vez. */
export function validarLote(ids: string[]): string | null {
  if (ids.length === 0) return 'Selecione ao menos um alerta.';
  if (ids.length > LIMITE_LOTE) return `Selecione no máximo ${LIMITE_LOTE} alertas por vez.`;
  return null;
}

export function alternarSelecao(atual: string[], id: string): string[] {
  return atual.includes(id) ? atual.filter((x) => x !== id) : [...atual, id];
}

const PESO: Record<string, number> = { critical: 0, urgent: 0, high: 1, medium: 2, low: 3 };

/** Mais urgentes primeiro; empate pelo mais recente. */
export function ordenarAlertas<T extends { priority: string | null; created_at: string | null }>(lista: T[]): T[] {
  return [...lista].sort((a, b) => {
    const pa = PESO[a.priority ?? ''] ?? 4;
    const pb = PESO[b.priority ?? ''] ?? 4;
    if (pa !== pb) return pa - pb;
    return new Date(b.created_at ?? 0).getTime() - new Date(a.created_at ?? 0).getTime();
  });
}

export function useAlertasPendentes() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['alertas-pendentes', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase
        .from('alerts')
        .select('id, title, message, priority, type, created_at')
        .eq('user_id', user!.id)
        .is('actioned_at', null)
        .order('created_at', { ascending: false })
        .limit(LIMITE_LOTE);
      if (error) throw error;
      return ordenarAlertas(data ?? []);
    },
  });
}

export function useResolverAlertasEmLote() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (ids: string[]) => {
      const erro = validarLote(ids);
      if (erro) throw new Error(erro);
      const { data, error } = await supabase.rpc('resolve_alerts_batch', { p_alert_ids: ids });
      if (error) throw new Error(error.message);
      return (data ?? {}) as { total_resolvidos?: number };
    },
    onSuccess: (r) => {
      const n = r.total_resolvidos ?? 0;
      toast.success(n === 1 ? '1 alerta resolvido.' : `${n} alertas resolvidos.`);
      void qc.invalidateQueries({ queryKey: ['alertas-pendentes'] });
      void qc.invalidateQueries({ queryKey: ['active-alerts'] });
    },
    onError: (e) => {
      logger.error('[resolve_alerts_batch] falha', e);
      toast.error(e instanceof Error ? e.message : 'Não foi possível resolver os alertas.');
    },
  });
}
