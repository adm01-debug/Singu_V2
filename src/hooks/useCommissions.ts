import { useQuery } from '@tanstack/react-query';
import { z } from 'zod';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import type { Database } from '@/integrations/supabase/types';

export type Commission = Pick<
  Database['public']['Tables']['commissions']['Row'],
  'id' | 'deal_id' | 'deal_value' | 'commission_pct' | 'commission_value' | 'status' | 'approved_at' | 'paid_at' | 'created_at'
>;

const blocoSchema = z.object({ count: z.number(), value: z.number() });

/**
 * As 4 chaves que `public.get_commission_dashboard(uuid)` devolve de verdade.
 * Validar em vez de fazer cast no Json: se o contrato do banco mudar, a tela
 * mostra erro em vez de somar `undefined`.
 */
const dashboardSchema = z.object({
  pending: blocoSchema,
  approved: blocoSchema,
  paid_this_month: blocoSchema,
  paid_total: blocoSchema,
});

export type CommissionDashboard = z.infer<typeof dashboardSchema>;

/**
 * Painel do próprio usuário. A RPC chama `assert_self_user_id(p_user_id)`, então
 * só aceita o uid de quem está logado — não serve para ver a equipe.
 */
export function useCommissionDashboard() {
  const { user } = useAuth();
  return useQuery<CommissionDashboard>({
    queryKey: ['commission-dashboard', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_commission_dashboard', { p_user_id: user!.id });
      if (error) throw error;
      return dashboardSchema.parse(data);
    },
  });
}

/**
 * Comissões do próprio usuário. A RLS de `commissions` é self-only nos 4
 * comandos (`user_id = auth.uid()`), então este SELECT nunca traz outra pessoa.
 */
export function useMyCommissions() {
  const { user } = useAuth();
  return useQuery<Commission[]>({
    queryKey: ['my-commissions', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase
        .from('commissions')
        .select('id, deal_id, deal_value, commission_pct, commission_value, status, approved_at, paid_at, created_at')
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return (data ?? []) as Commission[];
    },
  });
}

export const STATUS_COMISSAO: Record<string, { rotulo: string; classe: string }> = {
  pending: { rotulo: 'Pendente', classe: 'bg-muted text-muted-foreground' },
  approved: { rotulo: 'Aprovada', classe: 'bg-primary/15 text-primary' },
  paid: { rotulo: 'Paga', classe: 'bg-success/15 text-success' },
  cancelled: { rotulo: 'Cancelada', classe: 'bg-destructive/15 text-destructive' },
};

export function formatarReal(valor: number): string {
  return new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' }).format(valor);
}
