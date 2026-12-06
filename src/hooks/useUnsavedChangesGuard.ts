import { useEffect } from 'react';

/**
 * Hook that warns users before navigating away when there are unsaved changes.
 * Cobre fechar aba (beforeunload). Aviso em navegação interna não é feito aqui:
 * um `confirm()` global em captura bloquearia também o "Cancelar" e o "Salvar" do
 * próprio modal (o clique sai primeiro da árvore React e é capturado antes).
 */
export function useUnsavedChangesGuard(hasUnsavedChanges: boolean, message?: string) {
  const defaultMessage = 'Você tem alterações não salvas. Deseja realmente sair?';
  const warningMessage = message || defaultMessage;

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

  return {
    isBlocked: false,
  };
}
