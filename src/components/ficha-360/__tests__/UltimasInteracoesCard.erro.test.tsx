import { describe, it, expect, vi } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { UltimasInteracoesCard } from '@/components/ficha-360/UltimasInteracoesCard';

/**
 * CORE-001: quando a consulta da timeline falhava, o card recebia lista vazia
 * e mostrava "Sem interações recentes" — o usuário lia ausência de histórico
 * onde havia erro de consulta, e o score da ficha era calculado sobre isso.
 */
vi.mock('@/hooks/useFicha360Filters', () => ({
  useFicha360Filters: () => ({
    days: 30, channels: [], q: '', tags: [],
    setDays: vi.fn(), setChannels: vi.fn(), setQ: vi.fn(), setTags: vi.fn(),
    clear: vi.fn(), activeCount: 0, periods: [7, 30, 90],
  }),
}));

vi.mock('@/hooks/useInfiniteList', () => ({
  useInfiniteList: () => ({ visible: [], hasMore: false, sentinelRef: { current: null }, loadMore: vi.fn() }),
}));

vi.mock('@/hooks/useReportInfiniteScrollProgress', () => ({
  useReportInfiniteScrollProgress: vi.fn(),
}));

const montar = (props: Partial<React.ComponentProps<typeof UltimasInteracoesCard>> = {}) =>
  render(
    <MemoryRouter>
      <UltimasInteracoesCard interactions={[]} contactId="c-1" {...props} />
    </MemoryRouter>,
  );

describe('UltimasInteracoesCard — falha da timeline', () => {
  it('avisa do erro em vez de dizer que não há interações', () => {
    montar({ isError: true });

    expect(screen.getByText('Não foi possível carregar as interações deste contato.')).toBeInTheDocument();
    expect(screen.queryByText('Sem interações recentes')).not.toBeInTheDocument();
  });

  it('oferece nova tentativa', () => {
    const onRetry = vi.fn();
    montar({ isError: true, onRetry });

    fireEvent.click(screen.getByRole('button', { name: /Tentar/i }));
    expect(onRetry).toHaveBeenCalledTimes(1);
  });

  it('sem erro, segue mostrando o estado de vazio de sempre', () => {
    montar({ isError: false });

    expect(screen.getByText('Sem interações recentes')).toBeInTheDocument();
    expect(screen.queryByText('Não foi possível carregar as interações deste contato.')).not.toBeInTheDocument();
  });
});
