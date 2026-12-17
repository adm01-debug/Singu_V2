import { renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { useTrilhaAtividades } from '@/hooks/useTrilhaAtividades';

interface Resultado { data?: unknown; error?: unknown }

const estado = vi.hoisted(() => ({
  user: { id: 'usuario-A' } as { id: string } | null,
  respostas: {} as Record<string, Resultado>,
  chamadas: [] as { tabela: string; metodo: string; argumentos: unknown[] }[],
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: estado.user }) }));

function construtor(tabela: string) {
  const registra = (metodo: string, ...argumentos: unknown[]) => {
    estado.chamadas.push({ tabela, metodo, argumentos });
    return corrente;
  };
  const corrente = {
    select: (...a: unknown[]) => registra('select', ...a),
    order: (...a: unknown[]) => registra('order', ...a),
    limit: (...a: unknown[]) => registra('limit', ...a),
    eq: (...a: unknown[]) => registra('eq', ...a),
    or: (...a: unknown[]) => registra('or', ...a),
    in: (...a: unknown[]) => registra('in', ...a),
    then: (ok: (r: Resultado) => unknown, erro?: (e: unknown) => unknown) =>
      Promise.resolve(estado.respostas[tabela] ?? { data: [], error: null }).then(ok, erro),
  };
  return corrente;
}

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: (tabela: string) => construtor(tabela) },
}));

function envolver({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

const linha = (over: Record<string, unknown> = {}) => ({
  id: 'a1',
  type: 'contact_updated',
  description: 'Telefone alterado',
  created_at: '2026-12-16T10:00:00.000Z',
  user_id: 'usuario-A',
  entity_type: 'contact',
  entity_id: 'contato-1',
  entity_name: 'Fulano',
  reason: null,
  metadata: { record_count: 3 },
  ...over,
});

beforeEach(() => {
  vi.clearAllMocks();
  estado.user = { id: 'usuario-A' };
  estado.respostas = {};
  estado.chamadas = [];
});

describe('useTrilhaAtividades', () => {
  it('filtra pela entidade do cadastro aberto', async () => {
    estado.respostas.activities = { data: [linha()], error: null };
    estado.respostas.profiles = { data: [{ id: 'usuario-A', full_name: 'Ana', email: 'ana@x.com' }], error: null };

    const { result } = renderHook(
      () => useTrilhaAtividades({ tipo: 'cadastro', entidade: 'contact', entidadeId: 'contato-1' }),
      { wrapper: envolver },
    );
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    const eq = estado.chamadas.find((c) => c.tabela === 'activities' && c.metodo === 'eq');
    expect(eq?.argumentos).toEqual(['entity_type', 'contact']);
    const or = estado.chamadas.find((c) => c.metodo === 'or');
    expect(or?.argumentos[0]).toBe('entity_id.eq.contato-1,contact_id.eq.contato-1');
  });

  it('traduz a linha do banco para a tela, com autor e contagem', async () => {
    estado.respostas.activities = { data: [linha()], error: null };
    estado.respostas.profiles = { data: [{ id: 'usuario-A', full_name: 'Ana', email: 'ana@x.com' }], error: null };

    const { result } = renderHook(
      () => useTrilhaAtividades({ tipo: 'cadastro', entidade: 'contact', entidadeId: 'contato-1' }),
      { wrapper: envolver },
    );
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(result.current.data).toEqual([
      expect.objectContaining({
        id: 'a1',
        tipo: 'contact_updated',
        descricao: 'Telefone alterado',
        autor_nome: 'Ana',
        quantidade_registros: 3,
        entidade_nome: 'Fulano',
      }),
    ]);
  });

  it('cai no e-mail quando o perfil não tem nome e aceita metadata sem contagem', async () => {
    estado.respostas.activities = { data: [linha({ metadata: null })], error: null };
    estado.respostas.profiles = { data: [{ id: 'usuario-A', full_name: null, email: 'ana@x.com' }], error: null };

    const { result } = renderHook(
      () => useTrilhaAtividades({ tipo: 'cadastro', entidade: 'contact', entidadeId: 'contato-1' }),
      { wrapper: envolver },
    );
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].autor_nome).toBe('ana@x.com');
    expect(result.current.data?.[0].quantidade_registros).toBeNull();
  });

  it('perfil com nome em branco cai no e-mail', async () => {
    estado.respostas.activities = { data: [linha()], error: null };
    estado.respostas.profiles = { data: [{ id: 'usuario-A', full_name: '   ', email: 'ana@x.com' }], error: null };

    const { result } = renderHook(
      () => useTrilhaAtividades({ tipo: 'cadastro', entidade: 'contact', entidadeId: 'contato-1' }),
      { wrapper: envolver },
    );
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].autor_nome).toBe('ana@x.com');
  });

  it('no escopo global não filtra por entidade', async () => {
    estado.respostas.activities = { data: [], error: null };

    const { result } = renderHook(() => useTrilhaAtividades({ tipo: 'global' }), { wrapper: envolver });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(estado.chamadas.some((c) => c.metodo === 'or')).toBe(false);
    expect(estado.chamadas.some((c) => c.tabela === 'profiles')).toBe(false);
  });

  it('propaga erro do banco em vez de mostrar lista vazia', async () => {
    estado.respostas.activities = { data: null, error: new Error('permissão negada') };

    const { result } = renderHook(() => useTrilhaAtividades({ tipo: 'global' }), { wrapper: envolver });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('não consulta sem usuário autenticado', () => {
    estado.user = null;
    const { result } = renderHook(() => useTrilhaAtividades({ tipo: 'global' }), { wrapper: envolver });
    expect(result.current.fetchStatus).toBe('idle');
    expect(estado.chamadas).toEqual([]);
  });
});
