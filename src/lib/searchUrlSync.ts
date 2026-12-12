/**
 * FRON-109: espelha o termo da busca global em `?q=` para que a busca possa ser
 * compartilhada por link e volte ao recarregar. Sempre por substituição de URL
 * (replaceState), nunca empilhando histórico.
 */
export function withSearchTerm(url: string, term: string): string {
  const [pathPart, hashPart] = url.split('#');
  const [pathname, queryString = ''] = pathPart.split('?');
  const params = new URLSearchParams(queryString);
  const trimmed = term.trim();

  if (trimmed) params.set('q', trimmed);
  else params.delete('q');

  const nextQuery = params.toString();
  const nextUrl = nextQuery ? `${pathname}?${nextQuery}` : pathname;
  return hashPart ? `${nextUrl}#${hashPart}` : nextUrl;
}
