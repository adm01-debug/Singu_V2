import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { render, screen, fireEvent, waitFor, cleanup } from '@testing-library/react';
import { ProposalActions } from '../ProposalActions';
import type { StatusProposta } from '@/hooks/useContactProposals';

const enviar = vi.hoisted(() => vi.fn());
const responder = vi.hoisted(() => vi.fn());

vi.mock('@/hooks/useProposalActions', () => ({
  useEnviarProposta: () => ({ mutate: enviar, isPending: false }),
  useResponderProposta: () => ({ mutate: responder, isPending: false }),
}));

const proposta = (status: StatusProposta, deal_id: string | null = null) => ({
  id: '00000000-0000-0000-0000-00000000000p', status, deal_id,
});

describe('Ações de proposta (máquina de estados das RPCs)', () => {
  beforeEach(() => vi.clearAllMocks());
  afterEach(cleanup);

  it('rascunho só oferece Enviar — send_proposal exige status rascunho', () => {
    render(<ProposalActions proposal={proposta('rascunho')} />);
    expect(screen.getByRole('button', { name: /Enviar/ })).toBeTruthy();
    expect(screen.queryByRole('button', { name: /Aceitar/ })).toBeNull();
    expect(screen.queryByRole('button', { name: /Recusar/ })).toBeNull();
  });

  it.each<StatusProposta>(['enviada', 'visualizada'])('%s oferece Aceitar e Recusar, não Enviar', (status) => {
    render(<ProposalActions proposal={proposta(status)} />);
    expect(screen.getByRole('button', { name: /Aceitar/ })).toBeTruthy();
    expect(screen.getByRole('button', { name: /Recusar/ })).toBeTruthy();
    expect(screen.queryByRole('button', { name: /^Enviar/ })).toBeNull();
  });

  it.each<StatusProposta>(['aceita', 'rejeitada', 'expirada'])('%s não oferece ação nenhuma', (status) => {
    const { container } = render(<ProposalActions proposal={proposta(status)} />);
    expect(container.querySelectorAll('button')).toHaveLength(0);
  });

  it('Enviar chama send_proposal com o id da proposta', () => {
    render(<ProposalActions proposal={proposta('rascunho')} />);
    fireEvent.click(screen.getByRole('button', { name: /Enviar/ }));
    expect(enviar).toHaveBeenCalledWith('00000000-0000-0000-0000-00000000000p');
  });

  it('Recusar pede confirmação e manda o motivo digitado', async () => {
    render(<ProposalActions proposal={proposta('enviada', 'deal-1')} />);
    fireEvent.click(screen.getByRole('button', { name: /Recusar/ }));
    expect(await screen.findByText('Recusar esta proposta?')).toBeTruthy();
    expect(screen.getByText(/negócio vinculado passa a perdido/)).toBeTruthy();
    expect(responder).not.toHaveBeenCalled();
    fireEvent.change(screen.getByLabelText(/Motivo/), { target: { value: 'Preço acima do orçamento' } });
    fireEvent.click(screen.getByRole('button', { name: 'Recusar proposta' }));
    await waitFor(() => expect(responder).toHaveBeenCalledWith({
      proposalId: '00000000-0000-0000-0000-00000000000p', aceita: false, motivo: 'Preço acima do orçamento',
    }));
  });

  it('cancelar a confirmação não responde a proposta', async () => {
    render(<ProposalActions proposal={proposta('enviada')} />);
    fireEvent.click(screen.getByRole('button', { name: /Aceitar/ }));
    await screen.findByText('Aceitar esta proposta?');
    fireEvent.click(screen.getByRole('button', { name: 'Cancelar' }));
    await waitFor(() => expect(screen.queryByText('Aceitar esta proposta?')).toBeNull());
    expect(responder).not.toHaveBeenCalled();
  });

  it('a confirmação diz o efeito no negócio só quando existe negócio vinculado', async () => {
    render(<ProposalActions proposal={proposta('enviada')} />);
    fireEvent.click(screen.getByRole('button', { name: /Aceitar/ }));
    await screen.findByText('Aceitar esta proposta?');
    expect(screen.getByText(/Nenhum negócio está vinculado/)).toBeTruthy();
    cleanup();
    render(<ProposalActions proposal={proposta('enviada', 'deal-1')} />);
    fireEvent.click(screen.getByRole('button', { name: /Aceitar/ }));
    await screen.findByText('Aceitar esta proposta?');
    expect(screen.getByText(/negócio vinculado passa a ganho/)).toBeTruthy();
  });
});
