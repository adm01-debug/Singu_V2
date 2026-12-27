import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { Database } from '@/integrations/supabase/types';

const m = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: m.rpc }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));

import { linhaDoMapaEmBrasilia, useActivityHeatmap } from '../useInteractionsRpc';

const wrapper = ({ children }: { children: ReactNode }) => (
  <QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}>{children}</QueryClientProvider>
);

describe('mapa de atividade', () => {
  beforeEach(() => m.rpc.mockReset());

  it('chama a função com os argumentos que ela tem, e lê os campos que ela devolve', async () => {
    m.rpc.mockResolvedValue({ data: [{ day_of_week: 1, hour_of_day: 12, interaction_count: 5 }], error: null });
    const { result } = renderHook(() => useActivityHeatmap(30), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    // O tipo gerado do banco recusa argumento que não existe, como o p_days de antes.
    const esperado: Database['public']['Functions']['get_activity_heatmap']['Args'] = { p_user_id: 'u1', p_weeks: 5 };
    expect(m.rpc).toHaveBeenCalledWith('get_activity_heatmap', esperado);
    expect(result.current.data).toEqual([{ day_of_week: 1, hour: 9, count: 5 }]);
  });

  it('passa do UTC para Brasília, virando o dia e a semana', () => {
    expect(linhaDoMapaEmBrasilia({ day_of_week: 7, hour_of_day: 1, interaction_count: 2 })).toEqual({ day_of_week: 6, hour: 22, count: 2 });
    expect(linhaDoMapaEmBrasilia({ day_of_week: 1, hour_of_day: 0, interaction_count: 1 })).toEqual({ day_of_week: 0, hour: 21, count: 1 });
  });
});
