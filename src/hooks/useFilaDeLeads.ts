import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { parseApiError } from '@/lib/errorMessages';
import { logger } from '@/lib/logger';

/** Por que o lead está na fila do gestor (lead_entradas.motivo_fila, migration 20261231220000). */
export const MOTIVO_FILA: Record<string, string> = {
  sem_vendedor: 'Sem vendedor na carteira',
  vendedor_sem_acesso: 'O vendedor da carteira não tem acesso ao sistema',
  cadastro_repetido: 'Os dados batem com mais de um cadastro',
  empresa_reprovada: 'Empresa reprovada pela inteligência comercial',
  parado_15_dias: 'Voltou para a fila: 15 dias sem ação do vendedor',
};

const CAMPO: Record<string, string> = {
  nome: 'nome', telefone: 'telefone', email: 'e-mail', empresa: 'empresa no cadastro', cadastro: 'conferir o cadastro', cnpj: 'CNPJ',
};

/** Como o lead entrou e em que passo da distribuição está. Lead antigo do Bitrix não tem. */
export type EntradaLead = {
  origemSistema: string;
  leadCaptadoId: string;
  semVendedor: boolean;
  vendedorNome: string | null;
  naFilaDesde: string | null;
  motivoFila: string | null;
  prazoEm: string | null;
  cidade: string | null;
  naoQuerMensagem: boolean;
  /** Pedido de não contatar ligado ao contato: `a_confirmar` espera uma pessoa. Nulo = não enxerga ou não pediu. */
  naoContatar: { id: string; situacao: string } | null;
  /** O que falta para o cadastro ficar completo. */
  pendencias: string[];
  /** O que a pessoa informou e não bate com o contato encontrado. */
  divergencias: string[];
};

export type LinhaDeEntrada = {
  owner_id: string | null;
  origem_sistema?: string | null;
  lead_captado_id?: string | null;
  vendedor_nome?: string | null;
  na_fila_desde?: string | null;
  motivo_fila?: string | null;
  prazo_em?: string | null;
  cidade?: string | null;
  aceita_contato?: boolean | null;
  nao_contatar_id?: string | null;
  nao_contatar_situacao?: string | null;
  pendencias?: string[] | null;
  divergencias?: string[] | null;
};

const rotulos = (campos: string[] | null | undefined) => (campos ?? []).map((c) => CAMPO[c] ?? c);

export function paraEntrada(row: LinhaDeEntrada): EntradaLead | null {
  if (!row.origem_sistema || !row.lead_captado_id) return null;
  return {
    origemSistema: row.origem_sistema,
    leadCaptadoId: row.lead_captado_id,
    semVendedor: row.owner_id === null,
    vendedorNome: row.vendedor_nome ?? null,
    naFilaDesde: row.na_fila_desde ?? null,
    motivoFila: row.motivo_fila ?? null,
    prazoEm: row.prazo_em ?? null,
    cidade: row.cidade ?? null,
    naoQuerMensagem: row.aceita_contato === false,
    naoContatar: row.nao_contatar_id && row.nao_contatar_situacao ? { id: row.nao_contatar_id, situacao: row.nao_contatar_situacao } : null,
    pendencias: rotulos(row.pendencias),
    divergencias: rotulos(row.divergencias),
  };
}

const SITE_PEDIDOS = 'https://promo-brindes-v1.vercel.app/admin/orcamentos?pedido=';

/** Itens, verba e prazo ficam no painel do site: o aviso não os traz, de propósito. */
export function linkDoPedido(entrada: EntradaLead): string | null {
  return entrada.origemSistema === 'site' ? SITE_PEDIDOS + encodeURIComponent(entrada.leadCaptadoId) : null;
}

/**
 * Quem cuida da fila: gestor comercial ou, enquanto não houver um, o administrador com segundo fator na sessão.
 * O banco confere de novo (fn_leads_cuida_da_fila).
 */
export function useGestorDeLeads(): { gestor: boolean; faltaSegundoFator: boolean } {
  const { user, session } = useAuth();
  const { data } = useQuery({
    queryKey: ['gestor-de-leads', user?.id, session?.access_token],
    enabled: Boolean(user?.id),
    staleTime: 5 * 60_000,
    queryFn: async () => {
      const tem = async (papel: 'manager' | 'admin') => {
        const { data: sim, error } = await supabase.rpc('has_role', { _user_id: user?.id ?? '', _role: papel });
        if (error) throw error;
        return Boolean(sim);
      };
      if (await tem('manager')) return { gestor: true, faltaSegundoFator: false };
      if (!(await tem('admin'))) return { gestor: false, faltaSegundoFator: false };
      const { data: fator, error } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
      if (error) throw error;
      const confirmado = fator.currentLevel === 'aal2';
      return { gestor: confirmado, faltaSegundoFator: !confirmado };
    },
  });
  return data ?? { gestor: false, faltaSegundoFator: false };
}

