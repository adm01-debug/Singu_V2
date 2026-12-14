import { describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { useBestContactTime } from '../useBestContactTime';

const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/externalData', () => ({ callExternalRpc: (...a: unknown[]) => rpc(...a) }));

function wrapper({ children }: { children: ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

describe('useBestContactTime', () => {
  it('traduz as chaves reais da RPC para o contrato que as telas consomem', async () => {
    rpc.mockResolvedValue({
      data: {
        best_hour: 14,
        best_hour_label: 'tarde',
        best_day: 3,
        best_day_label: 'Quarta',
        positive_rate: 72.5,
        recommendation: 'Contatar preferencialmente às 14h',
      },
      error: null,
    });
    const { result } = renderHook(() => useBestContactTime('c1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toMatchObject({
      hour_of_day: 14,
      day_of_week: 3,
      success_rate: 72.5,
      best_day_label: 'Quarta',
      recommendation: 'Contatar preferencialmente às 14h',
    });
    expect(rpc).toHaveBeenCalledWith('get_best_contact_time', { p_contact_id: 'c1' });
  });

  it('devolve null quando a RPC vem vazia', async () => {
    rpc.mockResolvedValue({ data: null, error: null });
    const { result } = renderHook(() => useBestContactTime('c2'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toBeNull();
  });
});
