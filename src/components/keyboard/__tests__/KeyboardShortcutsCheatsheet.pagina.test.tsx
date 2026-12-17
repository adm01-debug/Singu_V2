import { describe, expect, it, vi } from 'vitest';
import { act, render, screen, waitFor } from '@testing-library/react';
import { KeyboardShortcutsCheatsheet, atalhosDaPagina } from '../KeyboardShortcutsCheatsheet';
import { registerShortcut } from '@/lib/keyboardShortcutRegistry';

describe('cheatsheet — atalhos registrados pela página', () => {
  it('converte e remove duplicados do mesmo atalho', () => {
    const base = { scope: 'ficha360-filtros', keys: 'c', shift: true, description: 'Limpar filtros', handler: vi.fn() };
    expect(atalhosDaPagina([{ ...base, id: 'a' }, { ...base, id: 'b' }])).toEqual([
      { keys: ['Shift', 'C'], description: 'Limpar filtros', category: 'Nesta página' },
    ]);
  });

  it('mostra o atalho enquanto a página o mantém registrado e some quando ela sai', async () => {
    render(<KeyboardShortcutsCheatsheet open onOpenChange={() => {}} />);
    expect(screen.queryByText('Remover filtro de período')).toBeNull();

    let sair = () => {};
    act(() => {
      sair = registerShortcut({ id: 't1', scope: 'ficha360-filtros', keys: 'p', shift: true, description: 'Remover filtro de período', handler: vi.fn() });
    });
    expect(await screen.findByText('Remover filtro de período')).toBeTruthy();
    expect(screen.getByText('Nesta página')).toBeTruthy();

    act(() => sair());
    // A lista anima a saída dos itens; espera a animação terminar.
    await waitFor(() => expect(screen.queryByText('Remover filtro de período')).toBeNull());
  });
});