/** Nome, cargo, empresa e contato comercial do cadastro: é só o que o lead mostra a quem o recebeu. */
export function useContatoDoLead(leadId: string, ativo: boolean) {
  return useQuery({
    queryKey: ['lead-contato', leadId],
    enabled: ativo,
    staleTime: 5 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('lead_contato', { p_lead_id: leadId });
      if (error) throw error;
      return data?.[0] ?? null;
    },
  });
}

export function useVendedoresParaLead(ativo: boolean) {
  return useQuery({
    queryKey: ['lead-vendedores'],
    enabled: ativo,
    staleTime: 5 * 60_000,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('lead_vendedores');
      if (error) throw error;
      return data ?? [];
    },
  });
}

export type AcaoDaFila =
  | { tipo: 'distribuir'; leadId: string; vendedor: { id: string; nome: string } }
  | { tipo: 'triar'; leadId: string; destino: 'cliente' | 'fornecedor' | 'sem_qualidade'; motivo?: string };

export function useAcaoDaFila(chaveDosLeads: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (acao: AcaoDaFila) => {
      const { error } = acao.tipo === 'distribuir'
        ? await supabase.rpc('lead_distribuir', { p_lead_id: acao.leadId, p_vendedor: acao.vendedor.id })
        : await supabase.rpc('lead_triar', { p_lead_id: acao.leadId, p_destino: acao.destino, p_motivo: acao.motivo });
      if (error) throw error;
    },
    onSuccess: (_r, acao) => {
      if (acao.tipo === 'distribuir') toast.success(`Lead entregue a ${acao.vendedor.nome}.`);
      else if (acao.destino === 'cliente') toast.success('Lead de volta à fila.');
      else if (acao.destino === 'fornecedor') toast.success('Marcado como fornecedor: segue em Cadastro, Pendências.');
      else toast.success('Lead descartado, com o motivo registrado.');
      void queryClient.invalidateQueries({ queryKey: [chaveDosLeads] });
    },
    onError: (erro) => {
      logger.error('Falha na fila de leads', { erro });
      toast.error(parseApiError(erro));
    },
  });
}

/** Confirma ou descarta o pedido de não contatar de um contato que já existia. Autor e data ficam no banco. */
export function useDecidirNaoContatar(chaveDosLeads: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async ({ id, situacao }: { id: string; situacao: 'valendo' | 'nao_procede' }) => {
      const { data, error } = await supabase.from('contato_nao_contatar').update({ situacao }).eq('id', id).select('id');
      if (error) throw error;
      if (!data?.length) throw new Error('Você não pode decidir por este contato.');
      return situacao;
    },
    onSuccess: (situacao) => {
      toast.success(situacao === 'valendo' ? 'Marcado: não recebe mensagem comercial.' : 'Pedido descartado: o contato segue como estava.');
      void queryClient.invalidateQueries({ queryKey: [chaveDosLeads] });
    },
    onError: (erro) => toast.error(parseApiError(erro)),
  });
}

/** Dado que a pessoa corrigiu depois do pedido (lead_correcoes, migration 20270101130000). */
export type CorrecaoDeLead = { id: string; lead_id: string; campo: string; valor_novo: string };
const CHAVE_CORRECOES = 'leads-correcoes';

export const nomeDoCampo = (campo: string) => (campo === 'empresa' ? 'empresa' : CAMPO[campo] ?? campo);

/** Correções esperando uma pessoa, de todos os leads que a conta enxerga: são poucas, uma busca serve à lista toda. */
export function useCorrecoesDoLead(leadId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_CORRECOES, user?.id],
    enabled: Boolean(user),
    staleTime: 60_000,
    queryFn: async (): Promise<CorrecaoDeLead[]> => {
      const { data, error } = await supabase.from('lead_correcoes').select('id, lead_id, campo, valor_novo')
        .eq('situacao', 'a_confirmar').order('corrigido_em', { ascending: false }).limit(500);
      if (error) throw error;
      return data;
    },
    select: (todas) => todas.filter((c) => c.lead_id === leadId),
  });
}

export function useDecidirCorrecao(chaveDosLeads: string) {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async ({ id, situacao }: { id: string; situacao: 'confirmada' | 'recusada' }) => {
      const { data, error } = await supabase.from('lead_correcoes').update({ situacao }).eq('id', id).select('id');
      if (error) throw error;
      if (!data?.length) throw new Error('Só quem cuida deste contato confirma a correção.');
      return situacao;
    },
    onSuccess: (situacao) => toast.success(situacao === 'confirmada' ? 'Correção confirmada.' : 'Correção descartada: o cadastro segue como estava.'),
    onError: (erro) => toast.error(parseApiError(erro)),
    onSettled: () => {
      for (const chave of [CHAVE_CORRECOES, chaveDosLeads]) void queryClient.invalidateQueries({ queryKey: [chave] });
    },
  });
}
