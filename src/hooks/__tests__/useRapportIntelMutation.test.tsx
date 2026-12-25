import { beforeEach, describe, expect, it, vi } from 'vitest';
import { act, renderHook } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { splitRapportUpdates, useRapportIntelMutation } from '../useRapportIntelMutation';
import { normalizeRapportIntel } from '../useRapportIntelView';

const mocks = vi.hoisted(() => ({
  update: vi.fn(),
  existing: [] as Array<{ id: string; trigger_word: string }>,
  insert: vi.fn(),
  del: vi.fn(),
  upd: vi.fn(),
  relatives: [] as Array<{ id: string; name: string; relationship_type: string }>,
  calls: [] as string[],
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));
vi.mock('../useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));
vi.mock('@/lib/externalData', () => ({
  updateExternalData: (...args: unknown[]) => mocks.update(...args),
  queryExternalData: vi.fn(),
}));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/integrations/supabase/client', () => {
  const chain = (result: () => unknown) => {
    const c: Record<string, unknown> = {};
    for (const m of ['select', 'eq', 'in']) c[m] = () => c;
    c.then = (res: (v: unknown) => unknown) => Promise.resolve(result()).then(res);
    return c;
  };
  return {
    supabase: {
      from: (table: string) => ({
        select: () => {
          mocks.calls.push(`select:${table}`);
          return chain(() => ({ data: table === 'contact_relatives' ? mocks.relatives : mocks.existing, error: null }));
        },
        insert: (rows: unknown) => { mocks.insert(table, rows); return Promise.resolve({ error: null }); },
        update: (patch: unknown) => ({
          eq: () => ({ eq: (_c: string, id: string) => { mocks.upd(table, patch, id); return Promise.resolve({ error: null }); } }),
        }),
        delete: () => ({
          eq: (col: string, val: string) => ({
            in: (c2: string, ids: string[]) => { mocks.del(table, col, val, c2, ids); return Promise.resolve({ error: null }); },
          }),
        }),
      }),
    },
  };
});

function wrapper({ children }: { children: ReactNode }) {
  const qc = new QueryClient({ defaultOptions: { mutations: { retry: false } } });
  return <QueryClientProvider client={qc}>{children}</QueryClientProvider>;
}

beforeEach(() => {
  vi.clearAllMocks();
  mocks.existing = [];
  mocks.relatives = [];
  mocks.calls = [];
  mocks.update.mockResolvedValue({ data: { id: 'contato-1' }, error: null });
});

describe('splitRapportUpdates', () => {
  it('tira positive_anchors do UPDATE de contacts e grava interesses em interests_array', () => {
    const { contactUpdates, anchors } = splitRapportUpdates({
      family_info: 'x', positive_anchors: [' Viagem ', 'Viagem', '', 'Pesca'], interests: ['vinho'],
    });
    expect(contactUpdates).not.toHaveProperty('positive_anchors');
    expect(contactUpdates).toMatchObject({ family_info: 'x', interests: ['vinho'], interests_array: ['vinho'] });
    expect(anchors).toEqual(['Viagem', 'Pesca']);
  });

  it('não mexe em âncoras quando o campo não veio', () => {
    expect(splitRapportUpdates({ birthday: null }).anchors).toBeNull();
  });

  it('descarta upcoming_events, derivado da view e inexistente em contacts', () => {
    // O card enviava a lista de eventos da Agenda; `contacts` não tem essa
    // coluna, então o PostgREST recusava o UPDATE inteiro e a edição de
    // rapport (aniversário, cônjuge, hobbies) falhava em produção.
    const { contactUpdates } = splitRapportUpdates({
      birthday: '1990-01-01', upcoming_events: ['Aniversário em 12/03'],
    });
    expect(contactUpdates).not.toHaveProperty('upcoming_events');
    expect(contactUpdates).toMatchObject({ birthday: '1990-01-01' });
  });
});

