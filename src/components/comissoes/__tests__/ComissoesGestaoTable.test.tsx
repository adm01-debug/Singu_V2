import { cleanup, render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { ComissoesGestaoTable } from '../ComissoesGestaoTable';

/**
 * REV-002, parte 3. O que fica travado aqui é a máquina de estados dos botões:
 * approve_commission só aceita status 'pending' e pay_commission só 'approved'
 * (UPDATE ... AND status = <esperado>). Botão fora disso viraria 409 na cara do
 * gestor.
 */
const mocks = vi.hoisted(() => ({ lista: vi.fn(), aprovar: vi.fn(), pagar: vi.fn() }));
vi.mock('@/hooks/useComissoesGestao', async (importOriginal) => {
  const real = await importOriginal<typeof import('@/hooks/useComissoesGestao')>();
  return {
    ...real,
    useComissoesGestao: mocks.lista,
    useAprovarComissao: () => ({ mutate: mocks.aprovar, isPending: false }),
    usePagarComissao: () => ({ mutate: mocks.pagar, isPending: false }),
  };
});

const linha = (over: Record<string, unknown> = {}) => ({
  id: 'c1', user_id: 'u1', deal_id: 'd1', deal_value: 10000, commission_pct: 5,
  commission_value: 500, status: 'pending', approved_at: null, paid_at: null,
  created_at: '2026-12-01T10:00:00Z', vendedor: 'Ana Vendas', negocio: 'Brindes Acme',
  ...over,
});

beforeEach(() => {
  vi.clearAllMocks();
  mocks.lista.mockReturnValue({ data: [linha()], isLoading: false, isError: false, error: null, refetch: vi.fn() });
});
afterEach(cleanup);

describe('Comissões da equipe', () => {
  it('mostra vendedor, negócio e valores', () => {
    render(<ComissoesGestaoTable />);
    expect(screen.getByText('Ana Vendas')).toBeInTheDocument();
    expect(screen.getByText('Brindes Acme')).toBeInTheDocument();
    expect(screen.getByText(/R\$\s?500,00/)).toBeInTheDocument();
  });

  it('pendente oferece aprovar, e só aprovar', async () => {
    render(<ComissoesGestaoTable />);
    expect(screen.queryByRole('button', { name: 'Marcar como paga' })).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar' }));
    expect(mocks.aprovar).toHaveBeenCalledWith('c1');
  });

  it('aprovada oferece pagar, e só pagar', async () => {
    mocks.lista.mockReturnValue({
      data: [linha({ status: 'approved', approved_at: '2026-12-02T10:00:00Z' })],
      isLoading: false, isError: false, error: null, refetch: vi.fn(),
    });
    render(<ComissoesGestaoTable />);
    expect(screen.queryByRole('button', { name: 'Aprovar' })).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Marcar como paga' }));
    expect(mocks.pagar).toHaveBeenCalledWith('c1');
  });

  it('paga e cancelada não oferecem ação nenhuma', () => {
    mocks.lista.mockReturnValue({
      data: [linha({ id: 'c2', status: 'paid' }), linha({ id: 'c3', status: 'cancelled' })],
      isLoading: false, isError: false, error: null, refetch: vi.fn(),
    });
    render(<ComissoesGestaoTable />);
    expect(screen.queryByRole('button', { name: /Aprovar|Marcar como paga/ })).toBeNull();
    expect(screen.getByText('Paga')).toBeInTheDocument();
    expect(screen.getByText('Cancelada')).toBeInTheDocument();
  });

  it('erro da edge aparece com a mensagem dela e botão de tentar de novo', () => {
    mocks.lista.mockReturnValue({
      data: undefined, isLoading: false, isError: true,
      error: new Error('Só gestor ou administrador pode ver e liberar comissões da equipe'),
      refetch: vi.fn(),
    });
    render(<ComissoesGestaoTable />);
    expect(screen.getByText(/Só gestor ou administrador pode ver/)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /Tentar novamente/ })).toBeInTheDocument();
  });
});
