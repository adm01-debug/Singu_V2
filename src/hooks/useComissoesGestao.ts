import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useRBAC } from '@/hooks/useRBAC';
import { parseApiError } from '@/lib/errorMessages';

/**
 * REV-002, parte 3. Tudo aqui passa pela edge `comissoes-gestao` porque:
 * - approve_commission/pay_commission recusam qualquer usuário logado
 *   (insufficient_privilege) e só rodam por service role;
 * - a RLS de commissions é self-only, sem policy de gestor, então listar a
 *   equipe pelo PostgREST não traz nada de ninguém.
 */
const comissaoGestaoSchema = z.object({
  id: z.string(),
  user_id: z.string(),
  deal_id: z.string().nullable(),
  deal_value: z.number(),
  commission_pct: z.number(),
  commission_value: z.number(),
  status: z.string().nullable(),
  approved_at: z.string().nullable(),
  paid_at: z.string().nullable(),
  created_at: z.string().nullable(),
  vendedor: z.string(),
  negocio: z.string().nullable(),
});

export type ComissaoGestao = z.infer<typeof comissaoGestaoSchema>;

const respostaListaSchema = z.object({ comissoes: z.array(comissaoGestaoSchema) });

/** Quem a edge aceita como gestor: admin ou manager, o mesmo par de `manage_team`. */
export function usePodeGerirComissoes(): boolean {
  const { hasPermission } = useRBAC();
  return hasPermission('manage_team');
}

async function chamarEdge(body: Record<string, unknown>): Promise<unknown> {
  const { data, error } = await supabase.functions.invoke('comissoes-gestao', { body });
  if (error) throw error;
  return data;
}

export function useComissoesGestao(habilitado: boolean) {
  return useQuery<ComissaoGestao[]>({
    queryKey: ['comissoes-gestao'],
    enabled: habilitado,
    queryFn: async () => respostaListaSchema.parse(await chamarEdge({ action: 'list' })).comissoes,
  });
}

function useAcaoComissao(action: 'approve' | 'pay', mensagem: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (commission_id: string) => chamarEdge({ action, commission_id }),
    onSuccess: () => {
      toast.success(mensagem);
      qc.invalidateQueries({ queryKey: ['comissoes-gestao'] });
      // O vendedor dono da comissão vê o próprio painel mudar sem recarregar.
      qc.invalidateQueries({ queryKey: ['commission-dashboard'] });
      qc.invalidateQueries({ queryKey: ['my-commissions'] });
    },
    // A edge devolve 409 com a frase exata quando a comissão não estava na
    // situação esperada — mostrar isso vale mais que "erro ao aprovar".
    onError: (e: unknown) => toast.error(parseApiError(e)),
  });
}

export function useAprovarComissao() {
  return useAcaoComissao('approve', 'Comissão aprovada');
}

export function usePagarComissao() {
  return useAcaoComissao('pay', 'Comissão marcada como paga');
}
