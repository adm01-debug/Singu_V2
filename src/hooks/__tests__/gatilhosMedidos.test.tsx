import { createElement, type PropsWithChildren } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import {
  atualizarRelacionamento,
  chamarRpcRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  useRegistrarUsoDeGatilho,
  useSalvarPreferenciaDeGatilho,
} from '@/hooks/useGatilhosMedidos';
import { useGerarResumoDiario } from '@/hooks/useResumoOperacional';

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'vendedor-1' } }) }));
vi.mock('@/lib/relacionamentoDb', () => ({
  lerRelacionamento: vi.fn(),
  inserirRelacionamento: vi.fn(),
  atualizarRelacionamento: vi.fn(),
  removerRelacionamento: vi.fn(),
  chamarRpcRelacionamento: vi.fn(),
}));
vi.mock('@/lib/errorMessages', () => ({ parseApiError: (_e: unknown, padrao: string) => padrao }));

const CONTATO = '22222222-2222-2222-2222-222222222222';

function envolver<T>(montar: () => T) {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false }, mutations: { retry: false } },
  });
  return renderHook(montar, {
    wrapper: ({ children }: PropsWithChildren) =>
      createElement(QueryClientProvider, { client }, children),
  });
}

const USO_CRIADO = {
  id: 'uso-1',
  contact_id: CONTATO,
  trigger_code: 'scarcity',
  context: null,
  intensity_used: 3,
  message_excerpt: null,
  outcome: 'pending',
  response_received: false,
  led_to_conversion: false,
  notes: null,
  created_at: '2026-12-09T12:00:00Z',
};

const PREFERENCIA = {
  id: 'pref-1',
  contact_id: CONTATO,
  effective_triggers: ['scarcity'],
  avoid_triggers: [],
  preferred_intensity: 4,
  notes: null,
  updated_at: '2026-12-09T12:00:00Z',
};

beforeEach(() => {
  vi.mocked(lerRelacionamento).mockReset();
  vi.mocked(inserirRelacionamento).mockReset();
  vi.mocked(atualizarRelacionamento).mockReset();
  vi.mocked(chamarRpcRelacionamento).mockReset();
});

describe('useRegistrarUsoDeGatilho', () => {
  it('nasce pendente com os dois booleanos em false, não null', async () => {
    vi.mocked(inserirRelacionamento).mockResolvedValue(USO_CRIADO);
    const { result } = envolver(() => useRegistrarUsoDeGatilho());

    await result.current.mutateAsync({
      contatoId: CONTATO,
      codigo: 'scarcity',
      intensidade: 3,
    });

    const [tabela, registro] = vi.mocked(inserirRelacionamento).mock.calls[0];
    expect(tabela).toBe('trigger_usage_log');
    expect(registro).toMatchObject({
      user_id: 'vendedor-1',
      contact_id: CONTATO,
      trigger_code: 'scarcity',
      intensity_used: 3,
      outcome: 'pending',
      response_received: false,
      led_to_conversion: false,
    });
    // null faria a média do banco ignorar a linha; false conta como "não funcionou".
    expect(registro.response_received).not.toBeNull();
    expect(registro.led_to_conversion).not.toBeNull();
  });

  it('quando o desfecho já é conhecido, grava o resultado derivado', async () => {
    vi.mocked(inserirRelacionamento).mockResolvedValue({
      ...USO_CRIADO,
      outcome: 'positive',
      response_received: true,
      led_to_conversion: true,
    });
    const { result } = envolver(() => useRegistrarUsoDeGatilho());

    await result.current.mutateAsync({
      contatoId: CONTATO,
      codigo: 'scarcity',
      respondeu: true,
      converteu: true,
    });

    expect(vi.mocked(inserirRelacionamento).mock.calls[0][1]).toMatchObject({
      outcome: 'positive',
      response_received: true,
      led_to_conversion: true,
    });
  });

  it('texto em branco não vira string vazia no banco', async () => {
    vi.mocked(inserirRelacionamento).mockResolvedValue(USO_CRIADO);
    const { result } = envolver(() => useRegistrarUsoDeGatilho());

    await result.current.mutateAsync({
      contatoId: CONTATO,
      codigo: 'scarcity',
      contexto: null,
      trechoDaMensagem: null,
      observacao: null,
    });

    expect(vi.mocked(inserirRelacionamento).mock.calls[0][1]).toMatchObject({
      context: null,
      message_excerpt: null,
      notes: null,
    });
  });
});

