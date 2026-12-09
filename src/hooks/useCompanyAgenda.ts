import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import { ErroDeRegra } from '@/lib/erroDeRegra';

export type StatusNegocio = 'aberto' | 'ganho' | 'perdido';

/** Regra de negócio: reagendar exige data de hoje em diante. */
export function validarNovaData(data: string, hoje: string): string | null {
  if (!data) return 'Informe a nova data.';
  if (data < hoje) return 'A nova data precisa ser hoje ou depois.';
  return null;
}

export function validarReagendamentoVisita(data: string, motivo: string, hoje: string): string | null {
  return validarNovaData(data, hoje) ?? (motivo.trim().length < 3 ? 'Explique o motivo do reagendamento.' : null);
}

/** Negócio aberto fecha como ganho ou perdido; fechado só pode ser reaberto. */
export function statusPermitidos(atual: string | null): StatusNegocio[] {
  return atual === 'ganho' || atual === 'perdido' ? ['aberto'] : ['ganho', 'perdido'];
}

export function validarMudancaNegocio(novo: StatusNegocio, motivo: string): string | null {
  if (novo === 'perdido' && motivo.trim().length < 3) return 'Informe o motivo da perda.';
  return null;
}

export interface ItemInput { quantidade: string; preco: string; desconto: string }

const MAX_QUANTIDADE = 1_000_000;

export function validarItem(produtoId: string, i: ItemInput): string | null {
  if (!produtoId) return 'Escolha o produto.';
  const quantidade = i.quantidade.trim();
  const q = Number(quantidade);
  if (!/^\d+$/.test(quantidade) || !Number.isInteger(q) || q < 1) return 'A quantidade precisa ser um inteiro a partir de 1.';
  if (q > MAX_QUANTIDADE) return `A quantidade vai até ${MAX_QUANTIDADE.toLocaleString('pt-BR')}.`;
  const preco = i.preco.trim();
  if (preco && !/^\d+([.,]\d{1,2})?$/.test(preco)) return 'Preço inválido.';
  const d = i.desconto.trim() ? Number(i.desconto.replace(',', '.')) : 0;
  if (!Number.isFinite(d) || d < 0 || d > 100) return 'O desconto vai de 0 a 100%.';
  return null;
}

export const paraIso = (data: string) => new Date(`${data}T12:00:00`).toISOString();

export function useAgendaEmpresa(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresa-agenda', companyId, user?.id],
    enabled: !!user && !!companyId,
    queryFn: async () => {
      const [visitas, followups, negocios] = await Promise.all([
        supabase.from('scheduled_visits').select('id, visit_date, status, notes, visit_type')
          .eq('company_id', companyId).in('status', ['scheduled', 'rescheduled']).order('visit_date').limit(50),
        supabase.from('interactions').select('id, data_followup, resumo, conteudo, type')
          .eq('company_id', companyId).eq('requer_followup', true).eq('followup_concluido', false).order('data_followup').limit(50),
        supabase.from('deals').select('id, titulo, valor, status').eq('company_id', companyId).order('created_at', { ascending: false }).limit(50),
      ]);
      const erro = visitas.error ?? followups.error ?? negocios.error;
      if (erro) throw erro;
      return { visitas: visitas.data ?? [], followups: followups.data ?? [], negocios: negocios.data ?? [] };
    },
  });
}

export function useProdutosAtivos(enabled: boolean) {
  return useQuery({
    queryKey: ['produtos-ativos-lista'],
    enabled,
    staleTime: 10 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('products').select('id, name, unit_price').eq('is_active', true).order('name').limit(500);
      if (error) throw error;
      return data ?? [];
    },
  });
}

interface ResultadoRpc { success?: boolean; message?: string; error?: string }
function checar(data: unknown, error: { message: string } | null, padrao: string): void {
  if (error) throw new Error(error.message);
  const r = (data ?? {}) as ResultadoRpc;
  if (r.success === false) throw new Error(r.message ?? r.error ?? padrao);
}

export function useAcoesAgenda(companyId: string) {
  const qc = useQueryClient();
  const refresh = () => { void qc.invalidateQueries({ queryKey: ['empresa-agenda', companyId] }); void qc.invalidateQueries({ queryKey: ['interactions'] }); };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[agenda] falha ao ${acao}`, e);
    toast.error(e instanceof Error ? e.message : `Não foi possível ${acao}.`);
  };

  const concluirVisita = useMutation({
    mutationFn: async ({ id, notas }: { id: string; notas: string }) => {
      const { data, error } = await supabase.rpc('complete_visit', { p_visit_id: id, p_completion_notes: notas.trim() || undefined, p_create_interaction: true });
      if (error) throw new Error(error.message);
      if (!data) throw new Error('Visita não encontrada.');
    },
    onSuccess: () => { toast.success('Visita concluída e registrada no histórico.'); refresh(); },
    onError: falha('concluir a visita'),
  });

  const reagendarVisita = useMutation({
    mutationFn: async ({ id, data, motivo }: { id: string; data: string; motivo: string }) => {
      const { data: ok, error } = await supabase.rpc('reschedule_visit', { p_visit_id: id, p_new_date: paraIso(data), p_reason: motivo.trim() });
      if (error) throw new Error(error.message);
      if (!ok) throw new Error('Visita não encontrada.');
    },
    onSuccess: () => { toast.success('Visita reagendada.'); refresh(); },
    onError: falha('reagendar a visita'),
  });

  const reagendarFollowup = useMutation({
    mutationFn: async ({ id, data }: { id: string; data: string }) => {
      const r = await supabase.rpc('reschedule_followup', { p_interaction_id: id, p_new_date: paraIso(data) });
      checar(r.data, r.error, 'Follow-up não encontrado.');
    },
    onSuccess: () => { toast.success('Follow-up reagendado.'); refresh(); },
    onError: falha('reagendar o follow-up'),
  });

  const mudarNegocio = useMutation({
    mutationFn: async ({ id, status, motivo }: { id: string; status: StatusNegocio; motivo: string }) => {
      const erro = validarMudancaNegocio(status, motivo);
      if (erro) throw new ErroDeRegra(erro);
      const { data, error } = await supabase.rpc('update_deal_status', { p_deal_id: id, p_status: status, p_motivo: motivo.trim() || undefined });
      if (error) throw new Error(error.message);
      if (!data) throw new Error('Negócio não encontrado ou você não é o responsável.');
    },
    onSuccess: () => { toast.success('Negócio atualizado.'); refresh(); },
    onError: falha('atualizar o negócio'),
  });

  const adicionarItem = useMutation({
    mutationFn: async ({ dealId, produtoId, item }: { dealId: string; produtoId: string; item: ItemInput }) => {
      const erro = validarItem(produtoId, item);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('add_item_to_deal', {
        p_deal_id: dealId, p_product_id: produtoId, p_quantity: Number(item.quantidade),
        p_unit_price: item.preco.trim() ? Number(item.preco.replace(',', '.')) : undefined,
        p_discount_percent: item.desconto.trim() ? Number(item.desconto.replace(',', '.')) : 0,
      });
      checar(r.data, r.error, 'Não foi possível adicionar o item.');
    },
    onSuccess: () => { toast.success('Item adicionado; valor do negócio recalculado.'); refresh(); },
    onError: falha('adicionar o item'),
  });

  return { concluirVisita, reagendarVisita, reagendarFollowup, mudarNegocio, adicionarItem };
}
