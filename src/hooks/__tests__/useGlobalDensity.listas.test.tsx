import { describe, expect, it, vi, beforeEach } from 'vitest';
import { act, renderHook } from '@testing-library/react';
import { useGlobalDensity } from '../useGlobalDensity';
import { useListDensity } from '@/contexts/DensityContext';

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));

describe('densidade global chega às listas', () => {
  beforeEach(() => {
    localStorage.clear();
    document.documentElement.classList.remove('density-compact');
  });

  it('alternar o toggle global muda a densidade lida pelas listas na mesma aba', () => {
    const { result } = renderHook(() => ({ global: useGlobalDensity(), lista: useListDensity() }));
    expect(result.current.lista).toBe('comfortable');

    act(() => result.current.global.toggle());
    expect(result.current.global.isCompact).toBe(true);
    expect(result.current.lista).toBe('compact');
    expect(localStorage.getItem('singu-table-density-u1')).toBe('compact');

    act(() => result.current.global.toggle());
    expect(result.current.lista).toBe('comfortable');
  });

  it('preferência compacta salva continua compacta ao recarregar', () => {
    localStorage.setItem('singu-global-density-v1-u1', 'compact');
    const { result } = renderHook(() => ({ global: useGlobalDensity(), lista: useListDensity() }));
    expect(result.current.global.isCompact).toBe(true);
    expect(result.current.lista).toBe('compact');
  });
});
