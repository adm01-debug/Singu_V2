import { useState, useEffect, useCallback } from 'react';

export function useGlobalSearch() {
  const [isOpen, setIsOpen] = useState(false);

  const openSearch = useCallback(() => setIsOpen(true), []);
  const closeSearch = useCallback(() => setIsOpen(false), []);
  const toggleSearch = useCallback(() => setIsOpen(prev => !prev), []);

  // Listen for keyboard shortcut ⌘K / Ctrl+K
  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      // Check for ⌘K (Mac) or Ctrl+K (Windows/Linux)
      if ((e.metaKey || e.ctrlKey) && e.key === 'k') {
        e.preventDefault();
        toggleSearch();
      }
    };

    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [toggleSearch]);

  // Atalhos globais que disparam estes eventos (useKeyboardShortcutsEnhanced)
  // antes nao tinham ouvinte: o atalho existia e nada acontecia.
  useEffect(() => {
    const abrir = () => setIsOpen(true);
    window.addEventListener('toggle-global-search', abrir);
    window.addEventListener('focus-search-input', abrir);
    return () => {
      window.removeEventListener('toggle-global-search', abrir);
      window.removeEventListener('focus-search-input', abrir);
    };
  }, []);

  return {
    isOpen,
    setIsOpen,
    openSearch,
    closeSearch,
    toggleSearch,
  };
}
