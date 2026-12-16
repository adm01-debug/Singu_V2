import { useQuery } from '@tanstack/react-query';
import type { SupabaseClient } from '@supabase/supabase-js';
import { supabase } from '@/integrations/supabase/client';

/** Compra do cliente: resumo do pedido formalizado no Promo Champions (dono do pedido). */
export interface CompraCliente {
  id: string;
  company_id: string;
  contact_id: string | null;
  origem: string;
  origem_pedido_id: string;
  data_pedido: string;
  valor: number | null;
}

/** Orçamento enviado: resumo do orçamento do Promo Gifts (dono do orçamento). */
export interface OrcamentoCliente {
  id: string;
  company_id: string;
  contact_id: string | null;
  origem: string;
  origem_orcamento_id: string;
  numero: string | null;
  enviado_em: string;
  validade: string | null;
  valor_total: number | null;
  canais: string[];
  pedido_id: string | null;
  convertido_em: string | null;
}

export type SituacaoOrcamento = 'convertido' | 'aberto' | 'vencido';

/** Situação do orçamento para a tela: virou pedido, ainda vale ou passou da validade. */
export function situacaoDoOrcamento(o: Pick<OrcamentoCliente, 'pedido_id' | 'validade'>, hoje = new Date()): SituacaoOrcamento {
  if (o.pedido_id) return 'convertido';
  if (!o.validade) return 'aberto';
  const fim = new Date(`${o.validade}T23:59:59`);
  return fim < hoje ? 'vencido' : 'aberto';
}

export interface ResumoComercial {
  totalCompras: number;
  valorComprado: number;
  ultimaCompra: string | null;
  orcamentosEnviados: number;
  orcamentosAbertos: number;
  /** % dos orçamentos enviados que viraram pedido; null quando não há orçamento. */
  conversao: number | null;
}

export function resumirComercial(compras: CompraCliente[], orcamentos: OrcamentoCliente[], hoje = new Date()): ResumoComercial {
  const convertidos = orcamentos.filter((o) => situacaoDoOrcamento(o, hoje) === 'convertido').length;
  return {
    totalCompras: compras.length,
    valorComprado: compras.reduce((s, c) => s + (c.valor ?? 0), 0),
    ultimaCompra: compras.reduce<string | null>((m, c) => (!m || c.data_pedido > m ? c.data_pedido : m), null),
    orcamentosEnviados: orcamentos.length,
    orcamentosAbertos: orcamentos.filter((o) => situacaoDoOrcamento(o, hoje) === 'aberto').length,
    conversao: orcamentos.length ? Math.round((convertidos / orcamentos.length) * 100) : null,
  };
}

// As duas tabelas ainda não estão no types.ts gerado; a leitura respeita a RLS (carteira, gestor, admin).
const banco = supabase as unknown as SupabaseClient;

interface Filtro { companyId?: string; contactId?: string }

async function lerCompras({ companyId, contactId }: Filtro): Promise<CompraCliente[]> {
  let q = banco.from('customer_purchases')
    .select('id, company_id, contact_id, origem, origem_pedido_id, data_pedido, valor')
    .order('data_pedido', { ascending: false }).limit(100);
  q = contactId ? q.eq('contact_id', contactId) : q.eq('company_id', companyId ?? '');
  const { data, error } = await q;
  if (error) throw error;
  return (data ?? []) as CompraCliente[];
}

async function lerOrcamentos({ companyId, contactId }: Filtro): Promise<OrcamentoCliente[]> {
  let q = banco.from('customer_quotes')
    .select('id, company_id, contact_id, origem, origem_orcamento_id, numero, enviado_em, validade, valor_total, canais, pedido_id, convertido_em')
    .order('enviado_em', { ascending: false }).limit(100);
  q = contactId ? q.eq('contact_id', contactId) : q.eq('company_id', companyId ?? '');
  const { data, error } = await q;
  if (error) throw error;
  return (data ?? []) as OrcamentoCliente[];
}

/** Compras e orçamentos da empresa (companyId) ou de um contato específico (contactId). */
export function useComprasOrcamentos(filtro: Filtro) {
  const chave = filtro.contactId ?? filtro.companyId;
  return useQuery({
    queryKey: ['compras-orcamentos', filtro.contactId ? 'contato' : 'empresa', chave],
    queryFn: async () => {
      const [compras, orcamentos] = await Promise.all([lerCompras(filtro), lerOrcamentos(filtro)]);
      return { compras, orcamentos, resumo: resumirComercial(compras, orcamentos) };
    },
    enabled: !!chave,
    staleTime: 2 * 60 * 1000,
  });
}
