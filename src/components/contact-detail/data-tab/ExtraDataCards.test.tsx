import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { BitrixIntegrationCard } from './ExtraDataCards';

vi.mock('@/hooks/useContactDetail', () => ({}));

afterEach(cleanup);

const contato = (extra: Record<string, unknown>) => extra as never;

describe('cartao de origem do cadastro (vinculo legado importado)', () => {
  it('mostra o id importado quando o contato tem vinculo historico', () => {
    render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: 4710 })} />);
    expect(screen.getByText('Origem do cadastro')).toBeVisible();
    expect(screen.getByText('ID 4710')).toBeVisible();
  });

  it('nao renderiza quando o contato nao tem vinculo importado nem responsavel', () => {
    const { container } = render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: null })} />);
    expect(container).toBeEmptyDOMElement();
  });

  it('mostra o responsavel mesmo quando o contato nunca teve vinculo importado', () => {
    render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: null, assigned_by_id: 42 })} />);
    expect(screen.getByText('Origem do cadastro')).toBeVisible();
    expect(screen.getByText('Sem vínculo legado')).toBeVisible();
    expect(screen.getByText('42')).toBeVisible();
  });

  it('mostra o nome do responsavel quando o nome dele foi carregado', () => {
    render(<BitrixIntegrationCard contact={contato({ assigned_by_id: 42, assigned_by_name: 'Henrique Ferreira' })} />);
    expect(screen.getByText('Responsável')).toBeVisible();
    expect(screen.getByText('Henrique Ferreira')).toBeVisible();
    expect(screen.queryByText('42')).not.toBeInTheDocument();
  });
});
