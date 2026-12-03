import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { BitrixIntegrationCard } from './ExtraDataCards';

vi.mock('@/hooks/useContactDetail', () => ({}));

afterEach(cleanup);

const contato = (extra: Record<string, unknown>) => extra as never;

describe('cartao de integracao CRM', () => {
  it('mostra o id do Bitrix quando o contato ja foi enviado', () => {
    render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: 4710 })} />);
    expect(screen.getByText('Integração CRM')).toBeVisible();
    expect(screen.getByText('ID 4710')).toBeVisible();
  });

  it('nao renderiza quando o contato nunca teve vinculo com o Bitrix', () => {
    const { container } = render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: null })} />);
    expect(container).toBeEmptyDOMElement();
  });
});