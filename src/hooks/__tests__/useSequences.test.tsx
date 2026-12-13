import { act, renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  useSequenceManualSteps,
  useSequencePausedEmails,
  useSequences,
} from '@/hooks/useSequences';

interface Resultado { data?: unknown; error?: unknown }

interface Construtor extends PromiseLike<Resultado> {
  select: () => Construtor;
  eq: () => Construtor;
  order: () => Construtor;
  limit: () => Construtor;
  range: () => Construtor;
  not: () => Construtor;
  in: () => Construtor;
  is: () => Construtor;
  insert: (values?: unknown) => Construtor;
  update: (values?: unknown) => Construtor;
  delete: () => Construtor;
  maybeSingle: () => Promise<Resultado>;
}

interface Chamada { tabela: string; operacao: string; valores?: unknown }

const state = vi.hoisted(() => ({
  user: { id: 'usuario-A' } as { id: string } | null,
  filas: {} as Record<string, Resultado[]>,
  chamadas: [] as Chamada[],
  rpc: vi.fn(),
  invalidar: vi.fn(),
  sucesso: vi.fn(),
  erro: vi.fn(),
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: state.user }) }));
vi.mock('sonner', () => ({ toast: { success: state.sucesso, error: state.erro } }));
vi.mock('@/lib/errorMessages', () => ({ parseApiError: (e: Error) => e?.message ?? 'erro' }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: state.rpc }));
vi.mock('@tanstack/react-query', async () => {
  const real = await vi.importActual<typeof import('@tanstack/react-query')>('@tanstack/react-query');
  return {
    ...real,
    useQueryClient: () => ({
      invalidateQueries: state.invalidar,
      setQueryData: vi.fn(),
      getQueryData: vi.fn(),
    }),
  };
});

function proxima(tabela: string): Resultado {
  const fila = state.filas[tabela] ?? [];
  return fila.shift() ?? { data: [], error: null };
}

function construtor(tabela: string): Construtor {
  const corrente: Construtor = {
    select: () => { state.chamadas.push({ tabela, operacao: 'select' }); return corrente; },
    eq: () => { state.chamadas.push({ tabela, operacao: 'eq' }); return corrente; },
    order: () => corrente,
    limit: () => corrente,
    range: () => corrente,
    not: () => corrente,
    in: () => corrente,
    is: () => corrente,
    insert: (values) => { state.chamadas.push({ tabela, operacao: 'insert', valores: values }); return corrente; },
    update: (values) => { state.chamadas.push({ tabela, operacao: 'update', valores: values }); return corrente; },
    delete: () => { state.chamadas.push({ tabela, operacao: 'delete' }); return corrente; },
    maybeSingle: () => Promise.resolve(proxima(tabela)),
    then: (ok, erro) => Promise.resolve(proxima(tabela)).then(ok, erro),
  };
  return corrente;
}

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: (tabela: string) => construtor(tabela) },
}));

function envolver() {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false, gcTime: 0 }, mutations: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={qc}>{children}</QueryClientProvider>
  );
}

const seqUuid = '11111111-1111-4111-8111-111111111111';
const passoUuid = '22222222-2222-4222-8222-222222222222';
const inscricaoUuid = '33333333-3333-4333-8333-333333333333';
const contatoUuid = '44444444-4444-4444-8444-444444444444';
const reciboUuid = '55555555-5555-4555-8555-555555555555';

beforeEach(() => {
  vi.clearAllMocks();
  state.user = { id: 'usuario-A' };
  state.filas = {};
  state.chamadas = [];
});

