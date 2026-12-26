import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { PhonesCard } from './PhonesCard';

vi.mock('@/hooks/useContactValidationStatus', () => ({ useContactValidationStatus: () => ({ getPhone: () => undefined, isLoading: false }) }));
vi.mock('@/hooks/useEnrichmentSuite', () => ({ usePhoneValidator: () => ({ mutate: vi.fn(), isPending: false }) }));

const confirmar = vi.fn();
const fone = (id: string, numero: string, extra: object = {}) => ({ id, contact_id: 'c1', numero, phone_type: 'celular_corporativo', ...extra });

describe('Telefone da empresa', () => {
  beforeEach(() => vi.clearAllMocks());
  afterEach(cleanup);
  const abrir = () => render(
    <PhonesCard
      contactId="c1" copiedField={null} onCopy={vi.fn()} onNumeroDaEmpresa={confirmar}
      phones={[fone('t1', '14 99999-0001'), fone('t2', '14 99999-0002', { numero_da_empresa: true }), fone('t3', '14 99999-0003', { phone_type: 'celular_pessoal' })]}
    />,
  );

  it('confirma o que não estava confirmado e retira a confirmação do que estava', () => {
    abrir();
    fireEvent.click(screen.getByRole('button', { name: 'Confirmar que 14 99999-0001 é da empresa' }));
    expect(confirmar).toHaveBeenLastCalledWith('t1', true);
    expect(screen.getAllByText('Confirmado: da empresa')).toHaveLength(1);
    fireEvent.click(screen.getByRole('button', { name: 'Retirar a confirmação de que 14 99999-0002 é da empresa' }));
    expect(confirmar).toHaveBeenLastCalledWith('t2', false);
  });

  it('telefone pessoal não pode ser confirmado como da empresa', () => {
    abrir();
    expect(screen.queryByRole('button', { name: /14 99999-0003 é da empresa/ })).toBeNull();
  });
});
