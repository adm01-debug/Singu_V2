import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { EmpresasDoContatoCard } from './EmpresasDoContatoCard';

const encerrar = vi.fn();
const vincular = vi.fn();
vi.mock('@/components/cadastro/EntityPicker', () => ({
  EntityPicker: ({ onChange, disabledIds }: { onChange: (v: { id: string; label: string }) => void; disabledIds: string[] }) => (
    <button type="button" data-ids={disabledIds.join(',')} onClick={() => onChange({ id: 'emp-3', label: 'Terceira' })}>escolher</button>
  ),
}));
vi.mock('@/hooks/useEntityRelationships', () => ({ useEndEntityRelationship: () => ({ mutate: encerrar, isPending: false }) }));
vi.mock('@/hooks/useEmpresaPapeis', () => ({
  useEmpresasDoContato: () => ({
    isLoading: false, isError: false, refetch: vi.fn(),
    data: [
      { vinculo_id: null, company_id: 'emp-1', empresa: 'Principal Ltda', papel: 'employee_of', cargo: 'Sócio', principal: true, desde: null, abre_ficha: true },
      { vinculo_id: 'v2', company_id: 'emp-2', empresa: 'Segunda Ltda', papel: 'employee_of', cargo: 'Compras', principal: false, desde: '2026-12-26', abre_ficha: true },
      { vinculo_id: 'v3', company_id: 'emp-9', empresa: 'Empresa de outra carteira', papel: 'buyer', cargo: null, principal: false, desde: null, abre_ficha: false },
    ],
  }),
  useVincularContato: () => ({ mutate: vincular, isPending: false }),
}));

describe('Empresas em que o contato atua', () => {
  beforeEach(() => vi.clearAllMocks());
  afterEach(cleanup);
  const abrir = () => render(<MemoryRouter><EmpresasDoContatoCard contactId="c1" /></MemoryRouter>);

  it('lista a principal e a ligada; só a ligada pode ser encerrada', () => {
    abrir();
    expect(screen.getByText('Principal')).toBeTruthy();
    expect(screen.queryByRole('button', { name: /Principal Ltda/ })).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Encerrar vínculo com Segunda Ltda' }));
    expect(encerrar).toHaveBeenCalledWith('v2');
  });

  it('liga a outra empresa com o cargo e não oferece as que já tem', () => {
    abrir();
    const escolher = screen.getByRole('button', { name: 'escolher' });
    expect(escolher.getAttribute('data-ids')).toBe('emp-1,emp-2,emp-9');
    expect((screen.getByRole('button', { name: 'Ligar' }) as HTMLButtonElement).disabled).toBe(true);
    fireEvent.click(escolher);
    fireEvent.change(screen.getByLabelText('Cargo nesta empresa'), { target: { value: 'Diretora' } });
    fireEvent.click(screen.getByRole('button', { name: 'Ligar' }));
    expect(vincular.mock.calls[0][0]).toEqual({ companyId: 'emp-3', cargo: 'Diretora' });
  });

  it('empresa de outra carteira aparece sem link, mas o vínculo pode ser encerrado', () => {
    abrir();
    expect(screen.queryByRole('link', { name: 'Empresa de outra carteira' })).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Encerrar vínculo com Empresa de outra carteira' }));
    expect(encerrar).toHaveBeenCalledWith('v3');
  });
});
