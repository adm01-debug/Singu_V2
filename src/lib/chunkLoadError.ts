/**
 * Falha de import dinamico depois de um deploy.
 *
 * A aba aberta guarda o mapa de rotas da versao antiga; o deploy troca os
 * arquivos com hash no nome. Ao navegar, o browser pede o chunk antigo, recebe
 * 404 e o React Lazy rejeita — a tela fica branca sob o ErrorBoundary.
 * Em producao isso respondeu por 1409 registros criticos em error_logs
 * ("Failed to fetch dynamically imported module: .../assets/js/<rota>-<hash>.js").
 *
 * Nao e bug de codigo: a correcao e recarregar a pagina para buscar o mapa novo.
 * A recarga e sempre do usuario, pelo botao do aviso "Nova versao disponivel".
 * Recarregar sozinho abortava a navegacao em curso (no Firefox,
 * NS_BINDING_ABORTED e NS_ERROR_FAILURE) e derrubava navegacoes seguintes.
 */

const PADROES = [
  /failed to fetch dynamically imported module/i,
  /error loading dynamically imported module/i,
  /loading chunk \S+ failed/i,
  /importing a module script failed/i,
  /failed to load module script/i,
];

export function ehErroDeChunk(error: unknown): boolean {
  const mensagem =
    error instanceof Error ? `${error.name}: ${error.message}` : String(error ?? '');
  return PADROES.some((padrao) => padrao.test(mensagem));
}

export function recarregarPagina(): void {
  window.location.reload();
}
