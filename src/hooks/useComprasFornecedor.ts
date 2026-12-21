import { useQuery } from '@tanstack/react-query';
import type { SupabaseClient } from '@supabase/supabase-js';
import { supabase } from '@/integrations/supabase/client';

/** Pagamento feito (Promo Finance) ou divergência no recebimento (Estoki) de uma compra. */
export interface EventoDaCompra {
  id: string;
  tipo: 'PAGAMENTO' | 'OCORRENCIA';
  ocorrido_em: string;
  valor: number | null;
  parcela_numero: number | null;
  quantidade: number | null;
  motivo: string | null;
}

/** Compra feita com o fornecedor: resumo da ordem de compra do Promo Supply (dono da compra). */
export interface CompraFornecedor {
  id: string;
  company_id: string;
  origem_compra_id: string;
  numero: string | null;
  emitida_em: string;
  previsao_chegada: string | null;
  valor_total: number | null;
  qtd_itens: number;
  pedidos_champions: string[];
  supplier_purchase_events: EventoDaCompra[];
}

export type SituacaoPagamento = 'pago' | 'parcial' | 'a_pagar' | 'sem_valor';

const somaPagamentos = (c: Pick<CompraFornecedor, 'supplier_purchase_events'>) =>
  c.supplier_purchase_events.filter((e) => e.tipo === 'PAGAMENTO').reduce((s, e) => s + (e.valor ?? 0), 0);

/** Quanto da compra já foi pago, pelo que o Finance avisou. */
export function situacaoDoPagamento(c: Pick<CompraFornecedor, 'valor_total' | 'supplier_purchase_events'>): SituacaoPagamento {
  if (c.valor_total == null || c.valor_total <= 0) return 'sem_valor';
  const pago = somaPagamentos(c);
  if (pago <= 0) return 'a_pagar';
  // 1 centavo de folga para arredondamento de parcela
  return pago + 0.01 >= c.valor_total ? 'pago' : 'parcial';
}

export interface ResumoFornecedor {
  totalCompras: number;
  valorComprado: number;
  valorPago: number;
  ultimaCompra: string | null;
  ocorrencias: number;
  /** % das compras que tiveram ao menos uma divergência no recebimento; null sem compra. */
  comprasComOcorrencia: number | null;
}

export function resumirFornecedor(compras: CompraFornecedor[]): ResumoFornecedor {
  const comOcorrencia = compras.filter((c) => c.supplier_purchase_events.some((e) => e.tipo === 'OCORRENCIA')).length;
  return {
    totalCompras: compras.length,
    valorComprado: compras.reduce((s, c) => s + (c.valor_total ?? 0), 0),
    valorPago: compras.reduce((s, c) => s + somaPagamentos(c), 0),
    ultimaCompra: compras.reduce<string | null>((m, c) => (!m || c.emitida_em > m ? c.emitida_em : m), null),
    ocorrencias: compras.reduce((s, c) => s + c.supplier_purchase_events.filter((e) => e.tipo === 'OCORRENCIA').length, 0),
    comprasComOcorrencia: compras.length ? Math.round((comOcorrencia / compras.length) * 100) : null,
  };
}

// As tabelas ainda não estão no types.ts gerado; a leitura respeita a RLS (gestão, compras, financeiro).
const banco = supabase as unknown as SupabaseClient;

/** Compras que fizemos com a empresa fornecedora, com pagamentos e ocorrências de cada uma. */
export function useComprasFornecedor(companyId?: string) {
  return useQuery({
    queryKey: ['compras-fornecedor', companyId],
    queryFn: async () => {
      const { data, error } = await banco.from('supplier_purchases')
        .select('id, company_id, origem_compra_id, numero, emitida_em, previsao_chegada, valor_total, qtd_itens, pedidos_champions, supplier_purchase_events(id, tipo, ocorrido_em, valor, parcela_numero, quantidade, motivo)')
        .eq('company_id', companyId ?? '')
        .order('emitida_em', { ascending: false }).limit(100);
      if (error) throw error;
      const compras = (data ?? []) as CompraFornecedor[];
      return { compras, resumo: resumirFornecedor(compras) };
    },
    enabled: !!companyId,
    staleTime: 2 * 60 * 1000,
  });
}
