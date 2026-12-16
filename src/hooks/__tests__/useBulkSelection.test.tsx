import { act, renderHook } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { useBulkSelection } from '../useBulkSelection';

describe('useBulkSelection', () => {
  it('marca, desmarca e limpa ids', () => {
    const { result } = renderHook(() => useBulkSelection<string>());
    act(() => result.current.set('a', true));
    act(() => result.current.set('b', true));
    expect(result.current.ids).toEqual(['a', 'b']);
    expect(result.current.isSelected('a')).toBe(true);
    act(() => result.current.set('a', false));
    expect(result.current.ids).toEqual(['b']);
    act(() => result.current.clear());
    expect(result.current.count).toBe(0);
  });

  it('selectAll seleciona todos os visiveis e limpa quando todos ja estao marcados', () => {
    const { result } = renderHook(() => useBulkSelection<string>());
    act(() => result.current.selectAll(['a', 'b'], false));
    expect(result.current.ids.sort()).toEqual(['a', 'b']);
    act(() => result.current.selectAll(['a', 'b'], true));
    expect(result.current.count).toBe(0);
  });

  // Se a lista encolhe por filtro, `count` passa do numero de itens visiveis:
  // so o sinalizador explicito de "todos os visiveis marcados" pode limpar.
  it('selectAll com lista filtrada nao limpa selecao invisivel', () => {
    const { result } = renderHook(() => useBulkSelection<string>());
    act(() => result.current.selectAll(['a', 'b', 'c'], false));
    act(() => result.current.selectAll(['a', 'b'], false));
    expect(result.current.count).toBe(2);
    expect(result.current.isSelected('c')).toBe(false);
  });

  it('toggleMode limpa a selecao ao sair do modo', () => {
    const { result } = renderHook(() => useBulkSelection<string>());
    act(() => result.current.toggleMode());
    act(() => result.current.set('a', true));
    expect(result.current.selectionMode).toBe(true);
    act(() => result.current.toggleMode());
    expect(result.current.selectionMode).toBe(false);
    expect(result.current.count).toBe(0);
  });
});