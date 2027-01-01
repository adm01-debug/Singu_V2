import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const m = vi.hoisted(() => ({ rpc: vi.fn(), historico: [] as unknown[], toast: { success: vi.fn(), warning: vi.fn(), error: vi.fn() } }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { rpc: m.rpc, from: () => { const q = { select: () => q, eq: () => q, order: () => Promise.resolve({ data: m.historico, error: null }) }; return q; } },
}));
vi.mock('sonner', () => ({ toast: m.toast }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('@/hooks/useActionToast', () => ({ useActionToast: () => m.toast }));
vi.mock('@/components/cadastro/EntityPicker', () => ({ EntityPicker: ({ label }: { label: string }) => <span>{label}</span> }));

import { CasoRevisaoSchema } from '@/hooks/useFilaRevisao';
import { CasoRevisaoCartao } from '../CasoRevisaoCartao';
import { pareceDivulgacao } from '../revisaoTextos';

const base = {
  id: 'c1', tipo: 'lead_bitrix_vinculo', chave_origem: 'lead:9:revisao:empresa_telefone', origem: 'x', status: 'pendente', decidido_por: null, decidido_em: null, motivo: null,
  created_at: '2026-12-26T10:00:00Z', payload: { titulo: 'Lead 9', motivo_revisao: 'empresa_telefone_em_vrios_registros', prova: { Telefones: '1' } },
};
const abre = (caso: object = {}) =>
  render(
    <QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}>
      <MemoryRouter><CasoRevisaoCartao podeDecidir caso={CasoRevisaoSchema.parse({ ...base, ...caso })} /></MemoryRouter>
    </QueryClientProvider>,
  );

describe('caso de lead na fila de revisão', () => {
  beforeEach(() => {
    m.historico = []; m.rpc.mockReset(); Object.values(m.toast).forEach((f) => f.mockReset());
    m.rpc.mockImplementation((nome: string) => Promise.resolve({ error: null, data: nome === 'revisao_lead_candidatos'
      ? [{ id: 'e1', nome: 'Matriz', detalhe: 'Cidade/SP', vendedor: 'Vendedora', por: ['telefone'], total: 12 }] : { status: 'success', lead_devolvido: true } }));
  });

  it('sem proposta não oferece aprovar às cegas: a pessoa escolhe, com volta', async () => {
    abre();
    expect(screen.queryByRole('button', { name: /Aprovar/ })).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Escolher qual é' }));
    expect(await screen.findByText(/Mostrando 1 de 12/)).toBeInTheDocument();
    expect(screen.getByText('Outra empresa')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Ligar a Matriz' }));
    await waitFor(() => expect(m.toast.success).toHaveBeenCalled());
    expect(m.rpc).toHaveBeenCalledWith('revisao_lead_vincular', { p_caso_id: 'c1', p_escolha: 'e1' });
    m.toast.success.mock.calls[0][1].action.onClick();
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('revisao_lead_desfazer', { p_caso_id: 'c1' }));
  });

  it('"nenhum destes" exige o motivo', async () => {
    abre();
    fireEvent.click(screen.getByRole('button', { name: 'Escolher qual é' }));
    fireEvent.click(await screen.findByRole('button', { name: 'Nenhum destes' }));
    const gravar = screen.getByRole('button', { name: 'Anotar e deixar na fila' });
    expect(gravar).toBeDisabled();
    fireEvent.change(screen.getByLabelText('Por que nenhum serve?'), { target: { value: 'é da contabilidade' } });
    fireEvent.click(gravar);
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('revisao_lead_nenhum', { p_caso_id: 'c1', p_motivo: 'é da contabilidade' }));
  });

  it('erro na busca não vira "ninguém combina"', async () => {
    m.rpc.mockResolvedValue({ data: null, error: { message: 'x', code: '42501' } });
    abre();
    fireEvent.click(screen.getByRole('button', { name: 'Escolher qual é' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível procurar');
    expect(screen.queryByText(/Ninguém combina/)).toBeNull();
  });

  it('com proposta, aprova ou escolhe outro, e avisa quando parece divulgação', () => {
    abre({ chave_origem: 'lead:9:contato:x', payload: { ...base.payload, motivo_revisao: 'contato_s_com_e_mail_sem_telefone', proposta: { Acao: 'criar contato' }, prova: { Lead: 'Serasa', Emails: 'serasa@novidades.serasa.com.br' } } });
    expect(screen.getByRole('button', { name: /Aprovar/ })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Escolher outro' })).toBeInTheDocument();
    expect(screen.getByRole('note')).toHaveTextContent('divulgação');
  });

  it('caso aprovado oferece a volta; caso já olhado mostra por quê', async () => {
    m.historico = [{ id: 'h1', acao: 'ligou', motivo: null, feito_em: '2026-12-27T10:00:00Z', desfeito_em: null }];
    const { unmount } = abre({ status: 'aprovada', decidido_por: 'u1', decidido_em: '2026-12-27T10:00:00Z' });
    fireEvent.click(await screen.findByRole('button', { name: 'Desfazer a ligação' }));
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('revisao_lead_desfazer', { p_caso_id: 'c1' }));
    unmount();
    m.historico = [{ id: 'h2', acao: 'nenhum', motivo: 'telefone antigo', feito_em: '2026-12-27T10:00:00Z', desfeito_em: null }];
    abre();
    expect(await screen.findByText('telefone antigo')).toBeInTheDocument();
  });

  it('reconhece divulgação sem acusar pessoa', () => {
    expect(pareceDivulgacao('Pinterest', 'x@reply.pinterest.com')).toBe(true);
    expect(pareceDivulgacao('Bruna Otoni', 'bruna@gmail.com')).toBe(false);
    expect(pareceDivulgacao('Bruna Otoni', 'bruna@acme.com.br')).toBe(false);
    expect(pareceDivulgacao(undefined, undefined)).toBe(false);
  });
});
