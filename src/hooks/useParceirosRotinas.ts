import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import {
  lerEstatisticas,
  lerRecalculoEmLote,
  lerResultadoBusca,
  mensagemRecalculoEmLote,
  montarArgsBusca,
  traduzirErroDeRecalculo,
  validarIdParceiro,
  type EstatisticasParceiro,
  type FiltrosBusca,
  type ResultadoBusca,
  type TipoParceiroRotina,
} from '@/hooks/parceirosRotinasRegras';

const mensagemDe = (e: unknown, padrao: string) => (e instanceof Error && e.message ? e.message : padrao);

/** Busca paginada (fn_buscar_fornecedores / fn_buscar_carriers). Respeita o RLS de quem consulta. */
export function useBuscaParceiros(tipo: TipoParceiroRotina, filtros: FiltrosBusca) {
  const { user } = useAuth();
  return useQuery<ResultadoBusca>({
    queryKey: ['parceiros-rotinas', 'busca', tipo, filtros],
    enabled: !!user,
    placeholderData: keepPreviousData,
    queryFn: async () => {
      const args = montarArgsBusca(filtros);
      const { data, error } = tipo === 'fornecedor'
        ? await supabase.rpc('fn_buscar_fornecedores', args)
        : await supabase.rpc('fn_buscar_carriers', args);
      if (error) throw error;
      return lerResultadoBusca(tipo, data);
    },
  });
}

/** Ficha completa: homologação, score por critério, últimas avaliações e histórico (fn_supplier_stats / fn_carrier_stats). */
export function useEstatisticasParceiro(tipo: TipoParceiroRotina, id: string | null) {
  const { user } = useAuth();
  return useQuery<EstatisticasParceiro>({
    queryKey: ['parceiros-rotinas', 'stats', tipo, id],
    enabled: !!user && !!id,
    queryFn: async () => {
      const erro = validarIdParceiro(id ?? '');
      if (erro) throw new ErroDeRegra(erro);
      const alvo = (id ?? '').trim();
      const { data, error } = tipo === 'fornecedor'
        ? await supabase.rpc('fn_supplier_stats', { p_supplier_id: alvo })
        : await supabase.rpc('fn_carrier_stats', { p_carrier_id: alvo });
      if (error) throw error;
      return lerEstatisticas(tipo, data);
    },
  });
}

/** Segmentos de qualificação ativos (filtro da busca). */
export function useSegmentosParceiro(tipo: TipoParceiroRotina) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['parceiros-rotinas', 'segmentos', tipo],
    enabled: !!user,
    staleTime: 5 * 60_000,
    queryFn: async () => {
      const { data, error } = tipo === 'fornecedor'
        ? await supabase.from('supplier_qualification_config').select('segment_code, name_pt, priority').eq('is_active', true).order('priority')
        : await supabase.from('carrier_qualification_config').select('segment_code, name_pt, priority').eq('is_active', true).order('priority');
      if (error) throw error;
      return (data ?? []).map((s) => ({ codigo: s.segment_code, nome: s.name_pt }));
    },
  });
}

function invalidarParceiros(qc: ReturnType<typeof useQueryClient>) {
  void qc.invalidateQueries({ queryKey: ['parceiros-rotinas'] });
  void qc.invalidateQueries({ queryKey: ['parceiro-ranking'] });
  void qc.invalidateQueries({ queryKey: ['parceiro-resumo'] });
}

/** Recalcula o score de todos os parceiros do tipo que já têm avaliação (fn_supplier_bulk_recalc / fn_carrier_bulk_recalc). */
export function useRecalcularEmLote(tipo: TipoParceiroRotina) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async () => {
      const t0 = performance.now();
      const { data, error } = tipo === 'fornecedor'
        ? await supabase.rpc('fn_supplier_bulk_recalc')
        : await supabase.rpc('fn_carrier_bulk_recalc');
      if (error) throw error;
      return { resultado: data, ms: Math.round(performance.now() - t0), resumo: lerRecalculoEmLote(data) };
    },
    onSuccess: ({ resumo }) => {
      toast.success(mensagemRecalculoEmLote(tipo, resumo.recalculados));
      invalidarParceiros(qc);
    },
    onError: (e) => {
      logger.error('[parceiros-rotinas] recálculo em lote falhou', e);
      toast.error(traduzirErroDeRecalculo(mensagemDe(e, '')));
    },
  });
}

/** Recalcula o score de um parceiro (fn_recalcular_supplier_score / fn_recalcular_carrier_score). Sem avaliações, a RPC não altera nada. */
export function useRecalcularScore(tipo: TipoParceiroRotina) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (id: string) => {
      const erro = validarIdParceiro(id);
      if (erro) throw new ErroDeRegra(erro);
      const alvo = id.trim();
      const { error } = tipo === 'fornecedor'
        ? await supabase.rpc('fn_recalcular_supplier_score', { p_supplier_id: alvo })
        : await supabase.rpc('fn_recalcular_carrier_score', { p_carrier_id: alvo });
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Score recalculado a partir das avaliações registradas.');
      invalidarParceiros(qc);
    },
    onError: (e) => {
      logger.error('[parceiros-rotinas] recálculo de score falhou', e);
      toast.error(traduzirErroDeRecalculo(mensagemDe(e, '')));
    },
  });
}
