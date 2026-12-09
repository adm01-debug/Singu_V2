import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';
import { parseApiError } from '@/lib/errorMessages';

export type PapelRodizio = 'sdr' | 'closer';
export const PAPEIS_RODIZIO: Record<PapelRodizio, string> = { sdr: 'SDR', closer: 'Closer' };

/** Motivo gravado no histórico de carteira; o padrão distingue a rotação manual da automática ("RODIZIO"). */
export const MOTIVO_PADRAO = 'RODIZIO_MANUAL';
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const MAX_INT4 = 2_147_483_647;

/* ─── Validações puras (espelham o banco e cobrem o que ele não valida) ─── */

/** O banco só procura o cliente: id inválido vira "Cliente não encontrado". Aqui avisamos antes. */
export function validarRotacao(customerId: string, papel: PapelRodizio, motivo: string): string | null {
  if (!UUID.test(customerId.trim())) return 'Escolha o cliente que será rotacionado.';
  if (papel === 'closer') {
    const m = motivo.trim();
    if (m.length < 3) return 'Informe o motivo da entrada (ao menos 3 caracteres).';
    if (m.length > 80) return 'O motivo pode ter no máximo 80 caracteres.';
  }
  return null;
}

/** Texto digitado vira filtro seguro para `or(...ilike...)`: tira vírgula, parênteses, curingas; mínimo 3 caracteres. */
export function normalizarBusca(termo: string): string {
  return termo.replace(/[,()%*_\\]/g, ' ').replace(/\s+/g, ' ').trim();
}

export function validarBusca(termo: string): string | null {
  return normalizarBusca(termo).length < 3 ? 'Digite ao menos 3 letras do nome ou do CNPJ.' : null;
}

/** ID do Bitrix: inteiro positivo que caiba em `integer` do Postgres. */
export function validarBitrixId(texto: string): string | null {
  const t = texto.trim();
  if (!t) return 'Informe o ID da empresa no Bitrix.';
  if (!/^\d+$/.test(t)) return 'O ID do Bitrix deve conter apenas números.';
  const n = Number(t);
  if (n < 1) return 'O ID do Bitrix deve ser maior que zero.';
  if (n > MAX_INT4) return 'ID do Bitrix grande demais.';
  return null;
}

/** Troca de vínculo existente exige confirmação explícita; repetir o mesmo ID não faz nada. */
export function validarVinculoBitrix(empresaId: string, texto: string, atual: number | null, confirmouTroca: boolean): string | null {
  if (!UUID.test(empresaId.trim())) return 'Escolha a empresa.';
  const erro = validarBitrixId(texto);
  if (erro) return erro;
  if (atual !== null && atual === Number(texto.trim())) return 'A empresa já está vinculada a esse ID do Bitrix.';
  if (atual !== null && !confirmouTroca) return 'A empresa já tem outro ID do Bitrix. Marque a confirmação para trocar.';
  return null;
}

/** Postgres → mensagem clara (a RPC falha com 42501 se a empresa não é do usuário e 23505 se o ID já existe). */
export function mensagemBitrix(e: unknown): string {
  const code = typeof e === 'object' && e !== null && 'code' in e ? String((e as { code: unknown }).code) : '';
  if (code === '23505') return 'Esse ID do Bitrix já está vinculado a outra empresa.';
  if (code === '42501') return 'Você só pode vincular empresas da sua própria carteira.';
  return parseApiError(e, 'Não foi possível vincular a empresa ao Bitrix.');
}

/* ─── Estado de rotação e avisos (regras do motor, conferidas no cliente) ─── */

export interface EstadoRotacao {
  segmento: string;
  pool_frio: boolean;
  ciclo_sdr: number;
  ciclo_closer: number;
  proxima_rotacao_sdr: string | null;
  proxima_rotacao_closer: string | null;
  bloqueado_ate: string | null;
  sdrs_visitados: number[];
  closers_visitados: number[];
}

