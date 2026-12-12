import { createElement, type PropsWithChildren } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import {
  chamarRpcRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import { useCompararVersoes, useHistoricoDaEntidade } from '@/hooks/useHistoricoDaEntidade';
import { useCriarModeloDeGatilho } from '@/hooks/useModelosDeGatilho';
import { useSalvarRelatorio } from '@/hooks/useRelatoriosSalvos';
import { ENTRADA_VAZIA } from '@/types/relatoriosSalvos';
import type { EntradaDeModelo } from '@/types/gatilhos';

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'vendedor-1' } }) }));
vi.mock('@/lib/relacionamentoDb', () => ({
  lerRelacionamento: vi.fn(),
  inserirRelacionamento: vi.fn(),
  atualizarRelacionamento: vi.fn(),
  removerRelacionamento: vi.fn(),
  chamarRpcRelacionamento: vi.fn(),
}));

const CONTATO = '55555555-5555-5555-5555-555555555555';

function envolver<T>(montar: () => T) {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false }, mutations: { retry: false } },
  });
  return renderHook(montar, {
    wrapper: ({ children }: PropsWithChildren) =>
      createElement(QueryClientProvider, { client }, children),
  });
}

beforeEach(() => {
  vi.mocked(lerRelacionamento).mockReset();
  vi.mocked(inserirRelacionamento).mockReset();
  vi.mocked(chamarRpcRelacionamento).mockReset();
});

describe('useHistoricoDaEntidade', () => {
  it('usa o retorno da função quando ela traz linhas e não toca no log', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue([
      {
        log_id: 'l1',
        action: 'UPDATE',
        changed_fields: ['nome'],
        old_value: { nome: 'A' },
        new_value: { nome: 'B' },
        changed_by: 'Ana',
        changed_at: '2026-12-09T12:00:00Z',
      },
    ]);
    const { result } = envolver(() => useHistoricoDaEntidade('contacts', CONTATO));
    await waitFor(() => expect(result.current.data).toBeDefined());
    expect(result.current.data?.viaLogDireto).toBe(false);
    expect(result.current.data?.versoes[0].changed_by).toBe('Ana');
    expect(lerRelacionamento).not.toHaveBeenCalled();
  });

  it('cai para o log vivo quando a função volta vazia, e marca que caiu', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue([]);
    vi.mocked(lerRelacionamento).mockResolvedValue([
      {
        id: 'a1',
        action: 'UPDATE',
        changed_fields: ['phone'],
        old_data: { phone: '1' },
        new_data: { phone: '2' },
        created_at: '2026-12-09T12:00:00Z',
      },
    ]);
    const { result } = envolver(() => useHistoricoDaEntidade('contacts', CONTATO));
    await waitFor(() => expect(result.current.data).toBeDefined());
    expect(result.current.data?.viaLogDireto).toBe(true);
    expect(result.current.data?.versoes[0].log_id).toBe('a1');
    // Sem nome inventado: a leitura direta não resolve profiles.
    expect(result.current.data?.versoes[0].changed_by).toBeNull();
    expect(vi.mocked(lerRelacionamento).mock.calls[0][0]).toBe('audit_log');
  });

  it('sem linha em nenhum dos dois caminhos, não marca desvio', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue([]);
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    const { result } = envolver(() => useHistoricoDaEntidade('contacts', CONTATO));
    await waitFor(() => expect(result.current.data).toBeDefined());
    expect(result.current.data).toEqual({ versoes: [], viaLogDireto: false });
  });
});

describe('useCompararVersoes', () => {
  it('propaga o erro da função em português', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue({ error: 'Version not found' });
    const { result } = envolver(() => useCompararVersoes());
    await expect(
      result.current.mutateAsync({ entityType: 'contacts', entityId: CONTATO, versao1: 'a', versao2: 'b' }),
    ).rejects.toThrow('versão não encontrada');
  });

  it('monta a comparação do log vivo quando a função não devolve as duas versões', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue({});
    vi.mocked(lerRelacionamento).mockResolvedValue([
      { id: 'a', action: 'UPDATE', new_data: { nome: 'A' }, created_at: '2026-12-09T10:00:00Z' },
      { id: 'b', action: 'UPDATE', new_data: { nome: 'B' }, created_at: '2026-12-09T11:00:00Z' },
    ]);
    const { result } = envolver(() => useCompararVersoes());
    const c = await result.current.mutateAsync({
      entityType: 'contacts',
      entityId: CONTATO,
      versao1: 'a',
      versao2: 'b',
    });
    expect(c.version1?.data).toEqual({ nome: 'A' });
    expect(c.version2?.data).toEqual({ nome: 'B' });
  });
});

describe('useCriarModeloDeGatilho', () => {
  const entrada: EntradaDeModelo = {
    trigger_type_id: 'tt-1',
    template_type: 'message',
    title: 'Convite com prazo',
    content: 'Texto suficientemente longo para passar.',
    trigger_application: '  ',
    best_for: ['D', 'I'],
    combine_with: ['limited_time'],
    success_rate: 70,
    is_active: true,
  };

  it('manda created_by: é o que o WITH CHECK da policy exige', async () => {
    vi.mocked(inserirRelacionamento).mockResolvedValue({
      id: 'm1',
      trigger_type_id: 'tt-1',
      template_type: 'message',
      title: 'Convite com prazo',
      content: 'Texto suficientemente longo para passar.',
      trigger_application: null,
      best_for: ['D', 'I'],
      combine_with: ['limited_time'],
      is_active: true,
      success_rate: 70,
      usage_count: 0,
      created_by: 'vendedor-1',
      created_at: '2026-12-09T12:00:00Z',
    });
    const { result } = envolver(() => useCriarModeloDeGatilho());
    await result.current.mutateAsync(entrada);
    const enviado = vi.mocked(inserirRelacionamento).mock.calls[0][1];
    expect(enviado.created_by).toBe('vendedor-1');
    // "Como aplicar" em branco vira null, não string vazia.
    expect(enviado.trigger_application).toBeNull();
  });

  it('barra antes de ir ao banco quando a regra não passa', async () => {
    const { result } = envolver(() => useCriarModeloDeGatilho());
    await expect(result.current.mutateAsync({ ...entrada, content: 'curto' })).rejects.toThrow();
    expect(inserirRelacionamento).not.toHaveBeenCalled();
  });
});

describe('useSalvarRelatorio', () => {
  it('chama save_custom_report com os sete parâmetros e o config enxuto', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue('rel-1');
    const { result } = envolver(() => useSalvarRelatorio());
    const id = await result.current.mutateAsync({
      ...ENTRADA_VAZIA,
      name: 'Empresas ativas',
      status: 'ativo',
    });
    expect(id).toBe('rel-1');
    const [fn, args] = vi.mocked(chamarRpcRelacionamento).mock.calls[0];
    expect(fn).toBe('save_custom_report');
    expect(args).toMatchObject({
      p_name: 'Empresas ativas',
      p_description: null,
      p_query_config: { status: 'ativo' },
      p_is_public: false,
      p_user_id: 'vendedor-1',
    });
  });
});
