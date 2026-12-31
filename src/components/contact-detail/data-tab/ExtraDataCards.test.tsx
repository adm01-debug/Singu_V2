import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { ContactOwnerCard } from './ExtraDataCards';

vi.mock('@/hooks/useContactDetail', () => ({}));

afterEach(cleanup);

const contato = (extra: Record<string, unknown>) => extra as never;

<<<<<<< HEAD
describe('cartao de origem do cadastro (vinculo legado importado)', () => {
  it('mostra o id importado quando o contato tem vinculo historico', () => {
    render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: 4710 })} />);
    expect(screen.getByText('Origem do cadastro')).toBeVisible();
    expect(screen.getByText('ID 4710')).toBeVisible();
||||||| 5a87a3c59
describe('cartao de vinculo legado (Bitrix24)', () => {
  it('mostra o id legado do Bitrix quando o contato tem vinculo historico', () => {
    render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: 4710 })} />);
    expect(screen.getByText('Vínculo legado (Bitrix24)')).toBeVisible();
    expect(screen.getByText('ID 4710')).toBeVisible();
=======
describe('cartao de responsavel do contato', () => {
  it('mostra o nome do responsavel quando o vinculo esta resolvido', () => {
    render(<ContactOwnerCard contact={contato({ user_id: 'u1', assigned_by_id: 7, assigned_by_name: 'Joana Prado' })} />);
    expect(screen.getByText('Responsável pelo contato')).toBeVisible();
    expect(screen.getByText('Joana Prado')).toBeVisible();
>>>>>>> origin/claude/lote5-restante-261229-1800
  });

<<<<<<< HEAD
  it('nao renderiza quando o contato nao tem vinculo importado nem responsavel', () => {
    const { container } = render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: null })} />);
||||||| 5a87a3c59
  it('nao renderiza quando o contato nunca teve vinculo com o Bitrix', () => {
    const { container } = render(<BitrixIntegrationCard contact={contato({ bitrix_contact_id: null })} />);
=======
  it('nao expoe o id legado do Bitrix quando o nome ainda nao foi resolvido', () => {
    render(<ContactOwnerCard contact={contato({ user_id: 'u1', assigned_by_id: 4710 })} />);
    expect(screen.getByText('Não identificado')).toBeVisible();
    expect(screen.queryByText(/4710/)).toBeNull();
  });

  it('nao renderiza quando o contato nunca teve vinculo nem origem legada', () => {
    const { container } = render(<ContactOwnerCard contact={contato({ bitrix_contact_id: null })} />);
>>>>>>> origin/claude/lote5-restante-261229-1800
    expect(container).toBeEmptyDOMElement();
  });
<<<<<<< HEAD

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
||||||| 5a87a3c59
});
=======
});
>>>>>>> origin/claude/lote5-restante-261229-1800