const SEGMENTOS_ROTACIONAVEIS = ['NAO_ATIVADO', 'INATIVO'];

/**
 * O motor automático só rotaciona clientes NAO_ATIVADO/INATIVO, fora do pool frio, com a data de
 * rotação vencida e sem proteção/bloqueio. A RPC manual não confere nada disso, então mostramos
 * o que seria barrado. `hoje` no formato AAAA-MM-DD.
 */
export function avaliarAvisosRotacao(estado: EstadoRotacao | null, papel: PapelRodizio, hoje: string): string[] {
  if (!estado) return ['Cliente sem estado de rodízio: ele será criado na primeira rotação.'];
  const avisos: string[] = [];
  if (estado.pool_frio) avisos.push('Cliente está no pool frio; a rotação deve ser ignorada pelo banco.');
  if (!SEGMENTOS_ROTACIONAVEIS.includes(estado.segmento)) avisos.push(`Segmento "${estado.segmento}": o rodízio automático só gira clientes não ativados ou inativos.`);
  if (estado.bloqueado_ate && estado.bloqueado_ate >= hoje) avisos.push('Cliente tem bloqueio de rodízio vigente.');
  const proxima = papel === 'sdr' ? estado.proxima_rotacao_sdr : estado.proxima_rotacao_closer;
  if (proxima && proxima > hoje) avisos.push('Ainda não venceu o ciclo deste cliente: será uma rotação antecipada.');
  return avisos;
}

/** Aviso fixo: a proteção da carteira não está nos tipos do front, então não é conferida aqui. */
export const AVISO_PROTECAO = 'Empresas protegidas pelo vendedor também são movidas por esta ação: confira a proteção antes de confirmar.';

/* ─── Resposta da RPC (o banco devolve status em JSON, não lança erro) ─── */

const RespostaRotacaoSchema = z.object({
  status: z.enum(['success', 'skip', 'error']),
  message: z.string().optional(),
  customer_id: z.string().optional(),
  anterior_id: z.number().nullable().optional(),
  novo_id: z.number().nullable().optional(),
  novo_nome: z.string().nullable().optional(),
});
export type RespostaRotacao = z.infer<typeof RespostaRotacaoSchema>;

export function interpretarRotacao(bruto: unknown, papel: PapelRodizio): { tipo: 'sucesso' | 'aviso' | 'erro'; mensagem: string; resposta: RespostaRotacao } {
  const r = RespostaRotacaoSchema.parse(bruto);
  const rotulo = PAPEIS_RODIZIO[papel];
  if (r.status === 'success') {
    const destino = r.novo_nome ?? (r.novo_id != null ? `vendedor ${r.novo_id}` : 'novo responsável');
    return { tipo: 'sucesso', mensagem: `Cliente passou para ${destino} (${rotulo}).`, resposta: r };
  }
  if (r.status === 'skip') return { tipo: 'aviso', mensagem: r.message ?? `Nenhum ${rotulo} elegível: nada foi alterado.`, resposta: r };
  return { tipo: 'erro', mensagem: r.message ?? 'O banco recusou a rotação.', resposta: r };
}

/* ─── Busca de clientes ─── */

export interface ClienteRodizio {
  customerId: string;
  companyId: string;
  nome: string;
  cnpj: string | null;
  vendedorId: number | null;
  vendedorNome: string | null;
  sdrId: number | null;
  sdrNome: string | null;
}

export interface EmpresaBusca {
  id: string;
  nome: string;
  cnpj: string | null;
  bitrixId: number | null;
}

const COLUNAS_EMPRESA = 'id, nome_crm, nome_fantasia, razao_social, cnpj, bitrix_company_id';

