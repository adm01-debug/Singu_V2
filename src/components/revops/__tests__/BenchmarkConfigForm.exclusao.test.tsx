import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, within } from '@testing-library/react';

const estado = vi.hoisted(() => ({
  benchmarks: [] as Array<Record<string, unknown>>,
  mutate: vi.fn(),
}));

vi.mock('@/hooks/useRevOps', () => ({
  useRevOpsBenchmarks: () => ({ data: estado.benchmarks, isLoading: false }),
  useUpsertBenchmark: () => ({ mutate: vi.fn(), isPending: false }),
  useDeleteBenchmark: () => ({ mutate: estado.mutate, isPending: false }),
}));

import { BenchmarkConfigForm } from '../BenchmarkConfigForm';

describe('BenchmarkConfigForm — exclusão', () => {
  beforeEach(() => {
    estado.mutate.mockReset();
  });

  it('não mostra a lixeira para métrica sem benchmark salvo', () => {
    estado.benchmarks = [];
    render(<BenchmarkConfigForm />);

    expect(screen.queryAllByRole('button', { name: /Excluir benchmark/i })).toHaveLength(0);
  });

  it('exclui o benchmark salvo depois da confirmação', () => {
    estado.benchmarks = [{
      id: 'bench-1',
      user_id: 'u1',
      metric_key: 'win_rate',
      target_value: 35,
      warning_threshold: 90,
      critical_threshold: 75,
      description: null,
    }];
    render(<BenchmarkConfigForm />);

    const lixeiras = screen.getAllByRole('button', { name: /Excluir benchmark/i });
    expect(lixeiras).toHaveLength(1);

    fireEvent.click(lixeiras[0]);
    const dialogo = screen.getByRole('alertdialog');
    fireEvent.click(within(dialogo).getByRole('button', { name: 'Excluir' }));

    expect(estado.mutate).toHaveBeenCalledWith('bench-1', expect.anything());
  });
});
