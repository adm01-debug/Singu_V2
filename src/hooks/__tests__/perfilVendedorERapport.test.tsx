import { createElement, type PropsWithChildren } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { renderHook } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import {
  atualizarRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import { useSalvarMeuPerfilDisc } from '@/hooks/useMeuPerfilDisc';
import { useSalvarAvaliacaoDeRapport } from '@/hooks/useHistoricoRapport';

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'vendedor-1' } }) }));
vi.mock('@/lib/relacionamentoDb', () => ({
  lerRelacionamento: vi.fn(),
  inserirRelacionamento: vi.fn(),
  atualizarRelacionamento: vi.fn(),
  removerRelacionamento: vi.fn(),
  chamarRpcRelacionamento: vi.fn(),
}));
vi.mock('@/lib/errorMessages', () => ({ parseApiError: (_e: unknown, padrao: string) => padrao }));

const atualizacoesDoPerfil: Record<string, unknown>[] = [];
let nlpProfileAtual: unknown = null;

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: vi.fn(() => ({
      select: () => ({
        eq: () => ({ maybeSingle: async () => ({ data: { nlp_profile: nlpProfileAtual }, error: null }) }),
      }),
      update: (campos: Record<string, unknown>) => {
        atualizacoesDoPerfil.push(campos);
        return { eq: async () => ({ error: null }) };
      },
    })),
  },
}));

const CONTATO = '33333333-3333-3333-3333-333333333333';

function envolver<T>(montar: () => T) {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false }, mutations: { retry: false } },
  });
  return renderHook(montar, {
    wrapper: ({ children }: PropsWithChildren) =>
      createElement(QueryClientProvider, { client }, children),
  });
}

const PERFIL_CRIADO = {
  id: 'udp-1',
  user_id: 'vendedor-1',
  d_score: 80, i_score: 40, s_score: 20, c_score: 10,
  primary_profile: 'D', secondary_profile: 'I',
  assessment_method: 'self_reported',
  assessed_at: '2026-12-09T12:00:00Z',
  is_current: true,
  created_at: '2026-12-09T12:00:00Z',
};

const RAPPORT_CRIADO = {
  id: 'rsh-1',
  contact_id: CONTATO,
  rapport_score: 50,
  rapport_level: 'developing',
  trust_level: 80, comfort_level: 60, engagement_level: 40, mutual_understanding: 20,
  positive_indicators: [], negative_indicators: [], improvement_suggestions: [],
  assessed_at: '2026-12-09T12:00:00Z',
  is_current: true,
};

beforeEach(() => {
  vi.mocked(lerRelacionamento).mockReset();
  vi.mocked(inserirRelacionamento).mockReset();
  vi.mocked(atualizarRelacionamento).mockReset();
  atualizacoesDoPerfil.length = 0;
  nlpProfileAtual = null;
});

