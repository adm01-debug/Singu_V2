/**
 * Tira credenciais de uma URL antes de gravá-la em public.error_logs: o fragmento
 * inteiro (link de recuperação de senha), os parâmetros de autenticação e o token
 * que as páginas públicas carregam no caminho.
 */
const PARAMETROS_SENSIVEIS = new Set(['access_token', 'refresh_token', 'code', 'token', 'token_hash', 'apikey']);
const CAMINHO_COM_TOKEN = /\/(survey|dr|signature)\/[^/]+/i;

export function sanitizarUrl(url: string): string {
  const [semFragmento] = url.split('#', 1);
  const [base] = semFragmento.split('?', 1);
  const caminho = base.replace(CAMINHO_COM_TOKEN, '/$1/removido');
  const params = new URLSearchParams(semFragmento.slice(base.length));
  for (const chave of [...params.keys()]) {
    if (PARAMETROS_SENSIVEIS.has(chave.toLowerCase())) params.delete(chave);
  }
  const query = params.toString();
  return query ? `${caminho}?${query}` : caminho;
}
