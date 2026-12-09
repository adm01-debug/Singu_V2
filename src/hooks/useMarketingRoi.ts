import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import type { Tables } from '@/integrations/supabase/types';

export type MarketingRoiRow = Tables<'marketing_roi_data'>;

export const ROI_CHANNELS = [
  'Google Ads', 'Meta Ads', 'LinkedIn Ads', 'E-mail', 'WhatsApp', 'Eventos', 'Indicação', 'Orgânico',
] as const;

export interface RoiInput {
  channel: string;
  investment: number;
  period_start: string;
  period_end: string;
  leads_generated: number;
  customers_acquired: number;
  revenue_generated: number;
}

/** Regras: período coerente, valores não negativos e clientes ≤ leads. */
export function validateRoi(i: RoiInput): string | null {
  if (!i.channel.trim()) return 'Informe o canal.';
  if (!i.period_start || !i.period_end) return 'Informe o período.';
  if (i.period_end < i.period_start) return 'O fim do período não pode ser anterior ao início.';
  if ([i.investment, i.leads_generated, i.customers_acquired, i.revenue_generated].some((n) => !Number.isFinite(n) || n < 0)) {
    return 'Valores não podem ser negativos.';
  }
  if (i.customers_acquired > i.leads_generated) return 'Clientes adquiridos não pode superar os leads gerados.';
  return null;
}

export interface RoiMetrics {
  roi: number | null; // (receita - investimento) / investimento, em %
  cac: number | null; // investimento / clientes
  cpl: number | null; // investimento / leads
  conversion: number | null; // clientes / leads, em %
}

export function computeRoiMetrics(r: Pick<MarketingRoiRow, 'investment' | 'leads_generated' | 'customers_acquired' | 'revenue_generated'>): RoiMetrics {
  const inv = Number(r.investment ?? 0);
  const leads = r.leads_generated ?? 0;
  const cust = r.customers_acquired ?? 0;
  const rev = Number(r.revenue_generated ?? 0);
  return {
    roi: inv > 0 ? ((rev - inv) / inv) * 100 : null,
    cac: cust > 0 ? inv / cust : null,
    cpl: leads > 0 ? inv / leads : null,
    conversion: leads > 0 ? (cust / leads) * 100 : null,
  };
}

export function useMarketingRoi() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['marketing-roi', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('marketing_roi_data').select('*')
        .order('period_start', { ascending: false });
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useCreateMarketingRoi() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: RoiInput) => {
      if (!user) throw new Error('Não autenticado');
      const invalid = validateRoi(i);
      if (invalid) throw new Error(invalid);
      const { error } = await supabase.from('marketing_roi_data').insert({ ...i, channel: i.channel.trim(), user_id: user.id });
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Período registrado'); qc.invalidateQueries({ queryKey: ['marketing-roi'] }); },
    onError: (e) => { logger.error('[marketing_roi_data] falha', e); toast.error('Não foi possível registrar o período.'); },
  });
}