describe('useSalvarPreferenciaDeGatilho', () => {
  it('atualiza a linha existente em vez de criar outra — a tabela não tem UNIQUE', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([{ id: 'pref-1' }]);
    vi.mocked(atualizarRelacionamento).mockResolvedValue(PREFERENCIA);
    const { result } = envolver(() => useSalvarPreferenciaDeGatilho());

    await result.current.mutateAsync({
      contatoId: CONTATO,
      funcionam: ['scarcity'],
      evitar: [],
      intensidade: 4,
    });

    expect(inserirRelacionamento).not.toHaveBeenCalled();
    const [tabela, id, campos] = vi.mocked(atualizarRelacionamento).mock.calls[0];
    expect(tabela).toBe('contact_trigger_preferences');
    expect(id).toBe('pref-1');
    expect(campos).toMatchObject({
      effective_triggers: ['scarcity'],
      avoid_triggers: [],
      preferred_intensity: 4,
    });
  });

  it('cria a primeira linha quando não existe nenhuma', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue(PREFERENCIA);
    const { result } = envolver(() => useSalvarPreferenciaDeGatilho());

    await result.current.mutateAsync({
      contatoId: CONTATO,
      funcionam: ['scarcity'],
      evitar: ['urgency'],
      intensidade: 2,
    });

    expect(atualizarRelacionamento).not.toHaveBeenCalled();
    expect(vi.mocked(inserirRelacionamento).mock.calls[0][1]).toMatchObject({
      user_id: 'vendedor-1',
      contact_id: CONTATO,
      effective_triggers: ['scarcity'],
      avoid_triggers: ['urgency'],
      preferred_intensity: 2,
    });
  });

  it('um gatilho não fica nas duas listas: "funciona" vence e sai de "evitar"', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue(PREFERENCIA);
    const { result } = envolver(() => useSalvarPreferenciaDeGatilho());

    await result.current.mutateAsync({
      contatoId: CONTATO,
      funcionam: ['scarcity', 'urgency'],
      evitar: ['urgency', 'authority'],
      intensidade: 3,
    });

    const campos = vi.mocked(inserirRelacionamento).mock.calls[0][1];
    expect(campos.effective_triggers).toEqual(['scarcity', 'urgency']);
    expect(campos.avoid_triggers).toEqual(['authority']);
  });

  it('lê antes de gravar, filtrando pelo contato', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue(PREFERENCIA);
    const { result } = envolver(() => useSalvarPreferenciaDeGatilho());

    await result.current.mutateAsync({
      contatoId: CONTATO, funcionam: [], evitar: [], intensidade: 3,
    });

    expect(vi.mocked(lerRelacionamento).mock.calls[0]).toEqual([
      'contact_trigger_preferences',
      { colunas: 'id', filtros: [{ coluna: 'contact_id', valor: CONTATO }], limite: 1 },
    ]);
  });
});

describe('useGerarResumoDiario', () => {
  it('chama a função com o próprio usuário e devolve o id gravado', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue('digest-1');
    const { result } = envolver(() => useGerarResumoDiario());

    const id = await result.current.mutateAsync();

    expect(id).toBe('digest-1');
    expect(chamarRpcRelacionamento).toHaveBeenCalledWith('generate_daily_digest', {
      p_user_id: 'vendedor-1',
    });
  });

  it('propaga o erro de permissão em vez de inventar um id', async () => {
    vi.mocked(chamarRpcRelacionamento).mockRejectedValue(
      Object.assign(new Error('permission denied for function generate_daily_digest'), {
        code: '42501',
      }),
    );
    const { result } = envolver(() => useGerarResumoDiario());

    await expect(result.current.mutateAsync()).rejects.toThrow(/permission denied/);
    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});
