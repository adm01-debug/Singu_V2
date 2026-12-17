import { describe, it, expect, afterEach } from 'vitest';
import { act, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { KeyboardShortcutsDialogEnhanced } from '../KeyboardShortcutsDialogEnhanced';
import { atalhosDaPagina, registerShortcut, type ScopedShortcut } from '@/lib/keyboardShortcutRegistry';

const remover: Array<() => void> = [];
afterEach(() => { remover.splice(0).forEach((r) => r()); });

const atalho = (over: Partial<ScopedShortcut>): ScopedShortcut => ({
  id: 'x', scope: 'interacoes', keys: '1', description: 'Mostrar 10 por página', handler: () => {}, ...over,
});

describe('guia de atalhos (tecla ?)', () => {
  it('mostra a seção "Nesta página" com os atalhos que a página registrou', async () => {
    remover.push(registerShortcut(atalho({ id: 'a', shift: true })));
    render(<MemoryRouter><KeyboardShortcutsDialogEnhanced /></MemoryRouter>);
    act(() => { window.dispatchEvent(new CustomEvent('show-keyboard-shortcuts')); });
    expect(await screen.findByText('Nesta página')).toBeTruthy();
    expect(screen.getByText('Mostrar 10 por página')).toBeTruthy();
  });

  it('sem atalho registrado, não mostra a seção', async () => {
    render(<MemoryRouter><KeyboardShortcutsDialogEnhanced /></MemoryRouter>);
    act(() => { window.dispatchEvent(new CustomEvent('show-keyboard-shortcuts')); });
    expect(await screen.findByText('Atalhos de Teclado')).toBeTruthy();
    expect(screen.queryByText('Nesta página')).toBeNull();
  });

  it('atalhosDaPagina monta as teclas e tira repetidos', () => {
    const lista = atalhosDaPagina([atalho({ id: 'a', shift: true }), atalho({ id: 'b', shift: true }), atalho({ id: 'c', keys: 'j', ctrl: true, description: 'Próximo' })]);
    expect(lista).toEqual([
      { keys: ['Shift', '1'], description: 'Mostrar 10 por página' },
      { keys: ['Ctrl', 'J'], description: 'Próximo' },
    ]);
  });
});