/** Busca empresas por nome ou CNPJ (consulta só roda com 3+ letras). */
export function useBuscarEmpresas(termo: string) {
  const { user } = useAuth();
  const limpo = normalizarBusca(termo);
  return useQuery({
    queryKey: ['rodizio-acoes-empresas', user?.id, limpo],
    enabled: !!user && !validarBusca(termo),
    staleTime: 30_000,
    queryFn: async (): Promise<EmpresaBusca[]> => {
      const { data, error } = await supabase.from('companies').select(COLUNAS_EMPRESA).is('deleted_at', null)
        .or(`nome_crm.ilike.%${limpo}%,nome_fantasia.ilike.%${limpo}%,razao_social.ilike.%${limpo}%,cnpj.ilike.%${limpo}%`)
        .order('nome_crm').limit(20);
      if (error) { logger.error('[rodizio-acoes] falha ao buscar empresas', error); throw error; }
      return (data ?? []).map((c) => ({ id: c.id, nome: c.nome_crm || c.nome_fantasia || c.razao_social || 'Empresa sem nome', cnpj: c.cnpj, bitrixId: c.bitrix_company_id }));
    },
  });
}

/** Clientes (carteira) das empresas encontradas, com responsável atual. */
export function useBuscarClientesRodizio(termo: string) {
  const { user } = useAuth();
  const empresas = useBuscarEmpresas(termo);
  const ids = (empresas.data ?? []).map((e) => e.id);
  const clientes = useQuery({
    queryKey: ['rodizio-acoes-clientes', user?.id, ids.join(',')],
    enabled: ids.length > 0,
    staleTime: 15_000,
    queryFn: async (): Promise<ClienteRodizio[]> => {
      const { data, error } = await supabase.from('customers')
        .select('id, company_id, vendedor_id, vendedor_nome, sdr_id, sdr_nome').in('company_id', ids).is('deleted_at', null).limit(50);
      if (error) { logger.error('[rodizio-acoes] falha ao buscar clientes', error); throw error; }
      const porId = new Map((empresas.data ?? []).map((e) => [e.id, e]));
      return (data ?? []).map((c) => ({
        customerId: c.id, companyId: c.company_id, nome: porId.get(c.company_id)?.nome ?? 'Empresa', cnpj: porId.get(c.company_id)?.cnpj ?? null,
        vendedorId: c.vendedor_id, vendedorNome: c.vendedor_nome, sdrId: c.sdr_id, sdrNome: c.sdr_nome,
      }));
    },
  });
  return {
    empresasEncontradas: empresas.data?.length ?? 0,
    clientes: clientes.data ?? [],
    isLoading: empresas.isLoading || (ids.length > 0 && clientes.isLoading),
    isError: empresas.isError || clientes.isError,
    refetch: () => { void empresas.refetch(); void clientes.refetch(); },
  };
}

export function useEstadoRotacao(customerId: string | null) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['rodizio-acoes-estado', user?.id, customerId],
    enabled: !!user && !!customerId,
    staleTime: 10_000,
    queryFn: async (): Promise<EstadoRotacao | null> => {
      const { data, error } = await supabase.from('customer_rotation_state')
        .select('segmento, pool_frio, ciclo_sdr, ciclo_closer, proxima_rotacao_sdr, proxima_rotacao_closer, bloqueado_ate, sdrs_visitados, closers_visitados')
        .eq('customer_id', customerId as string).maybeSingle();
      if (error) { logger.error('[rodizio-acoes] falha ao ler estado de rotação', error); throw error; }
      return data;
    },
  });
}

/* ─── Mutações ─── */

