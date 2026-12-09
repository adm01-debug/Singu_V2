import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';

export const TIPOS_META = [
  { value: 'deals_count', label: 'Negócios fechados' }, { value: 'deals_value', label: 'Valor em negócios (R$)' },
  { value: 'interactions', label: 'Interações' }, { value: 'new_companies', label: 'Novas empresas' },
  { value: 'proposals', label: 'Propostas' },
] as const;
export const PERIODOS_META = [
  { value: 'daily', label: 'Diária' }, { value: 'weekly', label: 'Semanal' }, { value: 'monthly', label: 'Mensal' },
  { value: 'quarterly', label: 'Trimestral' }, { value: 'yearly', label: 'Anual' },
] as const;

export interface MetaInput { tipo: string; periodo: string; alvo: string }

/** Meta pessoal (user_goals): tipo/período da lista; alvo > 0, inteiro exceto para valor em R$. */
export function validarMeta(i: MetaInput): string | null {
  if (!TIPOS_META.some((t) => t.value === i.tipo)) return 'Escolha o tipo da meta.';
  if (!PERIODOS_META.some((p) => p.value === i.periodo)) return 'Escolha o período da meta.';
  const n = Number(i.alvo.replace(',', '.'));
  if (!Number.isFinite(n) || n <= 0) return 'O alvo precisa ser um número maior que zero.';
  if (n > 1_000_000_000) return 'O alvo é grande demais.';
  if (i.tipo !== 'deals_value' && !Number.isInteger(n)) return 'Para este tipo, o alvo precisa ser um número inteiro.';
  return null;
}

export interface MetaVendasInput { tipo: string; alvo: string; inicio: string; fim: string }

/** Meta da equipe de vendas (sales_goals): inteira, período com início <= fim. */
export function validarMetaVendas(i: MetaVendasInput): string | null {
  if (!TIPOS_META.some((t) => t.value === i.tipo)) return 'Escolha o tipo da meta.';
  const n = Number(i.alvo);
  if (!Number.isInteger(n) || n <= 0 || n > 2_000_000_000) return 'O alvo precisa ser um inteiro maior que zero.';
  if (!/^\d{4}-\d{2}-\d{2}$/.test(i.inicio) || !/^\d{4}-\d{2}-\d{2}$/.test(i.fim)) return 'Informe o início e o fim do período.';
  if (i.fim < i.inicio) return 'O fim do período não pode ser antes do início.';
  return null;
}

/** Valor atual de uma meta pessoal: número >= 0 (aceita vírgula), até 1 bilhão. */
export function validarValorMeta(texto: string): string | null {
  const n = Number(texto.trim().replace(',', '.'));
  if (!texto.trim() || !Number.isFinite(n)) return 'Informe o valor atual como número.';
  if (n < 0) return 'O valor atual não pode ser negativo.';
  if (n > 1_000_000_000) return 'O valor é grande demais.';
  return null;
}

/** Lê o jsonb de update_goal_progress: {error} vira ErroDeRegra; sucesso devolve se a meta foi batida. */
export function lerProgressoAtualizado(retorno: unknown): { batida: boolean } {
  const r = (retorno && typeof retorno === 'object' ? retorno : {}) as { error?: unknown; achieved?: unknown };
  if (typeof r.error === 'string') throw new ErroDeRegra(r.error);
  return { batida: r.achieved === true };
}

const dia = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;

/** Início do período corrente (semana começa na segunda), em yyyy-MM-dd, para a RPC calcular o fim corretamente. */
export function inicioDoPeriodo(periodo: string, hoje: Date): string {
  const y = hoje.getFullYear(), m = hoje.getMonth();
  if (periodo === 'weekly') return dia(new Date(y, m, hoje.getDate() - ((hoje.getDay() + 6) % 7)));
  if (periodo === 'monthly') return dia(new Date(y, m, 1));
  if (periodo === 'quarterly') return dia(new Date(y, m - (m % 3), 1));
  if (periodo === 'yearly') return dia(new Date(y, 0, 1));
  return dia(hoje);
}

/** Percentual de 0 a 100 (alvo zero ou inválido = 0). */
export function percentual(atual: number | null, alvo: number | null): number {
  if (!alvo || alvo <= 0) return 0;
  return Math.min(100, Math.max(0, Math.round(((atual ?? 0) / alvo) * 100)));
}

export function useMetasPessoais() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['metas-pessoais', user?.id],
    enabled: !!user,
    queryFn: async () => {
      if (!user) return { pessoais: [], vendas: [] };
      const [p, v] = await Promise.all([
        supabase.from('user_goals').select('id, goal_type, target_value, current_value, period_type, period_start, period_end, is_achieved')
          .eq('user_id', user.id).order('period_end', { ascending: false }).limit(50),
        supabase.from('sales_goals').select('id, goal_type, target_value, current_value, period_start, period_end')
          .eq('user_id', user.id).order('period_end', { ascending: false }).limit(50),
      ]);
      if (p.error) throw p.error;
      if (v.error) throw v.error;
      return { pessoais: p.data ?? [], vendas: v.data ?? [] };
    },
  });
}

export function useMetasAcoes() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const refresh = () => { void qc.invalidateQueries({ queryKey: ['metas-pessoais'] }); };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[metas] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : `Não foi possível ${acao}.`);
  };

  const criarMeta = useMutation({
    mutationFn: async (i: MetaInput) => {
      if (!user) throw new ErroDeRegra('Faça login para criar metas.');
      const erro = validarMeta(i);
      if (erro) throw new ErroDeRegra(erro);
      // a RPC calcula o fim do período a partir do início informado
      const r = await supabase.rpc('create_user_goal', {
        p_user_id: user.id, p_goal_type: i.tipo, p_period_type: i.periodo, p_target_value: Number(i.alvo.replace(',', '.')),
        p_period_start: inicioDoPeriodo(i.periodo, new Date()),
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => { toast.success('Meta criada.'); refresh(); },
    onError: falha('criar a meta'),
  });

  const definirMetaVendas = useMutation({
    mutationFn: async (i: MetaVendasInput) => {
      if (!user) throw new ErroDeRegra('Faça login para definir metas.');
      const erro = validarMetaVendas(i);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('set_sales_goal', {
        p_user_id: user.id, p_goal_type: i.tipo, p_target_value: Number(i.alvo), p_period_start: i.inicio, p_period_end: i.fim,
      });
      if (r.error) throw new Error(r.error.message);
    },
    onSuccess: () => { toast.success('Meta de vendas definida.'); refresh(); },
    onError: falha('definir a meta de vendas'),
  });

  const atualizarValor = useMutation({
    mutationFn: async ({ metaId, valor }: { metaId: string; valor: string }) => {
      const erro = validarValorMeta(valor);
      if (erro) throw new ErroDeRegra(erro);
      const r = await supabase.rpc('update_goal_progress', { p_goal_id: metaId, p_new_value: Number(valor.trim().replace(',', '.')) });
      if (r.error) throw new Error(r.error.message);
      return lerProgressoAtualizado(r.data);
    },
    onSuccess: ({ batida }) => { toast.success(batida ? 'Valor atualizado: meta batida!' : 'Valor da meta atualizado.'); refresh(); },
    onError: falha('atualizar o valor da meta'),
  });

  return { criarMeta, definirMetaVendas, atualizarValor };
}