describe('useSequences', () => {
  it('lista as sequências do usuário', async () => {
    state.filas.sequences = [{ data: [{ id: seqUuid, name: 'Prospecção', status: 'active' }], error: null }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.loading).toBe(false));
    expect(result.current.sequences).toHaveLength(1);
    expect(result.current.sequences[0].name).toBe('Prospecção');
  });

  it('sem usuário não consulta e devolve lista vazia', async () => {
    state.user = null;
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.loading).toBe(false));
    expect(result.current.sequences).toEqual([]);
    expect(state.chamadas).toHaveLength(0);
  });

  it('expõe o erro de leitura', async () => {
    state.filas.sequences = [{ data: null, error: new Error('falha de rede') }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });

  it('cria sequência numerando passos e preenchendo padrões', async () => {
    state.filas.sequences = [{ data: { id: seqUuid, name: 'Nova' }, error: null }];
    state.filas.sequence_steps = [{ data: null, error: null }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await act(async () => {
      await result.current.createSequence({
        name: 'Nova',
        steps: [
          { step_order: 0, channel: 'email', delay_days: 1, delay_hours: 0, subject: '', message_template: 'Oi', notes: '' },
          { step_order: 0, channel: 'whatsapp', delay_days: 2, delay_hours: 3, subject: null, message_template: null, notes: 'ligar' },
        ],
      });
    });
    const insercaoPassos = state.chamadas.find(c => c.tabela === 'sequence_steps' && c.operacao === 'insert');
    expect(insercaoPassos?.valores).toEqual([
      expect.objectContaining({ step_order: 1, step_number: 1, subject: null, message_template: 'Oi', notes: null, condition_type: 'always', condition_wait_hours: 24 }),
      expect.objectContaining({ step_order: 2, step_number: 2, channel: 'whatsapp', message_template: null, notes: 'ligar' }),
    ]);
    expect(state.sucesso).toHaveBeenCalledWith('Sequência criada');
  });

  it('cria sequência sem passos sem tocar na tabela de passos', async () => {
    state.filas.sequences = [{ data: { id: seqUuid }, error: null }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await act(async () => {
      await result.current.createSequence({ name: 'Vazia', steps: [] });
    });
    expect(state.chamadas.some(c => c.tabela === 'sequence_steps')).toBe(false);
  });

  it('rejeita criação sem autenticação', async () => {
    state.user = null;
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await expect(result.current.createSequence({ name: 'X', steps: [] })).rejects.toThrow('Não autenticado');
  });

  it('avisa quando o insert não devolve a sequência', async () => {
    state.filas.sequences = [{ data: [], error: null }, { data: null, error: null }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.loading).toBe(false));
    await expect(result.current.createSequence({ name: 'X', steps: [] })).rejects.toThrow('Falha ao criar sequência');
    expect(state.erro).toHaveBeenCalled();
  });

  it('alterna status invertendo ativo e pausado', async () => {
    state.filas.sequences = [{ data: null, error: null }, { data: null, error: null }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await act(async () => {
      await result.current.toggleStatus({ id: seqUuid, status: 'active' });
      await result.current.toggleStatus({ id: seqUuid, status: 'paused' });
    });
    const atualizacoes = state.chamadas.filter(c => c.tabela === 'sequences' && c.operacao === 'update');
    expect(atualizacoes[0].valores).toEqual(expect.objectContaining({ status: 'paused' }));
    expect(atualizacoes[1].valores).toEqual(expect.objectContaining({ status: 'active' }));
    expect(state.sucesso).toHaveBeenCalledWith('Status atualizado');
  });

  it('usa mensagem própria quando a troca de status falha', async () => {
    state.filas.sequences = [{ data: [], error: null }, { data: null, error: new Error('negado') }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.loading).toBe(false));
    await expect(result.current.toggleStatus({ id: seqUuid, status: 'paused' })).rejects.toThrow('negado');
    expect(state.erro).toHaveBeenCalledWith('Erro ao atualizar status da sequência');
  });

  it('remove sequência e avisa', async () => {
    state.filas.sequences = [{ data: null, error: null }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await act(async () => { await result.current.deleteSequence(seqUuid); });
    expect(state.chamadas.some(c => c.tabela === 'sequences' && c.operacao === 'delete')).toBe(true);
    expect(state.sucesso).toHaveBeenCalledWith('Sequência removida');
  });

  it('avisa erro ao remover sequência', async () => {
    state.filas.sequences = [{ data: [], error: null }, { data: null, error: new Error('fk') }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.loading).toBe(false));
    await expect(result.current.deleteSequence(seqUuid)).rejects.toThrow('fk');
    expect(state.erro).toHaveBeenCalledWith('Erro ao remover sequência');
  });

  it('busca os passos de uma sequência', async () => {
    state.filas.sequence_steps = [{ data: [{ id: passoUuid, step_order: 1, channel: 'email' }], error: null }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    const passos = await result.current.fetchSteps(seqUuid);
    expect(passos).toHaveLength(1);
  });

  it('propaga erro ao buscar passos', async () => {
    state.filas.sequence_steps = [{ data: null, error: new Error('sem acesso') }];
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await expect(result.current.fetchSteps(seqUuid)).rejects.toThrow('sem acesso');
  });

  it('inscreve contato novo via RPC', async () => {
    state.rpc.mockResolvedValue({ data: { id: inscricaoUuid, created: true }, error: null });
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await act(async () => { await result.current.enrollContact({ sequenceId: seqUuid, contactId: contatoUuid }); });
    expect(state.rpc).toHaveBeenCalledWith('enroll_sequence_contact', { _sequence_id: seqUuid, _contact_id: contatoUuid });
    expect(state.sucesso).toHaveBeenCalledWith('Contato inscrito na sequência');
  });

  it('distingue contato que já estava inscrito', async () => {
    state.rpc.mockResolvedValue({ data: { id: inscricaoUuid, created: false }, error: null });
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await act(async () => { await result.current.enrollContact({ sequenceId: seqUuid, contactId: contatoUuid }); });
    expect(state.sucesso).toHaveBeenCalledWith('Contato já inscrito na sequência');
  });

  it('informa erro da inscrição', async () => {
    state.rpc.mockResolvedValue({ data: null, error: new Error('limite atingido') });
    const { result } = renderHook(() => useSequences(), { wrapper: envolver() });
    await expect(result.current.enrollContact({ sequenceId: seqUuid, contactId: contatoUuid })).rejects.toThrow('limite atingido');
    expect(state.erro).toHaveBeenCalled();
  });
});

describe('useSequenceManualSteps', () => {
  it('monta tarefas manuais válidas com nome do contato', async () => {
    state.filas.sequence_steps = [{ data: [{ id: passoUuid, step_order: 2, channel: 'whatsapp', notes: null, message_template: 'Olá' }], error: null }];
    state.filas.sequence_enrollments = [{ data: [{ id: inscricaoUuid, contact_id: contatoUuid, metadata: { pending_manual_step: { step_id: passoUuid, step_order: 2, channel: 'whatsapp' } } }], error: null }];
    state.filas.contacts = [{ data: [{ id: contatoUuid, first_name: 'Ana', last_name: 'Souza', email: 'ana@exemplo.com' }], error: null }];
    const { result } = renderHook(() => useSequenceManualSteps(seqUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    expect(result.current.data?.[0]).toEqual(expect.objectContaining({
      enrollmentId: inscricaoUuid, contactName: 'Ana Souza', email: 'ana@exemplo.com', instructions: 'Olá', valid: true,
    }));
  });

  it('marca como inválida a etapa de email e o contato ausente', async () => {
    state.filas.sequence_steps = [{ data: [{ id: passoUuid, step_order: 2, channel: 'email', notes: null, message_template: null }], error: null }];
    state.filas.sequence_enrollments = [{ data: [{ id: inscricaoUuid, contact_id: contatoUuid, metadata: { pending_manual_step: { step_id: passoUuid, step_order: 2, channel: 'email' } } }], error: null }];
    state.filas.contacts = [{ data: [], error: null }];
    const { result } = renderHook(() => useSequenceManualSteps(seqUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    expect(result.current.data?.[0]).toEqual(expect.objectContaining({ contactName: 'Contato indisponível', email: null, valid: false }));
  });

  it('recusa metadado de etapa manual fora do formato', async () => {
    state.filas.sequence_steps = [{ data: [], error: null }];
    state.filas.sequence_enrollments = [{ data: [{ id: inscricaoUuid, contact_id: contatoUuid, metadata: { pending_manual_step: {} } }], error: null }];
    const { result } = renderHook(() => useSequenceManualSteps(seqUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
    expect((result.current.error as Error).message).toBe('Etapa manual pendente com formato inválido');
  });

  it('não consulta sem identificador da sequência', async () => {
    const { result } = renderHook(() => useSequenceManualSteps(undefined), { wrapper: envolver() });
    await waitFor(() => expect(result.current.isLoading || result.current.isPending).toBe(true));
    expect(state.chamadas).toHaveLength(0);
  });

  it('confirma execução manual e invalida caches', async () => {
    state.rpc.mockResolvedValue({
      data: { enrollment_id: inscricaoUuid, step_order: 2, status: 'confirmed', already_confirmed: false }, error: null,
    });
    const { result } = renderHook(() => useSequenceManualSteps(seqUuid), { wrapper: envolver() });
    let resposta: unknown;
    await act(async () => {
      resposta = await result.current.confirm({ enrollmentId: inscricaoUuid, stepId: passoUuid, note: '  ligado  ' });
    });
    expect(resposta).toEqual(expect.objectContaining({ status: 'confirmed' }));
    expect(state.rpc).toHaveBeenCalledWith('confirm_sequence_manual_step', {
      p_enrollment_id: inscricaoUuid, p_step_id: passoUuid, p_note: 'ligado',
    });
    expect(state.sucesso).toHaveBeenCalledWith('Execução confirmada');
    expect(state.invalidar).toHaveBeenCalledTimes(3);
  });

  it('avisa quando a execução já havia sido confirmada', async () => {
    state.rpc.mockResolvedValue({
      data: { enrollment_id: inscricaoUuid, step_order: 2, status: 'confirmed', already_confirmed: true }, error: null,
    });
    const { result } = renderHook(() => useSequenceManualSteps(seqUuid), { wrapper: envolver() });
    await act(async () => {
      await result.current.confirm({ enrollmentId: inscricaoUuid, stepId: passoUuid });
    });
    expect(state.rpc).toHaveBeenCalledWith('confirm_sequence_manual_step', expect.objectContaining({ p_note: null }));
    expect(state.sucesso).toHaveBeenCalledWith('Execução já confirmada');
  });

  it('informa erro da confirmação', async () => {
    state.rpc.mockResolvedValue({ data: null, error: new Error('conflito') });
    const { result } = renderHook(() => useSequenceManualSteps(seqUuid), { wrapper: envolver() });
    await expect(result.current.confirm({ enrollmentId: inscricaoUuid, stepId: passoUuid })).rejects.toThrow('conflito');
    expect(state.erro).toHaveBeenCalled();
  });
});

describe('useSequencePausedEmails', () => {
  it('lista emails travados com retomada possível', async () => {
    state.filas.sequence_steps = [{ data: [{ step_order: 3, channel: 'email' }], error: null }];
    state.filas.sequence_enrollments = [{ data: [{ id: inscricaoUuid, contact_id: contatoUuid, current_step: 2, paused_at: '2026-12-01T10:00:00.000Z', paused_reason: 'Envio não confirmado; revise a integração antes de retomar' }], error: null }];
    state.filas.contacts = [{ data: [{ id: contatoUuid, first_name: 'Ana', last_name: null, email: 'ana@exemplo.com' }], error: null }];
    const { result } = renderHook(() => useSequencePausedEmails(seqUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    expect(result.current.data?.[0]).toEqual(expect.objectContaining({ contactName: 'Ana', currentStep: 2, valid: true }));
  });

  it('devolve lista vazia quando não há inscrição travada', async () => {
    state.filas.sequence_steps = [{ data: [], error: null }];
    state.filas.sequence_enrollments = [{ data: [], error: null }];
    const { result } = renderHook(() => useSequencePausedEmails(seqUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toEqual([]));
  });

  it('registra a retomada do email', async () => {
    state.rpc.mockResolvedValue({
      data: { enrollment_id: inscricaoUuid, receipt_id: reciboUuid, status: 'queued', already_resumed: false }, error: null,
    });
    const { result } = renderHook(() => useSequencePausedEmails(seqUuid), { wrapper: envolver() });
    await act(async () => {
      await result.current.resume({ enrollmentId: inscricaoUuid, currentStep: 2, pausedAt: '2026-12-01T10:00:00.000Z' });
    });
    expect(state.rpc).toHaveBeenCalledWith('resume_sequence_email', {
      p_enrollment_id: inscricaoUuid, p_current_step: 2, p_paused_at: '2026-12-01T10:00:00.000Z',
    });
    expect(state.sucesso).toHaveBeenCalledWith('Retomada registrada; aguardando processamento');
  });

  it('avisa retomada já registrada', async () => {
    state.rpc.mockResolvedValue({
      data: { enrollment_id: inscricaoUuid, receipt_id: reciboUuid, status: 'queued', already_resumed: true }, error: null,
    });
    const { result } = renderHook(() => useSequencePausedEmails(seqUuid), { wrapper: envolver() });
    await act(async () => {
      await result.current.resume({ enrollmentId: inscricaoUuid, currentStep: 2, pausedAt: '2026-12-01T10:00:00.000Z' });
    });
    expect(state.sucesso).toHaveBeenCalledWith('Solicitação de retomada já registrada');
  });

  it('recusa retomada confirmada para outra inscrição', async () => {
    state.rpc.mockResolvedValue({
      data: { enrollment_id: '99999999-9999-4999-8999-999999999999', receipt_id: reciboUuid, status: 'queued', already_resumed: false }, error: null,
    });
    const { result } = renderHook(() => useSequencePausedEmails(seqUuid), { wrapper: envolver() });
    await expect(result.current.resume({ enrollmentId: inscricaoUuid, currentStep: 2, pausedAt: '2026-12-01T10:00:00.000Z' }))
      .rejects.toThrow('Retomada confirmada para outra inscrição');
  });
});
