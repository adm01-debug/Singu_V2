import { createElement, type PropsWithChildren } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import {
  atualizarRelacionamento,
  chamarRpcRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
  removerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  useConfiguracoesDeNotificacao,
  useSalvarConfiguracoesDeNotificacao,
} from '@/hooks/useConfiguracoesDeNotificacao';
import {
  useColegas,
  useCompartilharContato,
  useRevogarCompartilhamento,
} from '@/hooks/useCompartilharContato';

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'vendedor-1' } }) }));
vi.mock('@/lib/relacionamentoDb', () => ({
  lerRelacionamento: vi.fn(),
  inserirRelacionamento: vi.fn(),
  atualizarRelacionamento: vi.fn(),
  removerRelacionamento: vi.fn(),
  chamarRpcRelacionamento: vi.fn(),
}));

const CONTATO = '44444444-4444-4444-4444-444444444444';

function envolver<T>(montar: () => T) {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false }, mutations: { retry: false } },
  });
  return renderHook(montar, {
    wrapper: ({ children }: PropsWithChildren) =>
      createElement(QueryClientProvider, { client }, children),
  });
}

const LINHA_CRUA = {
  id: 'ns-1',
  user_id: 'vendedor-1',
  in_app_enabled: true,
  push_enabled: true,
  email_enabled: true,
  sms_enabled: false,
  whatsapp_enabled: false,
  daily_digest_enabled: true,
  daily_digest_time: '08:00:00',
  weekly_digest_enabled: true,
  weekly_digest_day: 1,
  weekly_digest_time: '09:00:00',
  notify_follow_up_due: false,
  notify_meeting_reminder: true,
  notify_deal_stage_change: true,
  notify_contact_birthday: true,
  notify_inactivity_alert: true,
  notify_churn_risk: true,
  notify_closing_opportunity: true,
  notify_new_lead: true,
  notify_task_assigned: true,
  notify_mention: true,
  quiet_hours_enabled: true,
  quiet_hours_start: '20:00:00',
  quiet_hours_end: '08:00:00',
  work_days: [1, 2, 3, 4, 5],
  timezone: 'America/Sao_Paulo',
};

beforeEach(() => {
  vi.mocked(lerRelacionamento).mockReset();
  vi.mocked(inserirRelacionamento).mockReset();
  vi.mocked(atualizarRelacionamento).mockReset();
  vi.mocked(removerRelacionamento).mockReset();
  vi.mocked(chamarRpcRelacionamento).mockReset();
});

describe('useConfiguracoesDeNotificacao', () => {
  it('sem linha no banco, devolve os padrões da própria tabela e não grava nada', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    const { result } = envolver(() => useConfiguracoesDeNotificacao());
    await waitFor(() => expect(result.current.data).toBeDefined());
    expect(result.current.data?.daily_digest_time).toBe('08:00');
    expect(result.current.data?.work_days).toEqual([1, 2, 3, 4, 5]);
    expect(result.current.data?.id).toBeUndefined();
    expect(inserirRelacionamento).not.toHaveBeenCalled();
  });

  it('corta os segundos do tipo time e preserva o que estiver desligado', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([LINHA_CRUA]);
    const { result } = envolver(() => useConfiguracoesDeNotificacao());
    await waitFor(() => expect(result.current.data).toBeDefined());
    expect(result.current.data?.quiet_hours_start).toBe('20:00');
    expect(result.current.data?.notify_follow_up_due).toBe(false);
  });
});

describe('useSalvarConfiguracoesDeNotificacao', () => {
  it('na primeira vez insere a linha completa, com os padrões mais o remendo', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([]);
    vi.mocked(inserirRelacionamento).mockResolvedValue({ ...LINHA_CRUA, sms_enabled: true });
    const { result } = envolver(() => useSalvarConfiguracoesDeNotificacao());
    await result.current.mutateAsync({ sms_enabled: true });

    const enviado = vi.mocked(inserirRelacionamento).mock.calls[0][1];
    expect(enviado.user_id).toBe('vendedor-1');
    expect(enviado.sms_enabled).toBe(true);
    expect(enviado.timezone).toBe('America/Sao_Paulo');
    expect(atualizarRelacionamento).not.toHaveBeenCalled();
  });

  it('com linha existente atualiza pelo id — sem UNIQUE em user_id, inserir de novo criaria uma segunda linha', async () => {
    vi.mocked(lerRelacionamento).mockResolvedValue([{ id: 'ns-1' }]);
    vi.mocked(atualizarRelacionamento).mockResolvedValue({ ...LINHA_CRUA, timezone: 'America/Manaus' });
    const { result } = envolver(() => useSalvarConfiguracoesDeNotificacao());
    const salvo = await result.current.mutateAsync({ timezone: 'America/Manaus' });

    expect(inserirRelacionamento).not.toHaveBeenCalled();
    expect(vi.mocked(atualizarRelacionamento).mock.calls[0][1]).toBe('ns-1');
    expect(salvo.timezone).toBe('America/Manaus');
  });
});

describe('compartilhamento de contato', () => {
  it('lista colegas pela função estreita, que não devolve e-mail', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue([{ id: 'colega-1', nome: 'Ana' }]);
    const { result } = envolver(() => useColegas());
    await waitFor(() => expect(result.current.data).toBeDefined());
    expect(vi.mocked(chamarRpcRelacionamento).mock.calls[0][0]).toBe('fn_listar_colegas');
    expect(result.current.data).toEqual([{ id: 'colega-1', nome: 'Ana' }]);
  });

  it('recusa compartilhar consigo mesmo antes de ir ao banco', async () => {
    const { result } = envolver(() => useCompartilharContato());
    await expect(
      result.current.mutateAsync({ contatoId: CONTATO, colegaId: 'vendedor-1', permissao: 'view' }),
    ).rejects.toThrow('Este contato já é seu');
    expect(inserirRelacionamento).not.toHaveBeenCalled();
  });

  it('grava shared_by com quem compartilhou, não com quem recebe', async () => {
    vi.mocked(inserirRelacionamento).mockResolvedValue({
      id: 'link-1',
      user_id: 'colega-1',
      contact_id: CONTATO,
      permission: 'edit',
      shared_by: 'vendedor-1',
      created_at: '2026-12-09T12:00:00Z',
    });
    const { result } = envolver(() => useCompartilharContato());
    const vinculo = await result.current.mutateAsync({
      contatoId: CONTATO,
      colegaId: 'colega-1',
      permissao: 'edit',
    });
    const enviado = vi.mocked(inserirRelacionamento).mock.calls[0][1];
    expect(enviado).toMatchObject({ user_id: 'colega-1', shared_by: 'vendedor-1', permission: 'edit' });
    expect(vinculo.shared_by).toBe('vendedor-1');
  });

  it('revogar apaga o vínculo: a tabela não tem coluna de revogação', async () => {
    vi.mocked(removerRelacionamento).mockResolvedValue(undefined);
    const { result } = envolver(() => useRevogarCompartilhamento(CONTATO));
    await result.current.mutateAsync('link-1');
    expect(vi.mocked(removerRelacionamento).mock.calls[0]).toEqual(['user_contacts_link', 'link-1']);
  });
});
