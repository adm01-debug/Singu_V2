import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { ContactOwnerCard } from './ExtraDataCards';

vi.mock('@/hooks/useContactDetail', () => ({}));

afterEach(cleanup);

const contato = (extra: Record<string, unknown>) => extra as never;

describe('cartao de responsavel do contato', () => {
  it('mostra o nome do responsavel quando o vinculo esta resolvido', () => {
    render(<ContactOwnerCard contact={contato({ user_id: 'u1', assigned_by_id: 7, assigned_by_name: 'Joana Prado' })} />);
    expect(screen.getByText('Responsável pelo contato')).toBeVisible();
    expect(screen.getByText('Joana Prado')).toBeVisible();
  });

  it('nao expoe o id legado do Bitrix quando o nome ainda nao foi resolvido', () => {
    render(<ContactOwnerCard contact={contato({ user_id: 'u1', assigned_by_id: 4710 })} />);
    expect(screen.getByText('Não identificado')).toBeVisible();
    expect(screen.queryByText(/4710/)).toBeNull();
  });

  it('nao renderiza quando o contato nunca teve vinculo nem origem legada', () => {
    const { container } = render(<ContactOwnerCard contact={contato({ bitrix_contact_id: null })} />);
    expect(container).toBeEmptyDOMElement();
  });
});
