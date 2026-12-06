/**
 * Falha de import dinamico depois de um deploy.
 *
 * A aba aberta guarda o mapa de rotas da versao antiga; o deploy troca os
 * arquivos com hash no nome. Ao navegar, o browser pede o chunk antigo, recebe
 * 404 e o React Lazy rejeita — a tela fica branca sob o ErrorBoundary.
 * Em producao isso respondeu por 1409 registros criticos em error_logs
 * ("Failed to fetch dynamically imported module: .../assets/js/<rota>-<hash>.js").
 *
 * Nao e bug de codigo: a correcao e recarregar a pagina uma vez para buscar o
 * mapa novo. A recarga e limitada a uma por sessao e por rota, para que um
 * arquivo que realmente nao existe nao gere laco de recarga.
 */

const PADROES = [
  /failed to fetch dynamically imported module/i,
  /error loading dynamically imported module/i,
  /loading chunk \S+ failed/i,
  /importing a module script failed/i,
  /failed to load module script/i,
];

const PREFIXO_FLAG = 'singu:recarga-chunk:';

export function ehErroDeChunk(error: unknown): boolean {
  const mensagem =
    error instanceof Error ? `${error.name}: ${error.message}` : String(error ?? '');
  return PADROES.some((padrao) => padrao.test(mensagem));
}

export function recarregarPagina(): void {
  window.location.reload();
}

/**
 * Recarrega uma unica vez por sessao para a rota atual.
 * Devolve true quando a recarga foi disparada.
 */
export function recarregarUmaVezPorChunk(chave = window.location.pathname): boolean {
  const flag = PREFIXO_FLAG + chave;
  // Recarregar com a navegacao ainda em curso aborta o carregamento atual
  // (no Firefox, NS_BINDING_ABORTED) em vez de resolver. Se a falha aconteceu
  // antes do load terminar, so mostramos o aviso e deixamos a recarga para o
  // usuario.
  if (document.readyState !== 'complete') return false;
  try {
    if (window.sessionStorage.getItem(flag)) return false;
    window.sessionStorage.setItem(flag, String(Date.now()));
  } catch {
    // Sem sessionStorage (modo restrito) nao da para garantir uma unica
    // recarga, entao nao recarrega: melhor mostrar o aviso ao usuario.
    return false;
  }
  recarregarPagina();
  return true;
}
