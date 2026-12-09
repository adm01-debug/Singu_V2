import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { queryExternalData } from '@/lib/externalData';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { parseApiError } from '@/lib/errorMessages';
import { logger } from '@/lib/logger';
import { PARCEIRO_CONFIG, nomeDoParceiro, type TipoParceiro } from '@/hooks/useParceiros';
import {
  avaliadorPodeAvaliar,
  avaliadorPodeDecidir,
  lerRespostaRpc,
  validarAvaliacao,
  validarHomologacao,
  validarSuspensao,
  type AvaliacaoValidada,
  type AvaliadorUsuario,
  type EntradaAvaliacao,
  type EntradaHomologacao,
  type RespostaRpcParceiro,
} from '@/hooks/avaliacaoParceirosRegras';

export const AVALIACAO_PARCEIROS_PAGE_SIZE = 20;

const QUERY_KEY_BASE = ['avaliacao-parceiros'] as const;

/** Colunas que identificam o parceiro em cada view (o nome da coluna muda por tipo). */
const COLUNA_ID: Record<TipoParceiro, string> = {
  fornecedor: 'supplier_id',
  transportadora: 'carrier_id',
};

export interface ParceiroLinha {
  id: string;
  nome: string;
  cnpj: string | null;
  homologado: boolean;
  ultimoStatus: string | null;
  situacao: string | null;
  validade: string | null;
  diasParaVencer: number | null;
  motivoReprovacao: string | null;
}

interface LinhaControle {
  cnpj: string | null;
  homologado: boolean | null;
  ultimo_status: string | null;
  situacao: string | null;
  validade: string | null;
  dias_para_vencer: number | null;
  motivo_reprovacao: string | null;
  [coluna: string]: unknown;
}

function paraParceiroLinha(tipo: TipoParceiro, linha: LinhaControle): ParceiroLinha | null {
  const id = linha[COLUNA_ID[tipo]];
  if (typeof id !== 'string' || !id) return null;
  return {
    id,
    nome: nomeDoParceiro(tipo, linha),
    cnpj: linha.cnpj,
    homologado: linha.homologado === true,
    ultimoStatus: linha.ultimo_status,
    situacao: linha.situacao,
    validade: linha.validade,
    diasParaVencer: linha.dias_para_vencer,
    motivoReprovacao: linha.motivo_reprovacao,
  };
}

/** Escapa curingas do LIKE para o e-mail ser comparado literalmente. */
function escaparLike(valor: string): string {
  return valor.replace(/[\\%_]/g, (caractere) => `\\${caractere}`);
}

/**
 * O banco identifica o avaliador pelo `users.id` (inteiro, base sincronizada com o Bitrix),
 * não pelo uuid do login: a ligação é feita pelo e-mail.
 */
export function useAvaliadorAtual() {
  const { user } = useAuth();
  const email = user?.email?.trim().toLowerCase() ?? '';
  return useQuery({
    queryKey: [...QUERY_KEY_BASE, 'avaliador', email],
    enabled: email.length > 0,
    staleTime: 5 * 60_000,
    queryFn: async (): Promise<AvaliadorUsuario | null> => {
      const { data, error } = await supabase
        .from('users')
        .select('id, name, departamento, is_active')
        .ilike('email', escaparLike(email))
        .order('is_active', { ascending: false })
        .limit(1)
        .maybeSingle();
      if (error) throw error;
      return data;
    },
  });
}

export interface FiltrosParceiros {
  page: number;
  search: string;
  situacao: string;
}

