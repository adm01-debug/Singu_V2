import { useEffect } from 'react';

/**
 * Trata um atalho disparado por `useKeyboardShortcutsEnhanced`. Só marca o evento
 * como tratado (e assim bloqueia a ação nativa do navegador) quando `handler` não
 * devolve `false`. Com um diálogo aberto, o atalho é ignorado.
 */
export function useShortcutHandler(name: string, handler: () => unknown) {
  useEffect(() => {
    const tratar = (event: Event) => {
      if (document.querySelector('[role="dialog"], [role="alertdialog"]')) return;
      if (handler() !== false) event.preventDefault();
    };
    window.addEventListener(name, tratar);
    return () => window.removeEventListener(name, tratar);
  }, [name, handler]);
}
