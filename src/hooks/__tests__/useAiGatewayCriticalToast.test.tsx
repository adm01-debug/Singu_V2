import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { useAiGatewayCriticalToast } from '../useAiGatewayCriticalToast';

const mocks = vi.hoisted(() => ({
  filtros: [] as unknown[][],
  linhas: [] as Record<string, unknown>[],
  toast: vi.fn(),
  admin: true,
  from: vi.fn(),
}));
vi.mock('sonner', () => ({ toast: { error: mocks.toast } }));
vi.mock('../useIsAdmin', () => ({ useIsAdmin: () => ({ isAdmin: mocks.admin }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from } }));

function consulta() {
  const q: Record<string, unknown> = {};
  for (const metodo of ['select', 'like', 'in', 'eq', 'is', 'gte', 'order']) {
    q[metodo] = (...args: unknown[]) => { mocks.filtros.push([metodo, ...args]); return q; };
  }
  q.limit = async () => ({ data: mocks.linhas, error: null });
  return q;
}

function montar() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return renderHook(() => useAiGatewayCriticalToast(), {
    wrapper: ({ children }: { children: ReactNode }) => <QueryClientProvider client={client}>{children}</QueryClientProvider>,
  });
}

beforeEach(() => {
  vi.clearAllMocks();
  mocks.filtros.length = 0;
  mocks.admin = true;
  mocks.from.mockImplementation(consulta);
  mocks.linhas = [
    { id: '1', alert_type: 'error_budget_100', severity: 'critical', message: 'Orçamento estourado', created_at: '' },
    { id: '2', alert_type: 'behavioral_regen_cron_stale', severity: 'critical', message: 'Cron parado', created_at: '' },
  ];
});

describe('useAiGatewayCriticalToast', () => {
  it('avisa qualquer alerta crítico não reconhecido, sem filtrar por tipo', async () => {
    montar();
    await waitFor(() => expect(mocks.toast).toHaveBeenCalledTimes(2));
    expect(mocks.filtros).toContainEqual(['eq', 'severity', 'critical']);
    expect(mocks.filtros).toContainEqual(['is', 'acknowledged_at', null]);
    expect(mocks.filtros.some(([, coluna]) => coluna === 'alert_type')).toBe(false);
    expect(mocks.toast.mock.calls[0]![0]).toBe('Orçamento estourado');
  });

  it('não consulta alertas para quem não é admin', () => {
    mocks.admin = false;
    montar();
    expect(mocks.from).not.toHaveBeenCalled();
  });
});
