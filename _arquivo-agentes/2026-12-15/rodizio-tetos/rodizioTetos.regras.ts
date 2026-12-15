/** Regras dos tetos do rodízio (RODIZIO_MAX_POR_CLOSER_POR_ONDA / RODIZIO_MAX_POR_EXECUCAO) — funções puras. */

export const CHAVE_POR_CLOSER = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA';
export const CHAVE_POR_EXECUCAO = 'RODIZIO_MAX_POR_EXECUCAO';

export const TETO_MIN = 1;
export const TETO_MAX = 10000;

export interface TetoRodizio {
  chave: string;
  titulo: string;
  explicacao: string;
  valor: number | null;
  updatedAt: string | null;
}

export interface RespostaTeto { status?: unknown; code?: unknown; message?: unknown; chave?: unknown; valor?: unknown; valor_anterior?: unknown }

const ROTULOS: Record<string, { titulo: string; explicacao: string; padrao: number }> = {
  [CHAVE_POR_CLOSER]: {
    titulo: 'Teto por closer',
    explicacao: 'Quantos clientes novos cada closer recebe na mesma onda. Ao chegar no número, o closer sai da escolha e o cliente vai para o próximo.',
    padrao: 100,
  },
  [CHAVE_POR_EXECUCAO]: {
    titulo: 'Teto por execução',
    explicacao: 'Quantos clientes uma execução do rodízio automático pode rotacionar por vez. Vale para o tick do cron, lido a cada rodada.',
    padrao: 250,
  },
};

export function ehChaveDeTeto(chave: string): boolean {
  return Object.prototype.hasOwnProperty.call(ROTULOS, chave);
}

/** Lê o texto da configuração. Texto inválido vira o padrão da chave, nunca zero — zero travaria o rodízio. */
export function lerTeto(chave: string, valor: string | number | null | undefined): number | null {
  const padrao = ehChaveDeTeto(chave) ? ROTULOS[chave].padrao : null;
  if (valor === null || valor === undefined) return padrao;
  const n = typeof valor === 'number' ? valor : Number.parseInt(String(valor).trim(), 10);
  if (!Number.isFinite(n) || n <= 0) return padrao;
  return n;
}

/** true quando o número pode ser gravado. */
export function tetoValido(valor: number | null): boolean {
  return valor !== null && Number.isInteger(valor) && valor >= TETO_MIN && valor <= TETO_MAX;
}

export function montarTetos(linhas: Array<{ chave: string; valor: number | string | null; updated_at?: string | null }> | null | undefined): TetoRodizio[] {
  const porChave = new Map<string, { valor: number | string | null; updated_at?: string | null }>();
  for (const linha of linhas ?? []) porChave.set(linha.chave, linha);
  return Object.keys(ROTULOS).map(chave => {
    const linha = porChave.get(chave);
    return {
      chave,
      titulo: ROTULOS[chave].titulo,
      explicacao: ROTULOS[chave].explicacao,
      valor: lerTeto(chave, linha?.valor ?? null),
      updatedAt: linha?.updated_at ?? null,
    };
  });
}

/** Interpreta o jsonb de rodizio_teto_definir; erro de regra vira mensagem em português. */
export function interpretarRespostaTeto(resposta: unknown): { chave: string; valor: number; valorAnterior: number | null } {
  const r = (resposta && typeof resposta === 'object' ? resposta : {}) as RespostaTeto;
  if (r.status === 'success' && typeof r.valor === 'number' && typeof r.chave === 'string') {
    return {
      chave: r.chave,
      valor: r.valor,
      valorAnterior: typeof r.valor_anterior === 'string' ? lerTeto(r.chave, r.valor_anterior) : null,
    };
  }
  if (r.code === 'SEM_PERMISSAO') throw new Error('Só administrador, gestor, coordenador ou diretoria altera o teto do rodízio.');
  if (r.code === 'VALOR_INVALIDO') throw new Error(`O teto precisa ser um número inteiro entre ${TETO_MIN} e ${TETO_MAX}.`);
  if (r.code === 'CHAVE_INVALIDA' || r.code === 'CHAVE_AUSENTE') throw new Error('Teto desconhecido — atualize a página e tente de novo.');
  throw new Error(typeof r.message === 'string' && r.message ? r.message : 'Resposta inesperada do banco. Tente de novo.');
}

export function textoConfirmacaoTeto(titulo: string, anterior: number | null, novo: number): string {
  const de = anterior === null ? 'sem valor registrado' : String(anterior);
  return `Alterar "${titulo}" de ${de} para ${novo}. A mudança vale na próxima execução do rodízio e fica registrada no histórico.`;
}