export function useParceirosParaAvaliar(tipo: TipoParceiro, filtros: FiltrosParceiros) {
  const config = PARCEIRO_CONFIG[tipo];
  const from = filtros.page * AVALIACAO_PARCEIROS_PAGE_SIZE;
  const colunaNome = config.camposBusca[0];
  return useQuery({
    queryKey: [...QUERY_KEY_BASE, 'lista', tipo, filtros.page, filtros.search, filtros.situacao],
    queryFn: async () => {
      const termo = filtros.search.trim();
      const { data, count, error } = await queryExternalData<LinhaControle>({
        table: config.views.controle,
        select: `${COLUNA_ID[tipo]},${colunaNome},cnpj,homologado,ultimo_status,situacao,validade,dias_para_vencer,motivo_reprovacao`,
        search: termo ? { term: termo, columns: config.camposBusca, matchAllTerms: true } : undefined,
        filters: filtros.situacao === 'todas' ? undefined : [{ type: 'eq', column: 'situacao', value: filtros.situacao }],
        order: { column: colunaNome, ascending: true },
        range: { from, to: from + AVALIACAO_PARCEIROS_PAGE_SIZE - 1 },
        countMethod: 'exact',
        auditAccess: false,
      });
      if (error) throw error;
      const linhas = (data ?? [])
        .map((linha) => paraParceiroLinha(tipo, linha))
        .filter((linha): linha is ParceiroLinha => linha !== null);
      return { linhas, total: count ?? 0 };
    },
    placeholderData: keepPreviousData,
    staleTime: 60_000,
  });
}

/** Invalida a lista desta página e as views que a página /parceiros lê. */
function useInvalidarParceiros() {
  const queryClient = useQueryClient();
  return () => {
    for (const chave of ['avaliacao-parceiros', 'parceiro-resumo', 'parceiro-ranking', 'parceiro-fila', 'parceiro-controle']) {
      void queryClient.invalidateQueries({ queryKey: [chave] });
    }
  };
}

function mensagemDeErro(erro: unknown, fallback: string): string {
  return erro instanceof ErroDeRegra ? erro.message : parseApiError(erro, fallback);
}

function exigirAvaliador(avaliador: AvaliadorUsuario | null | undefined): AvaliadorUsuario {
  if (!avaliador) {
    throw new ErroDeRegra('Seu login não está vinculado a um usuário da equipe (cadastro de usuários). Fale com o administrador.');
  }
  return avaliador;
}

interface PayloadAvaliar {
  parceiroId: string;
  avaliador: AvaliadorUsuario | null | undefined;
  entrada: EntradaAvaliacao;
}

export function useAvaliarParceiro(tipo: TipoParceiro) {
  const invalidar = useInvalidarParceiros();
  return useMutation({
    mutationFn: async ({ parceiroId, avaliador, entrada }: PayloadAvaliar): Promise<{ resposta: RespostaRpcParceiro; avaliacao: AvaliacaoValidada }> => {
      const usuario = exigirAvaliador(avaliador);
      if (!avaliadorPodeAvaliar(usuario)) throw new ErroDeRegra('Seu usuário está inativo e não pode avaliar parceiros.');
      const avaliacao = validarAvaliacao(tipo, entrada);
      const { notas } = avaliacao;
      const comum = { p_avaliador_id: usuario.id, p_referencia: avaliacao.referencia, p_comentario: avaliacao.comentario };
      const resultado =
        tipo === 'fornecedor'
          ? await supabase.rpc('fn_avaliar_fornecedor', {
              ...comum,
              p_supplier_id: parceiroId,
              p_nota_preco: notas.preco,
              p_nota_prazo: notas.prazo,
              p_nota_qualidade: notas.qualidade,
              p_nota_entrega: notas.entrega,
            })
          : await supabase.rpc('fn_avaliar_carrier', {
              ...comum,
              p_carrier_id: parceiroId,
              p_nota_pontualidade: notas.pontualidade,
              p_nota_conservacao: notas.conservacao,
              p_nota_preco_frete: notas.preco_frete,
              p_nota_rastreamento: notas.rastreamento,
              p_nota_cobertura: notas.cobertura,
            });
      if (resultado.error) throw resultado.error;
      return { resposta: lerRespostaRpc(resultado.data), avaliacao };
    },
    onSuccess: ({ resposta, avaliacao }) => {
      invalidar();
      const score = typeof resposta.score_consolidado === 'number' ? ` Score consolidado: ${resposta.score_consolidado.toFixed(1)}.` : '';
      toast.success(`Avaliação registrada (nota ${avaliacao.notaGeral.toFixed(2)}).${score}`);
      if (resposta.warning) toast.warning(resposta.warning);
    },
    onError: (erro) => {
      logger.error('Falha ao avaliar parceiro', { tipo, erro });
      toast.error(mensagemDeErro(erro, 'Erro ao registrar a avaliação'));
    },
  });
}

