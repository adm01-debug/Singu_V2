import { ErroDeRegra } from '@/lib/erroDeRegra';

/** Regras puras da tela de rotinas/estatísticas de fornecedores e transportadoras (espelham as RPCs fn_buscar_*, fn_*_stats e fn_recalcular_*). */

export type TipoParceiroRotina = 'fornecedor' | 'transportadora';

export const BUSCA_TAMANHO_PAGINA = 25;
export const BUSCA_LIMITE_MAXIMO = 100;
export const BUSCA_TERMO_MAX = 100;

export const UFS = [
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA',
  'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO',
] as const;

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const SEGMENTO_RE = /^[a-z0-9_]{1,40}$/;

export type FiltroHomologado = 'todos' | 'sim' | 'nao';

export interface FiltrosBusca {
  termo: string;
  homologado: FiltroHomologado;
  segmento: string;
  estado: string;
  pagina: number;
}

export const FILTROS_VAZIOS: FiltrosBusca = { termo: '', homologado: 'todos', segmento: '', estado: '', pagina: 0 };

export interface ArgsBusca {
  p_termo?: string;
  p_homologado?: boolean;
  p_segment_code?: string;
  p_estado?: string;
  p_limit: number;
  p_offset: number;
}

export function validarFiltrosBusca(f: FiltrosBusca): string | null {
  if (f.termo.trim().length > BUSCA_TERMO_MAX) return `A busca pode ter no máximo ${BUSCA_TERMO_MAX} caracteres.`;
  if (f.estado && !(UFS as readonly string[]).includes(f.estado)) return 'Escolha um estado (UF) válido.';
  if (f.segmento && !SEGMENTO_RE.test(f.segmento)) return 'Segmento inválido.';
  if (!Number.isInteger(f.pagina) || f.pagina < 0) return 'Página inválida.';
  return null;
}

/** Monta os argumentos da RPC: filtro vazio vira "não enviar" (a função trata NULL como "sem filtro"). */
export function montarArgsBusca(f: FiltrosBusca, tamanho: number = BUSCA_TAMANHO_PAGINA): ArgsBusca {
  const erro = validarFiltrosBusca(f);
  if (erro) throw new ErroDeRegra(erro);
  if (!Number.isInteger(tamanho) || tamanho < 1 || tamanho > BUSCA_LIMITE_MAXIMO) {
    throw new ErroDeRegra(`O tamanho da página vai de 1 a ${BUSCA_LIMITE_MAXIMO}.`);
  }
  const termo = f.termo.trim();
  return {
    ...(termo ? { p_termo: termo } : {}),
    ...(f.homologado !== 'todos' ? { p_homologado: f.homologado === 'sim' } : {}),
    ...(f.segmento ? { p_segment_code: f.segmento } : {}),
    ...(f.estado ? { p_estado: f.estado } : {}),
    p_limit: tamanho,
    p_offset: f.pagina * tamanho,
  };
}

export function validarIdParceiro(id: string): string | null {
  return UUID_RE.test(id.trim()) ? null : 'Identificador do parceiro inválido.';
}

export interface ParceiroEncontrado {
  id: string;
  nome: string;
  cnpj: string | null;
  homologado: boolean | null;
  scoreGeral: number | null;
  classificacao: string | null;
  segmento: string | null;
  tendencia: string | null;
  totalAvaliacoes: number | null;
  estado: string | null;
}

export interface ResultadoBusca {
  total: number;
  itens: ParceiroEncontrado[];
}

const ehObj = (v: unknown): v is Record<string, unknown> => v !== null && typeof v === 'object' && !Array.isArray(v);
const texto = (v: unknown): string | null => (typeof v === 'string' && v !== '' ? v : null);
const numero = (v: unknown): number | null => {
  if (typeof v === 'number' && Number.isFinite(v)) return v;
  if (typeof v === 'string' && v.trim() !== '' && Number.isFinite(Number(v))) return Number(v);
  return null;
};

/** Lê o JSON de fn_buscar_carriers / fn_buscar_fornecedores ({ total, results: [...] }). */
export function lerResultadoBusca(tipo: TipoParceiroRotina, dado: unknown): ResultadoBusca {
  if (!ehObj(dado)) throw new ErroDeRegra('Resposta inesperada da busca de parceiros.');
  const lista = Array.isArray(dado.results) ? dado.results : [];
  const chaveNome = tipo === 'fornecedor' ? 'fornecedor' : 'transportadora';
  const chaveId = tipo === 'fornecedor' ? 'supplier_id' : 'carrier_id';
  const itens: ParceiroEncontrado[] = [];
  for (const linha of lista) {
    if (!ehObj(linha)) continue;
    const id = texto(linha[chaveId]);
    if (!id) continue;
    itens.push({
      id,
      nome: texto(linha[chaveNome]) ?? 'Sem nome',
      cnpj: texto(linha.cnpj),
      homologado: typeof linha.homologado === 'boolean' ? linha.homologado : null,
      scoreGeral: numero(linha.score_geral),
      classificacao: texto(linha.classificacao),
      segmento: texto(linha.segment_code),
      tendencia: texto(linha.trend),
      totalAvaliacoes: numero(linha.total_avaliacoes),
      estado: texto(linha.estado),
    });
  }
  return { total: numero(dado.total) ?? itens.length, itens };
}

