import { quotePostgrestValue } from './tenant-guard.ts';

const MAX_SEARCH_TERMS = 10;

export class SearchFilterInputError extends Error {}

/**
 * Coluna aceita pela busca sem acento: o filtro sai como
 * `public.immutable_unaccent(lower(coluna)) ILIKE ...` (FRON-052). A visao publica
 * em cima do banco externo nao e a tabela: so troca as colunas `_unaccent` pelo
 * nome real.
 */
const SUFIXO_UNACCENT = '_unaccent';

function predicates(term: string, columns: readonly string[], matchAllTerms: boolean): string[] {
  const normalized = term.trim().slice(0, 200);
  const terms = matchAllTerms ? normalized.split(/\s+/u) : [normalized];
  if (terms.length > MAX_SEARCH_TERMS) {
    throw new SearchFilterInputError('A busca composta aceita até 10 palavras.');
  }
  return terms.map(word => {
    const value = quotePostgrestValue(`%${word}%`);
    return columns.map(column => `${column}.ilike.${value}`).join(',');
  });
}

function combine(filters: string[]): string {
  const conjunction = filters.map(filter => 'or(' + filter + ')').join(',');
  return filters.length === 1 ? filters[0] : `and(${conjunction})`;
}

export function buildSearchFilter(term: string, columns: readonly string[], matchAllTerms = false): string {
  return combine(predicates(term, columns, matchAllTerms));
}

export function buildUnaccentSearchFilter(term: string, columns: readonly string[], matchAllTerms = false): string {
  return combine(predicates(term, columns.map(c => `${c}${SUFIXO_UNACCENT}`), matchAllTerms))
    .replaceAll(/(\w+)\.ilike\./gu, 'public.immutable_unaccent(lower($1)).ilike.');
}
