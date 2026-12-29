import { describe, it, expect, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import Observability from './Observability';

const chamadas = vi.hoisted(() => ({ is: [] as unknown[][], range: [] as number[][] }));

vi.mock('@/integrations/supabase/client', () => {
  const linhas = Array.from({ length: 1500 }, (_, i) => ({
    timestamp: new Date(Date.now() - i * 60_000).toISOString(),
    status: i < 1200 ? 'healthy' : 'unhealthy',
  }));
  const snapshots = {
    select: () => snapshots,
    is: (...args: unknown[]) => { chamadas.is.push(args); return snapshots; },
    gte: () => snapshots,
    order: () => snapshots,
    range: async (de: number, ate: number) => {
      chamadas.range.push([de, ate]);
      return { data: linhas.slice(de, ate + 1), error: null };
    },
  };
  const lentas = { select: () => lentas, order: () => lentas, limit: async () => ({ data: [], error: null }) };
  return {
    supabase: { from: (t: string) => (t === 'system_health_snapshots' ? snapshots : lentas) },
  };
});

// recharts usa ResizeObserver, ausente no jsdom
vi.stubGlobal('ResizeObserver', class { observe() {} unobserve() {} disconnect() {} });

describe('Observability', () => {
  it('deixa o heartbeat fora do cálculo e lê além das 1000 linhas', async () => {
    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <QueryClientProvider client={qc}>
        <Observability />
      </QueryClientProvider>,
    );
    expect(await screen.findByText('1200 de 1500 verificações')).toBeInTheDocument();
    expect(screen.getByText('80%')).toBeInTheDocument();
    expect(chamadas.is).toContainEqual(['components->>source', null]);
    expect(chamadas.range).toEqual([[0, 999], [1000, 1999]]);
  });
});