export function totalDePaginas(total: number, tamanho: number = BUSCA_TAMANHO_PAGINA): number {
  return Math.max(1, Math.ceil(Math.max(0, total) / tamanho));
}

export interface AvaliacaoRecente { data: string | null; referencia: string | null; nota: number | null; avaliador: string | null; comentario: string | null }
export interface PontoHistorico { data: string | null; score: number | null; mudanca: number | null; segmento: string | null; tendencia: string | null }

export interface EstatisticasParceiro {
  nome: string;
  cnpj: string | null;
  homologado: boolean | null;
  dataHomologacao: string | null;
  homologacao: { status: string | null; validade: string | null; diasRestantes: number | null; avaliador: string | null } | null;
  /** Notas por critério (0 a 100), na ordem em que a RPC devolve. */
  score: { geral: number | null; classificacao: string | null; tendencia: string | null; totalAvaliacoes: number | null; ultimaAvaliacao: string | null; criterios: { chave: string; valor: number | null }[] } | null;
  avaliacoes: AvaliacaoRecente[];
  historico: PontoHistorico[];
}

const CRITERIOS_SCORE: Record<TipoParceiroRotina, string[]> = {
  fornecedor: ['preco', 'prazo', 'qualidade', 'entrega'],
  transportadora: ['pontualidade', 'conservacao', 'preco_frete', 'rastreamento', 'cobertura'],
};

export const ROTULOS_CRITERIO: Record<string, string> = {
  preco: 'Preço', prazo: 'Prazo', qualidade: 'Qualidade', entrega: 'Entrega',
  pontualidade: 'Pontualidade', conservacao: 'Conservação da carga', preco_frete: 'Preço do frete', rastreamento: 'Rastreamento', cobertura: 'Cobertura',
};

/** Lê o JSON de fn_carrier_stats / fn_supplier_stats; a RPC devolve { success:false, error } quando o parceiro não existe. */
export function lerEstatisticas(tipo: TipoParceiroRotina, dado: unknown): EstatisticasParceiro {
  if (!ehObj(dado)) throw new ErroDeRegra('Resposta inesperada das estatísticas do parceiro.');
  if (dado.success === false) throw new ErroDeRegra(texto(dado.error) ?? 'Parceiro não encontrado.');
  const hom = ehObj(dado.homologacao) ? dado.homologacao : null;
  const sc = ehObj(dado.score) ? dado.score : null;
  const lista = (v: unknown) => (Array.isArray(v) ? v.filter(ehObj) : []);
  return {
    nome: texto(tipo === 'fornecedor' ? dado.fornecedor : dado.transportadora) ?? 'Sem nome',
    cnpj: texto(dado.cnpj),
    homologado: typeof dado.homologado === 'boolean' ? dado.homologado : null,
    dataHomologacao: texto(dado.data_homologacao),
    homologacao: hom ? { status: texto(hom.status), validade: texto(hom.validade), diasRestantes: numero(hom.dias_restantes), avaliador: texto(hom.avaliador) } : null,
    score: sc ? {
      geral: numero(sc.geral), classificacao: texto(sc.classificacao), tendencia: texto(sc.trend),
      totalAvaliacoes: numero(sc.total_avaliacoes), ultimaAvaliacao: texto(sc.ultima_avaliacao),
      criterios: CRITERIOS_SCORE[tipo].map((chave) => ({ chave, valor: numero(sc[chave]) })),
    } : null,
    avaliacoes: lista(dado.ultimas_avaliacoes).map((a) => ({ data: texto(a.data), referencia: texto(a.referencia), nota: numero(a.nota_geral), avaliador: texto(a.avaliador), comentario: texto(a.comentario) })),
    historico: lista(dado.historico_score).map((h) => ({ data: texto(h.data), score: numero(h.score), mudanca: numero(h.mudanca), segmento: texto(h.segmento), tendencia: texto(h.trend) })),
  };
}

/** Resultado de fn_*_bulk_recalc: { recalculated, executed_at }. */
export function lerRecalculoEmLote(dado: unknown): { recalculados: number; executadoEm: string | null } {
  if (!ehObj(dado)) throw new ErroDeRegra('Resposta inesperada do recálculo em lote.');
  const n = numero(dado.recalculated);
  if (n === null) throw new ErroDeRegra('O recálculo em lote não informou quantos parceiros foram processados.');
  return { recalculados: n, executadoEm: texto(dado.executed_at) };
}

export function mensagemRecalculoEmLote(tipo: TipoParceiroRotina, recalculados: number): string {
  const plural = tipo === 'fornecedor' ? ['fornecedor', 'fornecedores'] : ['transportadora', 'transportadoras'];
  if (recalculados === 0) return `Nenhum ${plural[0]} tem avaliações para recalcular.`;
  return `Score recalculado para ${recalculados.toLocaleString('pt-BR')} ${recalculados === 1 ? plural[0] : plural[1]}.`;
}

/** Erros de RLS (score só é gravado por dono da empresa ou admin com MFA) viram mensagem em português. */
export function traduzirErroDeRecalculo(mensagem: string): string {
  if (/row-level security|permission denied/i.test(mensagem)) {
    return 'Sem permissão para gravar o score. É preciso ser administrador com verificação em duas etapas (MFA) ativa.';
  }
  return mensagem || 'Não foi possível recalcular o score.';
}