describe('normalizeRapportIntel', () => {
  it('converte os objetos da view em textos', () => {
    const row = normalizeRapportIntel({
      contact_id: 'c',
      positive_anchors: [{ trigger_word: 'Futebol', emotional_state: 'Entusiasmo', strength: 5 }, 'Pesca', { x: 1 }] as unknown as string[],
    });
    expect(row.positive_anchors).toEqual(['Futebol', 'Pesca']);
    expect(normalizeRapportIntel({ contact_id: 'c' }).positive_anchors).toEqual([]);
  });
});

describe('useRapportIntelMutation', () => {
  it('salva contacts sem coluna inexistente e sincroniza emotional_anchors', async () => {
    mocks.existing = [{ id: 'a1', trigger_word: 'Pesca' }, { id: 'a2', trigger_word: 'Antiga' }];
    const { result } = renderHook(() => useRapportIntelMutation('contato-1'), { wrapper });
    await act(async () => {
      await result.current.mutateAsync({ birthday: null, positive_anchors: ['Pesca', 'Viagem'], interests: ['vinho'] });
    });

    expect(mocks.update).toHaveBeenCalledWith('contacts', 'contato-1', {
      birthday: null, interests: ['vinho'], interests_array: ['vinho'],
    });
    expect(mocks.insert).toHaveBeenCalledWith('emotional_anchors', [expect.objectContaining({
      user_id: 'usuario-1', contact_id: 'contato-1', trigger_word: 'Viagem', anchor_type: 'positive',
    })]);
    expect(mocks.del).toHaveBeenCalledWith('emotional_anchors', 'user_id', 'usuario-1', 'id', ['a2']);
  });

  it('não toca em emotional_anchors se o UPDATE de contacts falhar', async () => {
    mocks.update.mockResolvedValue({ data: null, error: new Error('falhou') });
    const { result } = renderHook(() => useRapportIntelMutation('contato-1'), { wrapper });
    await act(async () => {
      await expect(result.current.mutateAsync({ positive_anchors: ['X'] })).rejects.toThrow('falhou');
    });
    expect(mocks.calls).toEqual([]);
    expect(mocks.insert).not.toHaveBeenCalled();
  });

  it('cônjuge e filhos do card vão para contact_relatives, sem gravar JSON em family_info', async () => {
    mocks.relatives = [
      { id: 'r1', name: 'Maria', relationship_type: 'conjuge' },
      { id: 'r2', name: 'Pedro', relationship_type: 'filho' },
      { id: 'r3', name: 'Lia', relationship_type: 'filha' },
    ];
    const { result } = renderHook(() => useRapportIntelMutation('contato-1'), { wrapper });
    await act(async () => {
      await result.current.mutateAsync({ family_info: JSON.stringify({ spouse: 'Maria Souza', children: ['Pedro', 'Ana'] }), birthday: null });
    });
    expect(mocks.update).toHaveBeenCalledWith('contacts', 'contato-1', { birthday: null });
    expect(mocks.upd).toHaveBeenCalledWith('contact_relatives', { name: 'Maria Souza' }, 'r1');
    expect(mocks.insert).toHaveBeenCalledWith('contact_relatives', [
      { name: 'Ana', relationship_type: 'filho', user_id: 'usuario-1', contact_id: 'contato-1' },
    ]);
    expect(mocks.del).toHaveBeenCalledWith('contact_relatives', 'user_id', 'usuario-1', 'id', ['r3']);
  });

  it('family_info em texto livre continua indo para contacts', async () => {
    const { result } = renderHook(() => useRapportIntelMutation('contato-1'), { wrapper });
    await act(async () => { await result.current.mutateAsync({ family_info: 'Casado, 2 filhos' }); });
    expect(mocks.update).toHaveBeenCalledWith('contacts', 'contato-1', { family_info: 'Casado, 2 filhos' });
    expect(mocks.calls).not.toContain('select:contact_relatives');
  });
});

