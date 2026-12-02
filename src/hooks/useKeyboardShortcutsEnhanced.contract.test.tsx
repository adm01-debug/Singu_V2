import { renderHook } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';
import { useKeyboardShortcutsEnhanced } from './useKeyboardShortcutsEnhanced';

/**
 * Ctrl/⌘+B sozinho é o atalho do sidebar (SIDEBAR_KEYBOARD_SHORTCUT,
 * src/components/ui/sidebar/sidebar-context.tsx:11). Os dois ouvintes ficam em
 * `window`, então a mesma tecla disparava recolher-sidebar E abrir "Nova
 * empresa" ao mesmo tempo. Aqui fica travado que "Nova empresa" exige shift.
 */
const wrapper = ({ children }: { children: ReactNode }) => <MemoryRouter>{children}</MemoryRouter>;

function teclar(key: string, opcoes: { shift?: boolean } = {}) {
  window.dispatchEvent(
    new KeyboardEvent('keydown', { key, ctrlKey: true, shiftKey: !!opcoes.shift, bubbles: true, cancelable: true }),
  );
}

describe('Contrato dos atalhos de criação rápida', () => {
  afterEach(() => vi.restoreAllMocks());

  it('Ctrl+B não abre "Nova empresa" — essa tecla é do sidebar', () => {
    const ouvinte = vi.fn();
    window.addEventListener('quick-add-company', ouvinte);
    renderHook(() => useKeyboardShortcutsEnhanced(), { wrapper });
    teclar('b');
    window.removeEventListener('quick-add-company', ouvinte);
    expect(ouvinte).not.toHaveBeenCalled();
  });

  it('Ctrl+Shift+B abre "Nova empresa"', () => {
    const ouvinte = vi.fn();
    window.addEventListener('quick-add-company', ouvinte);
    renderHook(() => useKeyboardShortcutsEnhanced(), { wrapper });
    teclar('B', { shift: true });
    window.removeEventListener('quick-add-company', ouvinte);
    expect(ouvinte).toHaveBeenCalledTimes(1);
  });

  it('Ctrl+N e Ctrl+J seguem sem shift', () => {
    const contato = vi.fn();
    const interacao = vi.fn();
    window.addEventListener('quick-add-contact', contato);
    window.addEventListener('quick-add-interaction', interacao);
    renderHook(() => useKeyboardShortcutsEnhanced(), { wrapper });
    teclar('n');
    teclar('j');
    window.removeEventListener('quick-add-contact', contato);
    window.removeEventListener('quick-add-interaction', interacao);
    expect(contato).toHaveBeenCalledTimes(1);
    expect(interacao).toHaveBeenCalledTimes(1);
  });

  it('o atalho de "Nova empresa" aparece como ⇧ + B na lista de atalhos', () => {
    const { result } = renderHook(() => useKeyboardShortcutsEnhanced(), { wrapper });
    const empresa = result.current.shortcuts.find((s) => s.description === 'Nova empresa');
    expect(empresa).toBeDefined();
    expect(result.current.formatShortcut(empresa!)).toContain('⇧');
  });
});
