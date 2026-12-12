import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { SellerCoachingPanel } from './SellerCoachingPanel';

const estado = vi.hoisted(() => ({
  coaching: { data: undefined as unknown, isLoading: false, isError: false, refetch: vi.fn() },
  benchmark: { data: undefined as unknown, isLoading: false, isError: false, refetch: vi.fn() },
}));

vi.mock('@/hooks/useSellerCoaching', () => ({
  useCoachingSuggestions: () => estado.coaching,
  usePerformanceBenchmark: () => estado.benchmark,
}));

beforeEach(() => {
  estado.coaching = { data: [], isLoading: false, isError: false, refetch: vi.fn() };
  estado.benchmark = { data: undefined, isLoading: false, isError: false, refetch: vi.fn() };
});

describe('SellerCoachingPanel — estado de erro', () => {
  it('mostra alerta com nova tentativa quando o coaching falha', async () => {
    estado.coaching = { data: undefined, isLoading: false, isError: true, refetch: vi.fn() };
    render(<SellerCoachingPanel />);

    const alerta = screen.getByRole('alert');
    expect(alerta).toHaveTextContent('Não foi possível carregar as recomendações de coaching.');

    await userEvent.click(screen.getByRole('button', { name: /Tentar novamente/i }));
    expect(estado.coaching.refetch).toHaveBeenCalledTimes(1);
    expect(estado.benchmark.refetch).not.toHaveBeenCalled();
  });

  it('mostra alerta no comparativo sem esconder o coaching carregado', () => {
    estado.coaching = { data: [], isLoading: false, isError: false, refetch: vi.fn() };
    estado.benchmark = { data: undefined, isLoading: false, isError: true, refetch: vi.fn() };
    render(<SellerCoachingPanel />);

    expect(screen.getByRole('alert')).toHaveTextContent('Não foi possível carregar o comparativo com o time.');
    expect(screen.getByText('Sem recomendações no momento')).toBeInTheDocument();
  });
});
