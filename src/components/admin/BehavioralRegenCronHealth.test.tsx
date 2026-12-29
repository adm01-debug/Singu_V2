import { describe, it, expect, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { BehavioralRegenCronHealth } from './BehavioralRegenCronHealth';

const linha = (jobname: string, atrasoMin: number) => ({
  jobname,
  schedule: '* * * * *',
  active: true,
  last_run_at: new Date(Date.now() - atrasoMin * 60_000).toISOString(),
  last_status: 'succeeded',
  last_duration_ms: 10,
  runs_24h: 1,
  failures_24h: 0,
  success_rate_pct: 100,
});

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    rpc: vi.fn(async () => ({
      data: [
        linha('singu-edge-auto-regen-behavioral-profiles', 90),
        linha('singu-edge-process-behavioral-regen-queue', 90),
      ],
      error: null,
    })),
  },
}));

describe('BehavioralRegenCronHealth', () => {
  it('usa o atraso máximo de cada job: 90 min só é crítico para a fila', async () => {
    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <QueryClientProvider client={qc}>
        <BehavioralRegenCronHealth />
      </QueryClientProvider>,
    );
    const cartao = async (nome: string) => (await screen.findByText(nome)).closest('.rounded-md');
    expect((await cartao('singu-edge-process-behavioral-regen-queue'))?.className).toContain('border-destructive');
    expect((await cartao('singu-edge-auto-regen-behavioral-profiles'))?.className).not.toContain('border-destructive');
  });
});
