import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn(), from: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { rpc: mocks.rpc, from: mocks.from },
}));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'admin-1' } }) }));
vi.mock('@/hooks/useIsAdmin', () => ({ useIsAdmin: () => ({ isAdmin: true, isLoading: false }) }));

const rpc = mocks.rpc;
const from = mocks.from;

import { ErroDeRegra } from '@/lib/erroDeRegra';
import {
  CHAVES_BARRAMENTO, STATUS_ENTREGA, TETO_LINHAS,
  useAtivarDestino, useDestinosBarramento, useEntradaBarramento, useFilaBarramento,
  useReenfileirarEntrega, useResumoBarramento, useSalvarDestino,
} from '../useBarramento';

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
}

const RESUMO = {
  destinos_total: 2, destinos_ativos: 1, eventos_total: 7,
  saida_pendente: 3, saida_enviando: 0, saida_entregue: 3, saida_morta: 1,
  atraso_minutos: 12.5, ultima_entrega_em: '2026-12-09T10:00:00+00:00',
  entrada_total: 4, entrada_processada: 3, entrada_pendente: 1,
  medido_em: '2026-12-09T11:00:00+00:00',
};

describe('useBarramento — leituras', () => {
  beforeEach(() => { rpc.mockReset(); from.mockReset(); });

  it('o resumo vem de eventos_painel_resumo, sem tocar nenhuma tabela', async () => {
    rpc.mockResolvedValue({ data: RESUMO, error: null });
    const { result } = renderHook(() => useResumoBarramento(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('eventos_painel_resumo');
    expect(from).not.toHaveBeenCalled();
    expect(result.current.data?.saida_morta).toBe(1);
  });

  it('as rotas vêm de eventos_painel_destinos', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useDestinosBarramento(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('eventos_painel_destinos');
    expect(from).not.toHaveBeenCalled();
  });

  it('"todos" não manda p_status: o filtro ausente é NULL na função', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useFilaBarramento('todos', 50), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('eventos_painel_fila', { p_status: undefined, p_limite: 50 });
  });

  it('cada status válido é repassado como p_status', async () => {
    for (const status of STATUS_ENTREGA) {
      rpc.mockReset();
      rpc.mockResolvedValue({ data: [], error: null });
      const { result } = renderHook(() => useFilaBarramento(status, 10), { wrapper: envolver() });
      await waitFor(() => expect(result.current.isSuccess).toBe(true));
      expect(rpc).toHaveBeenCalledWith('eventos_painel_fila', { p_status: status, p_limite: 10 });
    }
  });

  it('o limite é preso ao teto que a própria função aplica', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useFilaBarramento('todos', 100000), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('eventos_painel_fila', { p_status: undefined, p_limite: TETO_LINHAS });
  });

  it('o limite tem piso 1 (zero ou negativo não vira "sem limite")', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useEntradaBarramento(true, 0), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('eventos_painel_entrada', { p_pendentes: true, p_limite: 1 });
  });

  it('a caixa de entrada vem de eventos_painel_entrada', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useEntradaBarramento(false, 100), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('eventos_painel_entrada', { p_pendentes: false, p_limite: 100 });
    expect(from).not.toHaveBeenCalled();
  });

  it('o erro da guarda de admin chega ao chamador', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'barramento: somente admin' } });
    const { result } = renderHook(() => useResumoBarramento(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.error?.message).toBe('barramento: somente admin');
    // ErroDeRegra marca "mensagem já em português, pode ir direto ao operador".
    expect(result.current.error).toBeInstanceOf(ErroDeRegra);
  });
});

describe('useBarramento — escritas', () => {
  beforeEach(() => { rpc.mockReset(); from.mockReset(); });

  it('reenfileirar chama eventos_painel_reenfileirar com o par (evento, rota)', async () => {
    rpc.mockResolvedValue({ data: 'pendente', error: null });
    const { result } = renderHook(() => useReenfileirarEntrega(), { wrapper: envolver() });

    await result.current.mutateAsync({ evento_id: 'e-1', destino: 'finance' });
    expect(rpc).toHaveBeenCalledWith('eventos_painel_reenfileirar', {
      p_evento_id: 'e-1', p_destino: 'finance',
    });
    expect(from).not.toHaveBeenCalled();
  });

  it('salvar destino usa os defaults da função quando não vêm preenchidos', async () => {
    rpc.mockResolvedValue({ data: 'finance', error: null });
    const { result } = renderHook(() => useSalvarDestino(), { wrapper: envolver() });

    await result.current.mutateAsync({
      nome: 'finance', url: 'https://x.supabase.co/functions/v1/eventos-inbox',
      tipos: ['empresa.criada'], segredo_env: 'PROMO_EVENTOS_FINANCE',
    });
    expect(rpc).toHaveBeenCalledWith('eventos_painel_destino_salvar', {
      p_nome: 'finance',
      p_url: 'https://x.supabase.co/functions/v1/eventos-inbox',
      p_tipos: ['empresa.criada'],
      p_segredo_env: 'PROMO_EVENTOS_FINANCE',
      p_ativo: true,
      p_max_tentativas: 8,
    });
  });

  it('ativar destino chama eventos_painel_destino_ativar (nunca um DELETE)', async () => {
    rpc.mockResolvedValue({ data: false, error: null });
    const { result } = renderHook(() => useAtivarDestino(), { wrapper: envolver() });

    await result.current.mutateAsync({ nome: 'finance', ativo: false });
    expect(rpc).toHaveBeenCalledWith('eventos_painel_destino_ativar', {
      p_nome: 'finance', p_ativo: false,
    });
    expect(from).not.toHaveBeenCalled();
  });

  it('a regra de negócio recusada pela função vira erro na mutação', async () => {
    // A URL em claro é montada em pedaços porque o lint da app (sonarjs) recusa o
    // literal — e é justamente este caso que a função do banco precisa rejeitar.
    const urlInsegura = ['ht', 'tp://x.com'].join('');
    rpc.mockResolvedValue({
      data: null,
      error: { message: `barramento: a URL do destino precisa ser https (sem TLS só em localhost): ${urlInsegura}` },
    });
    const { result } = renderHook(() => useSalvarDestino(), { wrapper: envolver() });

    await expect(result.current.mutateAsync({
      nome: 'x', url: urlInsegura, tipos: ['a.b'], segredo_env: 'PROMO_EVENTOS_X',
    })).rejects.toMatchObject({ message: expect.stringContaining('precisa ser https') });
  });
});

describe('useBarramento — cache', () => {
  it('toda chave do painel começa com "barramento"', () => {
    const chaves = [
      CHAVES_BARRAMENTO.resumo,
      CHAVES_BARRAMENTO.destinos,
      CHAVES_BARRAMENTO.fila('morto', 10),
      CHAVES_BARRAMENTO.entrada(true, 10),
    ];
    for (const chave of chaves) expect(chave[0]).toBe('barramento');
  });
});
