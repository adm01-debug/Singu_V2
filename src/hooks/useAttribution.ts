import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import { toast } from 'sonner';
import type { TablesInsert } from '@/integrations/supabase/types';
import { parseApiError } from '@/lib/errorMessages';

export type AttributionModel = 'first' | 'last' | 'linear' | 'u_shape' | 'w_shape' | 'time_decay';

export interface Touchpoint {
  id: string;
  user_id: string;
  contact_id: string | null;
  deal_id: string | null;
  touchpoint_type: string;
  source: string | null;
  medium: string | null;
  campaign: string | null;
  content: string | null;
  page_url: string | null;
  occurred_at: string;
  value_attributed: number;
  metadata: Record<string, unknown>;
}

export interface Allocation {
  touchpoint_id: string;
  type: string;
  source: string | null;
  medium: string | null;
  campaign: string | null;
  occurred_at: string;
  share: number;
  value: number;
}

export function useTouchpoints(opts: { contactId?: string; dealId?: string }) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['touchpoints', opts.contactId, opts.dealId, user?.id],
    enabled: !!(opts.contactId || opts.dealId) && !!user,
    queryFn: async () => {
      let q = supabase.from('attribution_touchpoints').select('id, user_id, contact_id, deal_id, touchpoint_type, source, medium, campaign, content, page_url, occurred_at, value_attributed, metadata').eq('user_id', user!.id).order('occurred_at', { ascending: false });
      if (opts.contactId) q = q.eq('contact_id', opts.contactId);
      if (opts.dealId) q = q.eq('deal_id', opts.dealId);
      const { data, error } = await q.limit(1000);
      if (error) throw error;
      return (data || []) as unknown as Touchpoint[];
    },
    staleTime: 60_000,
    refetchOnWindowFocus: false,
  });
}

export interface DealOption {
  id: string;
  titulo: string;
  status: string | null;
  valor: number | null;
  contact_name: string | null;
}

/** Negócios do usuario para escolher na atribuicao, sem precisar digitar o UUID. */
export function useDealsForAttribution() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['deals-for-attribution', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase
        .from('deals')
        .select('id, titulo, status, valor, contact_id')
        .eq('user_id', user!.id)
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      const deals = (data ?? []) as Array<{ id: string; titulo: string; status: string | null; valor: number | null; contact_id: string | null }>;
      const contactIds = [...new Set(deals.map((d) => d.contact_id).filter((id): id is string => !!id))];
      const names = new Map<string, string>();
      if (contactIds.length > 0) {
        const { data: contacts, error: contactsError } = await supabase
          .from('contacts')
          .select('id, first_name, last_name')
          .in('id', contactIds);
        if (contactsError) throw contactsError;
        for (const c of (contacts ?? []) as Array<{ id: string; first_name: string | null; last_name: string | null }>) {
          names.set(c.id, [c.first_name, c.last_name].filter(Boolean).join(' '));
        }
      }
      return deals.map(({ contact_id, ...deal }) => ({
        ...deal,
        contact_name: (contact_id && names.get(contact_id)) || null,
      })) as DealOption[];
    },
    staleTime: 60_000,
    refetchOnWindowFocus: false,
  });
}

export interface AttributionResult {
  model: string;
  allocations: Allocation[];
  total_value: number;
  touchpoints_count: number;
}

/** Calcula a atribuicao server-side, pela edge `attribution-calculator` (com tracing e limite proprio). */
export function useServerAttribution() {
  return useMutation({
    mutationFn: async (input: { deal_id: string; model: AttributionModel; deal_value: number }): Promise<AttributionResult> => {
      const { data, error } = await supabase.functions.invoke<{ ok: boolean; result: AttributionResult }>('attribution-calculator', { body: input });
      if (error) throw error;
      if (!data?.ok || !data.result) throw new Error('C?lculo de atribui??o n?o retornou resultado');
      return data.result;
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });
}

export function useAttribution(dealId: string | undefined, model: AttributionModel = 'linear', dealValue = 0) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['attribution', dealId, model, dealValue, user?.id],
    enabled: !!dealId && !!user,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('compute_attribution', {
        _deal_id: dealId!,
        _model: model,
        _deal_value: dealValue,
      });
      if (error) throw error;
      return data as unknown as { model: string; allocations: Allocation[]; total_value: number; touchpoints_count: number };
    },
    staleTime: 30_000,
    refetchOnWindowFocus: false,
  });
}

export function useRecordTouchpoint() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (input: Partial<Touchpoint> & { touchpoint_type: string }) => {
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase.from('attribution_touchpoints').insert({ ...input, user_id: user.id } as TablesInsert<'attribution_touchpoints'>);
      if (error) throw error;
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: ['touchpoints'] }); toast.success('Touchpoint registrado'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });
}
