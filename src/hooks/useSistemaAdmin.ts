import { useMutation, useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { mensagemDaEdge } from '@/hooks/useCarteiraAdmin';
import { logger } from '@/lib/logger';
import type { EntidadeAutomacao, StatusWhatsapp } from '@/hooks/sistemaAdmin.regras';

export const PARCEIROS_VERIFICACAO = { transportadora: 'Transportadoras', fornecedor: 'Fornecedores' } as const;
export type ParceiroVerificacao = keyof typeof PARCEIROS_VERIFICACAO;
export const ETAPAS_VERIFICACAO = {
  completa: 'Rotina completa (verificações, painel e qualidade dos dados)',
  diaria: 'Verificação diária (homologações e scores)',
  homologacao: 'Só homologações vencidas ou a vencer',
  scores: 'Só alertas de score baixo ou destaque',
} as const;
export type EtapaVerificacao = keyof typeof ETAPAS_VERIFICACAO;
export const ehParceiroVerificacao = (v: string): v is ParceiroVerificacao => Object.prototype.hasOwnProperty.call(PARCEIROS_VERIFICACAO, v);
export const ehEtapaVerificacao = (v: string): v is EtapaVerificacao => Object.prototype.hasOwnProperty.call(ETAPAS_VERIFICACAO, v);

export type AcaoSistema =
  | { acao: 'verificar_sla' }
  | { acao: 'alertas_inatividade'; dias: number }
  | { acao: 'oportunidades_cross_sell'; limite: number }
  | { acao: 'oportunidades_upsell'; limite: number }
  | { acao: 'previsao_historica'; meses: number }
  | { acao: 'duplicatas_cnpj' }
  | { acao: 'normalizar_cnpj'; simular: boolean; confirmar?: boolean }
  | { acao: 'processar_acoes_agendadas'; lote: number }
  | { acao: 'limpar_notificacoes'; dias: number; confirmar: boolean }
  | { acao: 'limpar_auditoria'; dias: number; confirmar: boolean }
  | { acao: 'limpar_orfaos'; confirmar: boolean }
  | { acao: 'verificacao_parceiros'; parceiro: ParceiroVerificacao; etapa: EtapaVerificacao }
  | { acao: 'atualizar_status_whatsapp'; whatsapp_id: string; status: StatusWhatsapp }
  | { acao: 'executar_automacao'; regra_id: string; entidade_tipo: EntidadeAutomacao; entidade_id: string }
  | { acao: 'retencao_dados'; simular: boolean; confirmar?: boolean }
  | { acao: 'lgpd_exportar'; empresa_id: string }
  | { acao: 'lgpd_anonimizar'; empresa_id: string; motivo: string; confirmar: boolean }
  | { acao: 'ajustar_estoque'; produto_id: string; variacao: number; motivo: string };

export const PALAVRA_CONFIRMACAO = 'APAGAR';

/** Inteiro dentro de [min, max]; devolve a mensagem de erro ou null. */
export function validarInteiro(valor: string, rotulo: string, min: number, max: number): string | null {
  const n = Number(valor);
  if (valor.trim() === '' || !Number.isInteger(n)) return `"${rotulo}" precisa ser um número inteiro.`;
  if (n < min || n > max) return `"${rotulo}" vai de ${min} a ${max}.`;
  return null;
}

/** Limpezas que apagam dados exigem digitar a palavra de confirmação (maiúsculas ou minúsculas). */
export function confirmouLimpeza(digitado: string): boolean {
  return digitado.trim().toUpperCase() === PALAVRA_CONFIRMACAO;
}

export interface EstoqueInput { produtoId: string; variacao: string; motivo: string }

export function validarEstoque(i: EstoqueInput): string | null {
  if (!i.produtoId) return 'Escolha o produto.';
  const erro = validarInteiro(i.variacao, 'Variação', -100000, 100000);
  if (erro) return erro;
  if (Number(i.variacao) === 0) return 'A variação de estoque não pode ser zero.';
  if (i.motivo.trim().length < 5) return 'Explique o motivo do ajuste (ao menos 5 caracteres).';
  if (i.motivo.trim().length > 200) return 'O motivo pode ter no máximo 200 caracteres.';
  return null;
}

export function useExecutarRotina() {
  return useMutation({
    mutationFn: async (acao: AcaoSistema) => {
      const t0 = performance.now();
      const { data, error } = await supabase.functions.invoke<{ acao: string; resultado: unknown }>('sistema-admin', { body: acao });
      if (error) throw new Error(await mensagemDaEdge(error));
      return { resultado: data?.resultado ?? null, ms: Math.round(performance.now() - t0) };
    },
    onError: (e) => {
      logger.error('[sistema-admin] falha', e);
      toast.error(e instanceof Error ? e.message : 'Não foi possível executar a rotina.');
    },
  });
}

export function useProdutosEstoque(termo: string) {
  const { user } = useAuth();
  const q = termo.trim();
  return useQuery({
    queryKey: ['produtos-estoque', q],
    enabled: !!user && q.length >= 2,
    staleTime: 30_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('products').select('id, name, sku, stock_qty')
        .or(`name.ilike.%${q.replace(/[(),%*\\]/g, ' ')}%,sku.ilike.%${q.replace(/[(),%*\\]/g, ' ')}%`).limit(10);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** Regras de automação ativas (para escolher qual execução registrar). */
export function useRegrasAtivas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['regras-automacao-ativas'],
    enabled: !!user,
    staleTime: 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('automation_rules').select('id, name').eq('is_active', true).order('name').limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}