/** Rotaciona UM cliente para o próximo SDR/closer elegível (a escolha do destino é do banco). */
export function useRotacionarCliente() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ customerId, papel, motivo }: { customerId: string; papel: PapelRodizio; motivo: string }) => {
      const erro = validarRotacao(customerId, papel, motivo);
      if (erro) throw new ErroDeRegra(erro);
      const r = papel === 'sdr'
        ? await supabase.rpc('rodizio_sdr_rotacionar_cliente', { p_customer_id: customerId })
        : await supabase.rpc('rodizio_closer_rotacionar_cliente', { p_customer_id: customerId, p_motivo_entrada: motivo.trim() });
      if (r.error) throw r.error;
      return interpretarRotacao(r.data, papel);
    },
    onSuccess: (res) => {
      if (res.tipo === 'sucesso') toast.success(res.mensagem);
      else if (res.tipo === 'aviso') toast.info(res.mensagem);
      else toast.error(res.mensagem);
      for (const chave of ['rodizio-acoes-clientes', 'rodizio-acoes-estado', 'rodizio-equipe', 'rodizio-execucoes']) qc.invalidateQueries({ queryKey: [chave] });
    },
    onError: (e) => {
      logger.error('[rodizio-acoes] falha ao rotacionar cliente', e);
      toast.error(e instanceof ErroDeRegra ? e.message : parseApiError(e, 'Não foi possível rotacionar o cliente.'));
    },
  });
}

/**
 * Grava o ID do Bitrix na empresa. A RPC devolve o ID informado mesmo se a gravação for barrada
 * por permissão (UPDATE sem linha afetada), então relemos a empresa para confirmar.
 */
export function useVincularBitrix() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ empresaId, bitrixId, atual, confirmouTroca }: { empresaId: string; bitrixId: string; atual: number | null; confirmouTroca: boolean }) => {
      const erro = validarVinculoBitrix(empresaId, bitrixId, atual, confirmouTroca);
      if (erro) throw new ErroDeRegra(erro);
      const id = Number(bitrixId.trim());
      const r = await supabase.rpc('sync_bitrix_company', { p_company_id: empresaId, p_bitrix_id: id });
      if (r.error) throw r.error;
      const conf = await supabase.from('companies').select('bitrix_company_id').eq('id', empresaId).maybeSingle();
      if (conf.error) throw conf.error;
      if (conf.data?.bitrix_company_id !== id) throw new ErroDeRegra('O vínculo não foi gravado (sem permissão para alterar esta empresa).');
      return id;
    },
    onSuccess: (id) => {
      toast.success(`Empresa vinculada ao ID ${id} do Bitrix.`);
      qc.invalidateQueries({ queryKey: ['rodizio-acoes-empresas'] });
    },
    onError: (e) => {
      logger.error('[rodizio-acoes] falha ao vincular ao Bitrix', e);
      toast.error(e instanceof ErroDeRegra ? e.message : mensagemBitrix(e));
    },
  });
}

/* ─── Diagnóstico das funções do banco (somente leitura) ─── */

export interface ItemDiagnostico { categoria: string; item: string; status: string; detalhes: string }
export type SituacaoItem = 'ok' | 'atencao' | 'falha';

/** O banco devolve o veredito como texto ("✓ OK", "⚠ NORMALIZAR", "✗ FALTA"). */
export function classificarStatus(status: string): SituacaoItem {
  if (status.includes('✓')) return 'ok';
  if (status.includes('⚠')) return 'atencao';
  return 'falha';
}

export function resumirDiagnostico(itens: ItemDiagnostico[]): { total: number; ok: number; atencao: number; falha: number } {
  const r = { total: itens.length, ok: 0, atencao: 0, falha: 0 };
  for (const i of itens) r[classificarStatus(i.status)] += 1;
  return r;
}

/** Só roda quando o usuário pede (varre telefones e e-mails: pode demorar). */
export function useDiagnosticoFunctions() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['rodizio-acoes-diagnostico', user?.id],
    enabled: false,
    staleTime: 0,
    retry: false,
    queryFn: async (): Promise<ItemDiagnostico[]> => {
      const r = await supabase.rpc('validar_functions_implementacao');
      if (r.error) { logger.error('[rodizio-acoes] falha no diagnóstico de funções', r.error); throw r.error; }
      return r.data ?? [];
    },
  });
}
