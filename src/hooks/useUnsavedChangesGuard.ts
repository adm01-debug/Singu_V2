import { useContext, useEffect } from 'react';
import { UNSAFE_NavigationContext, type Navigator } from 'react-router-dom';

/*
 * Navegação interna sem useBlocker (o app usa BrowserRouter): a interceptação é no
 * histórico, nunca no clique — "Cancelar" e "Salvar" do próprio modal não perguntam.
 * Links e navigate() passam por navigator.push/replace; voltar/avançar (e
 * navigate(-1)) chegam por popstate. Só pergunta quando o pathname muda: abas,
 * filtros e a entrada de histórico dos modais continuam livres.
 */

/** Mensagens dos guardas ativos; a interceptação é uma só para todos. */
const guardas: string[] = [];
let desinstalar: (() => void) | null = null;
let aoVoltar: ((event: PopStateEvent) => void) | null = null;

// O Chrome chama os listeners de popstate da window na ordem de registro (captura não
// passa na frente). Este precisa existir antes do BrowserRouter montar, para poder
// escondê-lo do evento: por isso é registrado na carga do módulo (ver AppProviders).
window.addEventListener('popstate', (event) => aoVoltar?.(event), true);

function lerPosicao(idxAnterior?: number) {
  const state = window.history.state as { idx?: unknown } | null;
  return {
    pathname: window.location.pathname,
    idx: typeof state?.idx === 'number' ? state.idx : idxAnterior,
  };
}

const confirmarSaida = () => window.confirm(guardas[guardas.length - 1]);

function interceptar(navigator: Navigator) {
  let atual = lerPosicao();
  let restaurando = false;
  const { push, replace } = navigator;

  const proteger = (original: Navigator['push']): Navigator['push'] => (to, state, opts) => {
    const caminho = typeof to === 'string' ? to : to.pathname || window.location.pathname;
    const destino = new URL(caminho, window.location.href).pathname;
    if (destino !== window.location.pathname && !confirmarSaida()) return;
    original(to, state, opts);
    atual = lerPosicao();
  };

  aoVoltar = (event) => {
    if (restaurando) {
      restaurando = false;
      event.stopImmediatePropagation();
      return;
    }
    const destino = lerPosicao(atual.idx);
    const delta = atual.idx !== undefined && destino.idx !== undefined ? atual.idx - destino.idx : 0;
    // delta 0: sem posição conhecida não há como desfazer, então não pergunta.
    if (destino.pathname === atual.pathname || delta === 0 || confirmarSaida()) {
      atual = destino;
      return;
    }
    event.stopImmediatePropagation();
    restaurando = true;
    window.history.go(delta);
  };

  navigator.push = proteger(push);
  navigator.replace = proteger(replace);

  return () => {
    navigator.push = push;
    navigator.replace = replace;
    aoVoltar = null;
  };
}

/**
 * Hook that warns users before navigating away when there are unsaved changes.
 * Cobre fechar/recarregar a aba (beforeunload) e a navegação interna (menu, links,
 * voltar do navegador).
 */
export function useUnsavedChangesGuard(hasUnsavedChanges: boolean, message?: string) {
  const defaultMessage = 'Você tem alterações não salvas. Deseja realmente sair?';
  const warningMessage = message || defaultMessage;
  // Contexto em vez de useNavigate: o hook não quebra fora de um Router.
  const navigator = useContext(UNSAFE_NavigationContext)?.navigator;

  // Handle browser/tab close
  useEffect(() => {
    if (!hasUnsavedChanges) return;

    const handleBeforeUnload = (e: BeforeUnloadEvent) => {
      e.preventDefault();
      e.returnValue = warningMessage;
      return warningMessage;
    };

    window.addEventListener('beforeunload', handleBeforeUnload);
    return () => window.removeEventListener('beforeunload', handleBeforeUnload);
  }, [hasUnsavedChanges, warningMessage]);

  // Navegação interna
  useEffect(() => {
    if (!hasUnsavedChanges || !navigator) return;

    guardas.push(warningMessage);
    desinstalar ??= interceptar(navigator);
    return () => {
      guardas.splice(guardas.lastIndexOf(warningMessage), 1);
      if (guardas.length === 0) {
        desinstalar?.();
        desinstalar = null;
      }
    };
  }, [hasUnsavedChanges, warningMessage, navigator]);

  return {
    isBlocked: false,
  };
}
