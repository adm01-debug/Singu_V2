import { renderHook } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';
import { useKeyboardShortcutsEnhanced } from './useKeyboardShortcutsEnhanced';
import { useShortcutHandler } from './useShortcutHandler';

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

describe('Atalhos de lista não engolem a tecla quando ninguém trata', () => {
  function ctrlA(alvo: EventTarget = window) {
    const evento = new KeyboardEvent('keydown', { key: 'a', ctrlKey: true, bubbles: true, cancelable: true });
    alvo.dispatchEvent(evento);
    return evento;
  }

  it('sem lista na tela, Ctrl+A segue com o comportamento do navegador', () => {
    renderHook(() => useKeyboardShortcutsEnhanced(), { wrapper });
    expect(ctrlA().defaultPrevented).toBe(false);
  });

  it('com uma lista ouvindo, Ctrl+A seleciona os itens', () => {
    const selecionar = vi.fn();
    renderHook(() => { useKeyboardShortcutsEnhanced(); useShortcutHandler('select-all', selecionar); }, { wrapper });
    expect(ctrlA().defaultPrevented).toBe(true);
    expect(selecionar).toHaveBeenCalledTimes(1);
  });

  it('dentro de um campo de texto, Ctrl+A seleciona o texto', () => {
    const selecionar = vi.fn();
    renderHook(() => { useKeyboardShortcutsEnhanced(); useShortcutHandler('select-all', selecionar); }, { wrapper });
    const campo = document.body.appendChild(document.createElement('input'));
    expect(ctrlA(campo).defaultPrevented).toBe(false);
    expect(selecionar).not.toHaveBeenCalled();
    campo.remove();
  });

  it('quem devolve false não bloqueia a tecla', () => {
    renderHook(() => { useKeyboardShortcutsEnhanced(); useShortcutHandler('select-all', () => false); }, { wrapper });
    expect(ctrlA().defaultPrevented).toBe(false);
  });
});
