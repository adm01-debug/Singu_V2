/**
 * PD-2.3 / PD-10.4: parser de prefixos da busca global.
 *
 * O usuário escreve `@` para restringir a busca de um tipo de entidade e
 * recebe sugestões dos próprios prefixos enquanto digita. Sem prefixo, a busca
 * continua exatamente como antes (todos os tipos).
 */
export type SearchScope = 'all' | 'contacts' | 'companies' | 'interactions';

export interface ParsedSearchQuery {
  scope: SearchScope;
  /** Texto sem o prefixo — é o que vai para as RPCs de busca. */
  term: string;
  /** Prefixo reconhecido (`@` sozinho = lista de opções). */
  rawPrefix: string;
  /** Prefixo digitado que não corresponde a nenhuma entidade. */
  invalidPrefix?: string;
}

export interface SearchPrefixDefinition {
  token: string;
  scope: Exclude<SearchScope, 'all'>;
  label: string;
  hint: string;
}

export const SEARCH_PREFIXES: SearchPrefixDefinition[] = [
  { token: '@empresa', scope: 'companies', label: 'Empresas', hint: '@empresa acme' },
  { token: '@contato', scope: 'contacts', label: 'Contatos', hint: '@contato silva' },
  { token: '@interação', scope: 'interactions', label: 'Interações', hint: '@interação reunião' },
  { token: '@interacao', scope: 'interactions', label: 'Interações', hint: '@interacao reuniao' },
];

const ENTITY_SCOPE: Record<string, SearchScope> = { empresa: 'companies', contato: 'contacts', interacao: 'interactions', interação: 'interactions' };

function normalize(value: string): string {
  return value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
}

export function parseSearchQuery(input: string): ParsedSearchQuery {
  const trimmed = input.replace(/^\s+/, '');
  if (!trimmed.startsWith('@')) return { scope: 'all', term: input.trim(), rawPrefix: '' };

  const spaceIndex = trimmed.search(/\s/);
  const token = (spaceIndex === -1 ? trimmed : trimmed.slice(0, spaceIndex)).slice(1);
  const rest = spaceIndex === -1 ? '' : trimmed.slice(spaceIndex + 1).trim();
  const scope = ENTITY_SCOPE[normalize(token)];

  if (token.length === 0) {
    // `@` sozinho: nenhuma busca, apenas as opções de prefixo.
    return { scope: 'all', term: '', rawPrefix: '@' };
  }

  if (!scope) {
    if (spaceIndex === -1 && token.length > 0) {
      return { scope: 'all', term: rest, rawPrefix: `@${token}`, invalidPrefix: `@${token}` };
    }
    return { scope: 'all', term: trimmed.trim(), rawPrefix: '' };
  }
  return { scope, term: rest, rawPrefix: `@${token}` };
}

/** Sugestões de prefixo enquanto o usuário digita `@...`. */
export function suggestPrefixes(input: string): SearchPrefixDefinition[] {
  const trimmed = input.trimStart();
  if (!trimmed.startsWith('@') || /\s/.test(trimmed)) return [];
  const typed = normalize(trimmed.slice(1));
  return SEARCH_PREFIXES.filter(p => normalize(p.token.slice(1)).startsWith(typed));
}

/**
 * Sugestões de término durante a digitação, extraídas de dados já carregados
 * (recentes, favoritos, resultados) — nenhuma chamada de rede nova.
 */
export function suggestTerms(term: string, candidates: string[], limit = 5): string[] {
  const q = normalize(term);
  if (q.length < 2) return [];
  const seen = new Set<string>();
  const out: string[] = [];
  for (const candidate of candidates) {
    if (!candidate) continue;
    const key = normalize(candidate);
    if (!key.startsWith(q) && !key.includes(` ${q}`)) continue;
    if (seen.has(key)) continue;
    seen.add(key);
    out.push(candidate);
    if (out.length >= limit) break;
  }
  return out;
}