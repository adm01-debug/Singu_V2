import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import type { TablesUpdate } from '@/integrations/supabase/types';
import { paraEntrada, type EntradaLead, type LinhaDeEntrada } from '@/hooks/useFilaDeLeads';
import { logger } from '@/lib/logger';

/** Valores do enum lead_status no banco. */
export const STATUS_LEAD = [
  'novo', 'contatado', 'qualificando', 'qualificado', 'desqualificado', 'convertido',
] as const;
export type StatusLead = (typeof STATUS_LEAD)[number];

export const ROTULO_STATUS: Record<StatusLead, string> = {
  novo: 'Novo',
  contatado: 'Contatado',
  qualificando: 'Qualificando',
  qualificado: 'Qualificado',
  desqualificado: 'Desqualificado',
  convertido: 'Convertido',
};

/** Status que a tela pode aplicar; `convertido` depende de criar o negócio e fica fora. */
export const STATUS_APLICAVEIS: StatusLead[] = [
  'novo', 'contatado', 'qualificando', 'qualificado', 'desqualificado',
];

export const TAMANHO_PAGINA = 25;

export type FiltroLeads = {
  status: StatusLead | 'todos';
  busca: string;
  pagina: number;
  /** Só os que esperam distribuição, do mais antigo para o mais novo. */
  fila?: boolean;
};

export type LeadLinha = {
  id: string;
  codigo: string | null;
  status: StatusLead;
  empresaNome: string | null;
  empresaCnpj: string | null;
  contatoNome: string | null;
  contatoEmail: string | null;
  contatoTelefone: string | null;
  origem: string | null;
  etapa: string | null;
  temperatura: string | null;
  score: number | null;
  valorEstimado: number | null;
  companyId: string | null;
  contactId: string | null;
  criadoEm: string | null;
  ultimoContatoEm: string | null;
  motivoDesqualificacao: string | null;
  /** O gestor lê os leads de todos, mas só quem atende muda o status. */
  meu: boolean;
  nomeInformado: string | null;
  /** Quem recebeu do gestor um contato que não é dele não abre a ficha: vê só o comercial (lead_contato). */
  abreContato: boolean;
  entrada: EntradaLead | null;
};

type LinhaDaView = LinhaDeEntrada & {
  id: string | null;
  codigo: string | null;
  status: string | null;
  empresa_nome: string | null;
  empresa_cnpj: string | null;
  contato_nome: string | null;
  contato_email: string | null;
  contato_telefone: string | null;
  source_nome: string | null;
  stage_nome: string | null;
  company_nome: string | null;
  contact_nome_vinculado: string | null;
  temperatura: string | null;
  score: number | null;
  valor_estimado: number | null;
  company_id: string | null;
  contact_id: string | null;
  created_at: string | null;
  data_ultimo_contato: string | null;
  motivo_desqualificacao: string | null;
  created_by_id: string | null;
};

const COLUNAS = [
  'id', 'codigo', 'status', 'empresa_nome', 'empresa_cnpj', 'contato_nome', 'contato_email',
  'contato_telefone', 'source_nome', 'stage_nome', 'company_nome', 'contact_nome_vinculado',
  'temperatura', 'score', 'valor_estimado',
  'company_id', 'contact_id', 'created_at', 'data_ultimo_contato', 'motivo_desqualificacao', 'owner_id', 'created_by_id',
  'origem_sistema', 'lead_captado_id', 'vendedor_nome', 'na_fila_desde', 'motivo_fila', 'prazo_em', 'cidade',
  'aceita_contato', 'nao_contatar_id', 'nao_contatar_situacao', 'pendencias', 'divergencias',
].join(', ');

export const CHAVE_LEADS = 'leads-lista';

/** `or()` do PostgREST usa vírgula e parênteses como sintaxe: o termo vai sem eles. */
export function termoDeBusca(busca: string): string {
  return busca.trim().replace(/[,()*%]/g, ' ').replace(/\s+/g, ' ').trim();
}

export function nomeDoLead(lead: LeadLinha): string {
  return lead.contatoNome?.trim()
    || lead.empresaNome?.trim()
    || lead.contatoTelefone?.trim()
    || lead.codigo?.trim()
    || 'Lead sem identificação';
}

/** Primeiro texto não vazio: o nome do cadastro vinculado vence o que veio na captação. */
function primeiroTexto(...valores: (string | null)[]): string | null {
  for (const valor of valores) {
    const limpo = valor?.trim();
    if (limpo) return limpo;
  }
  return null;
}

