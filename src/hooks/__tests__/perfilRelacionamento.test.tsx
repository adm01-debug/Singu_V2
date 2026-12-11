import { createElement, type PropsWithChildren } from 'react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import {
  atualizarRelacionamento,
  chamarRpcRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  useSalvarAvaliacaoDisc,
  useSalvarEstiloComunicacao,
  useSalvarNotaSatisfacao,
} from '@/hooks/usePerfilRelacionamento';
import {
  mensagemDeErroRelacionamento,
  useCalcularHealthScore,
} from '@/hooks/useInteligenciaRelacionamento';

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'vendedor-1' } }) }));
vi.mock('@/lib/relacionamentoDb', () => ({
  lerRelacionamento: vi.fn(),
  inserirRelacionamento: vi.fn(),
  atualizarRelacionamento: vi.fn(),
  removerRelacionamento: vi.fn(),
  chamarRpcRelacionamento: vi.fn(),
}));
vi.mock('@/lib/errorMessages', () => ({ parseApiError: (_e: unknown, padrao: string) => padrao }));

const CONTATO = '11111111-1111-1111-1111-111111111111';

function envolver<T>(montar: () => T) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  return renderHook(montar, {
    wrapper: ({ children }: PropsWithChildren) => createElement(QueryClientProvider, { client }, children),
  });
}

beforeEach(() => {
  vi.clearAllMocks();
  vi.mocked(lerRelacionamento).mockResolvedValue([]);
  vi.mocked(inserirRelacionamento).mockResolvedValue({ id: 'novo' });
  vi.mocked(atualizarRelacionamento).mockResolvedValue({ id: 'antigo' });
});

afterEach(() => vi.restoreAllMocks());

describe('Avaliação DISC gravada em disc_assessments', () => {
  it('deriva primário, secundário e combinado do placar e manda confiança em 0–1', async () => {
    const { result } = envolver(() => useSalvarAvaliacaoDisc(CONTATO));
    result.current.mutate({
      d: 20, i: 85, s: 40, c: 60,
      metodo: 'manual', confianca: 0.8, interacoesAnalisadas: null, observacoes: '  ',
    });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(inserirRelacionamento).toHaveBeenCalledWith('disc_assessments', expect.objectContaining({
      contact_id: CONTATO,
      user_id: 'vendedor-1',
      d_score: 20, i_score: 85, s_score: 40, c_score: 60,
      primary_profile: 'I',
      secondary_profile: 'C',
      combined_profile: 'IC',
      confidence: 0.8,
      assessment_method: 'manual',
      is_current: true,
      notes: null,
    }));
  });

  it('vira a avaliação anterior para is_current false ANTES de inserir a nova', async () => {
    const ordem: string[] = [];
    vi.mocked(lerRelacionamento).mockResolvedValue([{
      id: 'anterior', contact_id: CONTATO, user_id: null,
      d_score: 1, i_score: 1, s_score: 1, c_score: 1,
      primary_profile: 'D', secondary_profile: null, combined_profile: null,
      confidence: 0.5, assessment_method: 'manual', interactions_analyzed: null,
      notes: null, is_current: true, created_at: null,
    }]);
    vi.mocked(atualizarRelacionamento).mockImplementation(async () => { ordem.push('update'); return {}; });
    vi.mocked(inserirRelacionamento).mockImplementation(async () => { ordem.push('insert'); return {}; });

    const { result } = envolver(() => useSalvarAvaliacaoDisc(CONTATO));
    result.current.mutate({ d: 70, i: 10, s: 10, c: 10, metodo: 'manual', confianca: 1, interacoesAnalisadas: null, observacoes: '' });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(atualizarRelacionamento).toHaveBeenCalledWith('disc_assessments', 'anterior', { is_current: false });
    expect(ordem).toEqual(['update', 'insert']);
  });
});