describe('useSalvarMeuPerfilDisc', () => {
  it('desliga a vigente ANTES de inserir a nova', async () => {
    const ordem: string[] = [];
    vi.mocked(lerRelacionamento).mockResolvedValue([{ id: 'udp-antiga' }]);
    vi.mocked(atualizarRelacionamento).mockImplementation(async () => {
      ordem.push('update');
      return { ...PERFIL_CRIADO, is_current: false };
    });
    vi.mocked(inserirRelacionamento).mockImplementation(async () => {
      ordem.push('insert');
      return PERFIL_CRIADO;
    });

    const { result } = envolver(() => useSalvarMeuPerfilDisc());
    await result.current.mutateAsync({
      scores: { d: 80, i: 40, s: 20, c: 10 }, metodo: 'self_reported',
    });

    // invertido, o banco ficaria com duas linhas is_current = true
    expect(ordem).toEqual(['update', 'insert']);
    expect(vi.mocked(atualizarRelacionamento).mock.calls[0][2]).toEqual({ is_current: false });
  });

  it('deriva primário e secundário dos scores e grava o método da tabela do vendedor', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue(PERFIL_CRIADO);

    const { result } = envolver(() => useSalvarMeuPerfilDisc());
    await result.current.mutateAsync({
      scores: { d: 80, i: 40, s: 20, c: 10 }, metodo: 'manager_assigned',
    });

    expect(vi.mocked(inserirRelacionamento).mock.calls[0][1]).toMatchObject({
      user_id: 'vendedor-1',
      d_score: 80, i_score: 40, s_score: 20, c_score: 10,
      primary_profile: 'D', secondary_profile: 'I',
      assessment_method: 'manager_assigned',
      is_current: true,
    });
  });

  it('espelha a letra no nlp_profile preservando vakProfile e metaprograms', async () => {
    nlpProfileAtual = {
      vakProfile: 'visual',
      discProfile: 'S',
      metaprograms: { motivationDirection: 'toward' },
    };
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue(PERFIL_CRIADO);

    const { result } = envolver(() => useSalvarMeuPerfilDisc());
    await result.current.mutateAsync({
      scores: { d: 80, i: 40, s: 20, c: 10 }, metodo: 'self_reported',
    });

    expect(atualizacoesDoPerfil).toHaveLength(1);
    expect(atualizacoesDoPerfil[0]).toEqual({
      nlp_profile: {
        vakProfile: 'visual',
        discProfile: 'D',
        metaprograms: { motivationDirection: 'toward' },
      },
    });
  });

  it('com nlp_profile vazio, grava só a letra sem quebrar', async () => {
    nlpProfileAtual = null;
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue(PERFIL_CRIADO);

    const { result } = envolver(() => useSalvarMeuPerfilDisc());
    await result.current.mutateAsync({
      scores: { d: 10, i: 90, s: 20, c: 5 }, metodo: 'questionnaire',
    });

    expect(atualizacoesDoPerfil[0]).toEqual({ nlp_profile: { discProfile: 'I' } });
  });
});

describe('useSalvarAvaliacaoDeRapport', () => {
  it('desliga a vigente antes de inserir e deriva score e nível das quatro partes', async () => {
    const ordem: string[] = [];
    vi.mocked(lerRelacionamento).mockResolvedValue([{ id: 'rsh-antiga' }]);
    vi.mocked(atualizarRelacionamento).mockImplementation(async () => {
      ordem.push('update');
      return { ...RAPPORT_CRIADO, is_current: false };
    });
    vi.mocked(inserirRelacionamento).mockImplementation(async () => {
      ordem.push('insert');
      return RAPPORT_CRIADO;
    });

    const { result } = envolver(() => useSalvarAvaliacaoDeRapport());
    await result.current.mutateAsync({
      contatoId: CONTATO,
      subNiveis: { trust: 80, comfort: 60, engagement: 40, understanding: 20 },
      indicadoresPositivos: ['devolveu a ligação'],
      indicadoresNegativos: [],
      sugestoesDeMelhoria: ['mandar resumo antes'],
    });

    expect(ordem).toEqual(['update', 'insert']);
    expect(vi.mocked(inserirRelacionamento).mock.calls[0][1]).toMatchObject({
      contact_id: CONTATO,
      user_id: 'vendedor-1',
      rapport_score: 50,
      rapport_level: 'developing',
      trust_level: 80, comfort_level: 60, engagement_level: 40, mutual_understanding: 20,
      positive_indicators: ['devolveu a ligação'],
      improvement_suggestions: ['mandar resumo antes'],
      is_current: true,
    });
  });

  it('score alto nas quatro partes vira nível excellent, que a view sabe traduzir', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue({
      ...RAPPORT_CRIADO, rapport_score: 90, rapport_level: 'excellent',
    });

    const { result } = envolver(() => useSalvarAvaliacaoDeRapport());
    await result.current.mutateAsync({
      contatoId: CONTATO,
      subNiveis: { trust: 90, comfort: 90, engagement: 90, understanding: 90 },
      indicadoresPositivos: [], indicadoresNegativos: [], sugestoesDeMelhoria: [],
    });

    expect(vi.mocked(inserirRelacionamento).mock.calls[0][1]).toMatchObject({
      rapport_score: 90, rapport_level: 'excellent',
    });
  });
});