interface PayloadHomologar {
  parceiroId: string;
  avaliador: AvaliadorUsuario | null | undefined;
  entrada: EntradaHomologacao;
}

export function useHomologarParceiro(tipo: TipoParceiro) {
  const invalidar = useInvalidarParceiros();
  return useMutation({
    mutationFn: async ({ parceiroId, avaliador, entrada }: PayloadHomologar) => {
      const usuario = exigirAvaliador(avaliador);
      if (!avaliadorPodeDecidir(tipo, usuario)) {
        throw new ErroDeRegra(`Só usuários ativos do departamento ${tipo === 'fornecedor' ? 'de Compras' : 'de Logística'} podem homologar.`);
      }
      const decisao = validarHomologacao(entrada);
      const comum = {
        p_avaliador_id: usuario.id,
        p_status: decisao.status,
        p_observacoes: decisao.observacoes,
        p_motivo_reprovacao: decisao.motivoReprovacao,
      };
      const resultado =
        tipo === 'fornecedor'
          ? await supabase.rpc('fn_homologar_fornecedor', { ...comum, p_supplier_id: parceiroId })
          : await supabase.rpc('fn_homologar_carrier', { ...comum, p_carrier_id: parceiroId });
      if (resultado.error) throw resultado.error;
      return { resposta: lerRespostaRpc(resultado.data), status: decisao.status };
    },
    onSuccess: ({ status }) => {
      invalidar();
      toast.success(`Homologação registrada: ${status.replace('_', ' ')}.`);
    },
    onError: (erro) => {
      logger.error('Falha ao homologar parceiro', { tipo, erro });
      toast.error(mensagemDeErro(erro, 'Erro ao registrar a homologação'));
    },
  });
}

interface PayloadSuspender {
  parceiroId: string;
  avaliador: AvaliadorUsuario | null | undefined;
  motivo: string;
}

export function useSuspenderParceiro(tipo: TipoParceiro) {
  const invalidar = useInvalidarParceiros();
  return useMutation({
    mutationFn: async ({ parceiroId, avaliador, motivo }: PayloadSuspender) => {
      const usuario = exigirAvaliador(avaliador);
      if (!avaliadorPodeDecidir(tipo, usuario)) {
        throw new ErroDeRegra(`Apenas ${tipo === 'fornecedor' ? 'Compras pode suspender fornecedor' : 'Logística pode suspender transportadora'}.`);
      }
      const motivoValido = validarSuspensao(motivo);
      const resultado =
        tipo === 'fornecedor'
          ? await supabase.rpc('fn_suspend_supplier', { p_supplier_id: parceiroId, p_avaliador_id: usuario.id, p_motivo: motivoValido })
          : await supabase.rpc('fn_suspend_carrier', { p_carrier_id: parceiroId, p_avaliador_id: usuario.id, p_motivo: motivoValido });
      if (resultado.error) throw resultado.error;
      return lerRespostaRpc(resultado.data);
    },
    onSuccess: () => {
      invalidar();
      toast.success('Parceiro suspenso. Um alerta crítico foi aberto para o time.');
    },
    onError: (erro) => {
      logger.error('Falha ao suspender parceiro', { tipo, erro });
      toast.error(mensagemDeErro(erro, 'Erro ao suspender o parceiro'));
    },
  });
}