describe('Estilo de comunicação gravado em contact_communication_style', () => {
  it('grava os valores que generate_rapport_suggestions sabe interpretar', async () => {
    const { result } = envolver(() => useSalvarEstiloComunicacao(CONTATO));
    result.current.mutate({
      ritmo: 'fast', tom: 'formal', detalhe: 'low', decisao: 'directive',
      prefereDados: true, prefereHistorias: false, prefereVisual: false,
      palavrasFrequentes: ['prazo'], expressoesFavoritas: [],
      gatilhosDeEngajamento: ['resultado'], gatilhosDeDesengajamento: ['concorrente'],
      confianca: 80,
    });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(inserirRelacionamento).toHaveBeenCalledWith('contact_communication_style', expect.objectContaining({
      pace: 'fast',
      tone: 'formal',
      detail_preference: 'low',
      decision_style: 'directive',
      prefers_data: true,
      disengagement_triggers: ['concorrente'],
      is_current: true,
    }));
  });
});

describe('Nota de satisfação gravada em satisfaction_scores', () => {
  it.each([
    [10, 'promoter'],
    [7, 'passive'],
    [3, 'detractor'],
  ])('deriva nps_category para a nota %i', async (nota, categoria) => {
    const { result } = envolver(() => useSalvarNotaSatisfacao(CONTATO));
    result.current.mutate({
      geral: 90, produto: null, atendimento: null, suporte: null,
      nps: nota, comentario: '', sugestoes: [], tipoPesquisa: 'nps', canal: 'whatsapp', empresaId: null,
    });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(inserirRelacionamento).toHaveBeenCalledWith('satisfaction_scores', expect.objectContaining({
      overall_score: 90,
      nps_score: nota,
      nps_category: categoria,
    }));
  });
});

describe('Health score do cliente', () => {
  it('chama calculate_client_health_score e lê a única linha devolvida', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue([{
      contact_id: CONTATO,
      health_score: 73,
      health_status: 'good',
      components: { engagement: 80, recency: 60, satisfaction: 50, growth: 70, days_since_contact: 12 },
      risk_alerts: ['Satisfação abaixo da média'],
      opportunities: ['Manter acompanhamento regular'],
    }]);

    const { result } = envolver(() => useCalcularHealthScore(CONTATO));
    result.current.mutate();
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(chamarRpcRelacionamento).toHaveBeenCalledWith('calculate_client_health_score', { p_contact_id: CONTATO });
    expect(result.current.data?.health_score).toBe(73);
    expect(result.current.data?.components.satisfaction).toBe(50);
  });

  it('não quebra quando a função não devolve linha', async () => {
    vi.mocked(chamarRpcRelacionamento).mockResolvedValue([]);
    const { result } = envolver(() => useCalcularHealthScore(CONTATO));
    result.current.mutate();
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toBeNull();
  });
});

describe('Mensagem de erro das guardas do banco', () => {
  it('mostra o motivo quando o contato não é da carteira', () => {
    expect(mensagemDeErroRelacionamento({
      code: '42501',
      message: 'Unauthorized: contact x does not belong to the current user',
    })).toBe('Este contato não é da sua carteira.');
  });

  it('mostra o motivo quando tentou agir por outro usuário', () => {
    expect(mensagemDeErroRelacionamento({
      code: '42501',
      message: 'Unauthorized: cannot perform operations on behalf of another user',
    })).toBe('Não é possível executar em nome de outro usuário.');
  });

  it('distingue falta de GRANT de falta de permissão na regra', () => {
    // Enquanto 20261209160000 não for aplicada, as quatro funções consertadas respondem assim.
    expect(mensagemDeErroRelacionamento({
      code: '42501',
      message: 'permission denied for function suggest_triggers_for_contact',
    })).toBe('Este recurso ainda não foi liberado no banco. Fale com quem administra o sistema.');
  });

  it('42501 sem motivo conhecido continua genérico', () => {
    expect(mensagemDeErroRelacionamento({ code: '42501', message: 'permission denied for table x' }))
      .toBe('Permissão negada para esta operação.');
  });

  it('cai no texto padrão para erro que não é da regra', () => {
    expect(mensagemDeErroRelacionamento({ code: '08006', message: 'connection failure' }))
      .toBe('Não foi possível concluir. Tente novamente.');
  });
});
