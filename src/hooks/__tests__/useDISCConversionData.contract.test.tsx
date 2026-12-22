import { describe, it, expect, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';

const contatos = [
  // Perfil D: 2 oportunidades, 1 cliente (convertido), 1 prospect fora do funil.
  { id: 'd1', behavior: { discProfile: 'D' }, relationship_score: 80, relationship_stage: 'opportunity', created_at: '2026-01-01' },
  { id: 'd2', behavior: { discProfile: 'D' }, relationship_score: 90, relationship_stage: 'customer', created_at: '2026-01-01' },
  { id: 'd4', behavior: { discProfile: 'D' }, relationship_score: 70, relationship_stage: 'negotiation', created_at: '2026-01-01' },
  { id: 'd3', behavior: { discProfile: 'D' }, relationship_score: 10, relationship_stage: 'prospect', created_at: '2026-01-01' },
  // Perfil I: dois rotulos antigos (que o banco nunca grava) e dois reais.
  { id: 'i1', behavior: { discProfile: 'I' }, relationship_score: 50, relationship_stage: 'negociando', created_at: '2026-01-01' },
  { id: 'i2', behavior: { discProfile: 'I' }, relationship_score: 50, relationship_stage: 'fechado', created_at: '2026-01-01' },
  { id: 'i3', behavior: { discProfile: 'I' }, relationship_score: 60, relationship_stage: 'opportunity', created_at: '2026-01-01' },
  { id: 'i4', behavior: { discProfile: 'I' }, relationship_score: 70, relationship_stage: 'loyal_customer', created_at: '2026-01-01' },
];

// Usuario estavel: o efeito do hook depende de `user`, entao um objeto novo a
// cada render reexecutaria a busca em laco.
const USUARIO = { id: 'u1' };
vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: USUARIO }),
}));

vi.mock('@/integrations/supabase/client', () => {
  const chain = (data: unknown) => {
    const obj: Record<string, unknown> = {};
    for (const m of ['select', 'eq', 'order', 'gte']) obj[m] = () => obj;
    obj.limit = () => Promise.resolve({ data, error: null });
    return obj;
  };
  return {
    supabase: {
      from: (tabela: string) => chain(tabela === 'contacts' ? contatos : []),
    },
  };
});

vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

import { useDISCConversionData } from '../useDISCConversionData';

describe('useDISCConversionData — estagios reais do funil', () => {
  beforeEach(() => vi.clearAllMocks());

  it('conta oportunidade/negociacao/convertidos como oportunidade e so os convertidos como conversao', async () => {
    const { result } = renderHook(() => useDISCConversionData('90d'));
    await waitFor(() => expect(result.current.loading).toBe(false));

    const d = result.current.metrics.find((m) => m.profile === 'D');
    expect(d).toBeDefined();
    expect(d!.totalContacts).toBe(4);
    // Convertido tambem conta como oportunidade (passou por ela): 3 de 4.
    expect(d!.opportunities).toBe(3); // opportunity + negotiation + customer
    expect(d!.conversions).toBe(1); // customer
    expect(d!.conversionRate).toBe(33);
  });

  it('ignora os rotulos antigos e conta apenas os estagios reais do CHECK', async () => {
    const { result } = renderHook(() => useDISCConversionData('90d'));
    await waitFor(() => expect(result.current.loading).toBe(false));

    const i = result.current.metrics.find((m) => m.profile === 'I');
    expect(i!.totalContacts).toBe(4);
    expect(i!.opportunities).toBe(2); // opportunity + loyal_customer (convertido tambem e oportunidade)
    expect(i!.conversions).toBe(1); // loyal_customer
  });
});
