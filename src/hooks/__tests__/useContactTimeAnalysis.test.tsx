import { describe, it, expect, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

const banco = vi.hoisted(() => ({
  linhas: {} as Record<string, unknown[]>,
  erro: null as { message: string } | null,
  intervalos: [] as string[],
}));

const USUARIO = { id: 'u1' };
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: USUARIO }) }));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (tabela: string) => {
      const consulta: Record<string, unknown> = {};
      for (const m of ['select', 'eq', 'in', 'order']) consulta[m] = () => consulta;
      consulta.range = (de: number, ate: number) => {
        banco.intervalos.push(`${tabela}:${de}-${ate}`);
        return Promise.resolve({ data: (banco.linhas[tabela] ?? []).slice(de, ate + 1), error: banco.erro });
      };
      return consulta;
    },
  },
}));

import { useContactTimeAnalysis } from '../useContactTimeAnalysis';

function envolver({ children }: { children: ReactNode }) {
  const cliente = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={cliente}>{children}</QueryClientProvider>;
}

const em = (dia: number, hora: number) => new Date(2026, 0, dia, hora).toISOString();

describe('useContactTimeAnalysis — calculado do histórico real', () => {
  beforeEach(() => {
    banco.linhas = {};
    banco.erro = null;
    banco.intervalos = [];
  });

  it('lê todas as páginas e ignora registros sintéticos', async () => {
    // 1001 mensagens: a resposta está na segunda página.
    banco.linhas.whatsapp_messages = [
      ...Array.from({ length: 1000 }, () => ({ timestamp: em(5, 10), from_me: true })),
      { timestamp: em(5, 11), from_me: false },
    ];
    banco.linhas.interactions = [
      { data_interacao: em(6, 8), direction: 'outbound', channel: 'whatsapp', source_system: 'phone_derived', duracao_segundos: null },
    ];

    const { result } = renderHook(() => useContactTimeAnalysis('c1'), { wrapper: envolver });
    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(banco.intervalos).toContain('whatsapp_messages:1000-1999');
    expect(result.current.bestTimes).toEqual([
      expect.objectContaining({ hourOfDay: 10, totalAttempts: 1, successRate: 100 }),
    ]);
  });

  it('conta ligação do registro rápido e não trata contato iniciado pelo cliente como tentativa', async () => {
    const base = { source_system: null, duracao_segundos: null, direction: 'outbound' };
    banco.linhas.interactions = [
      // Cliente procurou (formulário manual grava direction 'outbound'): não é tentativa nossa.
      { ...base, data_interacao: em(5, 9), channel: 'whatsapp', initiated_by: 'them' },
      { ...base, data_interacao: em(6, 14), channel: 'call', initiated_by: 'us', duracao_segundos: 4 },
      // Sem resposta: aparece no mapa, mas não como melhor horário.
      { ...base, data_interacao: em(7, 16), channel: 'email', initiated_by: 'us' },
    ];

    const { result } = renderHook(() => useContactTimeAnalysis('c1'), { wrapper: envolver });
    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.timeData.map(s => s.hour_of_day).sort((a, b) => a - b)).toEqual([14, 16]);
    expect(result.current.bestTimes).toEqual([expect.objectContaining({ hourOfDay: 14, successRate: 100 })]);
  });

  it('expõe o erro em vez de mostrar vazio', async () => {
    banco.erro = { message: 'falhou' };
    const { result } = renderHook(() => useContactTimeAnalysis('c1'), { wrapper: envolver });
    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.timeData).toEqual([]);
  });
});