function paraLinha(row: LinhaDaView, usuario: string | undefined): LeadLinha {
  return {
    id: row.id as string,
    codigo: row.codigo,
    status: (STATUS_LEAD as readonly string[]).includes(row.status ?? '')
      ? (row.status as StatusLead)
      : 'novo',
    empresaNome: primeiroTexto(row.company_nome, row.empresa_nome),
    empresaCnpj: row.empresa_cnpj,
    contatoNome: primeiroTexto(row.contact_nome_vinculado, row.contato_nome),
    contatoEmail: row.contato_email,
    contatoTelefone: row.contato_telefone,
    origem: row.source_nome,
    etapa: row.stage_nome,
    temperatura: row.temperatura,
    score: row.score,
    valorEstimado: row.valor_estimado,
    companyId: row.company_id,
    contactId: row.contact_id,
    criadoEm: row.created_at,
    ultimoContatoEm: row.data_ultimo_contato,
    motivoDesqualificacao: row.motivo_desqualificacao,
    meu: Boolean(usuario) && (row.owner_id === usuario || row.created_by_id === usuario),
    nomeInformado: primeiroTexto(row.contato_nome),
    abreContato: !row.lead_captado_id || row.contact_nome_vinculado !== null,
    entrada: paraEntrada(row),
  };
}

/**
 * Lista os leads do usuário direto de `vw_leads_full` (security_invoker: o RLS de
 * `leads` continua valendo), paginando no servidor. A view já traz origem, etapa e
 * pipeline resolvidos, então a tela não precisa de consulta extra por linha.
 */
export function useLeads(filtro: FiltroLeads) {
  const { user } = useAuth();
  const termo = termoDeBusca(filtro.busca);

  const consulta = useQuery({
    queryKey: [CHAVE_LEADS, user?.id, filtro.status, termo, filtro.pagina, filtro.fila ?? false],
    enabled: Boolean(user?.id),
    staleTime: 60_000,
    queryFn: async (): Promise<{ linhas: LeadLinha[]; total: number }> => {
      const inicio = filtro.pagina * TAMANHO_PAGINA;
      let query = supabase
        .from('vw_leads_full')
        .select(COLUNAS, { count: 'exact' })
        .is('deleted_at', null)
        .order(filtro.fila ? 'na_fila_desde' : 'created_at', { ascending: Boolean(filtro.fila) })
        .range(inicio, inicio + TAMANHO_PAGINA - 1);

      if (filtro.fila) query = query.not('na_fila_desde', 'is', null);
      if (filtro.status !== 'todos') query = query.eq('status', filtro.status);
      if (termo) {
        query = query.or(
          [
            `contato_nome.ilike.%${termo}%`,
            `contact_nome_vinculado.ilike.%${termo}%`,
            `empresa_nome.ilike.%${termo}%`,
            `company_nome.ilike.%${termo}%`,
            `contato_email.ilike.%${termo}%`,
            `contato_telefone.ilike.%${termo}%`,
            `codigo.ilike.%${termo}%`,
          ].join(','),
        );
      }

      const { data, error, count } = await query;
      if (error) throw error;
      const linhas = ((data ?? []) as unknown as LinhaDaView[])
        .filter((row) => Boolean(row.id))
        .map((row) => paraLinha(row, user?.id));
      return { linhas, total: count ?? linhas.length };
    },
  });

  const total = consulta.data?.total ?? 0;
  return {
    leads: consulta.data?.linhas ?? [],
    total,
    paginas: Math.max(1, Math.ceil(total / TAMANHO_PAGINA)),
    carregando: consulta.isLoading,
    atualizando: consulta.isFetching,
    erro: consulta.error,
    recarregar: () => void consulta.refetch(),
  };
}

type AtualizacaoDeStatus = {
  id: string;
  status: StatusLead;
  motivo?: string;
};

/**
 * Grava o novo status na tabela `leads` (a view é só leitura) e carimba a data
 * correspondente, para a ficha do lead não perder o histórico do funil.
 */
export function useAtualizarStatusLead() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: async ({ id, status, motivo }: AtualizacaoDeStatus): Promise<StatusLead> => {
      const agora = new Date().toISOString();
      const campos: TablesUpdate<'leads'> = { status, updated_at: agora };
      if (status === 'contatado') campos.data_ultimo_contato = agora;
      if (status === 'qualificando' || status === 'qualificado') campos.data_qualificacao = agora;
      if (status === 'desqualificado') campos.motivo_desqualificacao = motivo?.trim() || null;

      const { error } = await supabase.from('leads').update(campos).eq('id', id);
      if (error) throw error;
      return status;
    },
    onSuccess: (status) => {
      toast.success(`Lead marcado como ${ROTULO_STATUS[status].toLowerCase()}.`);
      void queryClient.invalidateQueries({ queryKey: [CHAVE_LEADS] });
    },
    onError: (erro) => {
      logger.error('Falha ao atualizar o status do lead', { erro });
      toast.error('Não foi possível atualizar o status do lead.');
    },
  });
}
