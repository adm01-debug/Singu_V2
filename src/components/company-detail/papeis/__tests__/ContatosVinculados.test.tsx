import { cleanup, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { ContatosVinculados } from '../ContatosVinculados';

const contatos = vi.fn();
vi.mock('@/hooks/useEmpresaPapeis', () => ({ useContatosVinculados: () => contatos() }));

const linha = (abre_ficha: boolean) => ({
  vinculo_id: `v-${abre_ficha}`, contact_id: 'c1', nome: 'Ana Prova', papel: 'employee_of', cargo: 'Compras',
  empresa: 'Principal Ltda', telefone: '14 99999-0000', email: 'ana@exemplo.invalid', desde: null, abre_ficha,
});

describe('Contatos ligados à empresa', () => {
  afterEach(cleanup);
  const abrir = () => render(<MemoryRouter><ContatosVinculados companyId="e1" /></MemoryRouter>);

  it('sem acesso próprio, mostra cargo, empresa e contato comercial, sem link para a ficha', () => {
    contatos.mockReturnValue({ data: [linha(false)], isError: false });
    abrir();
    expect(screen.queryByRole('link')).toBeNull();
    expect(screen.getByText('Ana Prova')).toBeTruthy();
    expect(screen.getByText('Também em Principal Ltda')).toBeTruthy();
    expect(screen.getByText('14 99999-0000 · ana@exemplo.invalid')).toBeTruthy();
  });

  it('com acesso próprio, o nome abre a ficha', () => {
    contatos.mockReturnValue({ data: [linha(true)], isError: false });
    abrir();
    expect(screen.getByRole('link', { name: 'Ana Prova' }).getAttribute('href')).toBe('/contatos/c1');
  });
});
