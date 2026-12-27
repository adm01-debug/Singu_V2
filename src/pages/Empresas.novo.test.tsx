import type { ReactNode } from 'react';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter, useNavigate } from 'react-router-dom';
import { describe, expect, it, vi } from 'vitest';
import Empresas from './Empresas';
import { empresaPelaUrl } from './empresas/empresaPelaUrl';

/**
 * UX-003 / ROT-16: "Nova empresa" no Ctrl+K navega para /empresas?novo=1.
 * Quando o usuário já está em /empresas a rota não remonta, então o parâmetro
 * tinha de ser lido por efeito — como inicializador de estado, a ação não
 * abria nada e o parâmetro era apagado em seguida pelo efeito da querystring.
 */
vi.mock('@/hooks/useCompanies', () => ({ useCompanies: () => ({
  companies: [], error: null, loading: false, isFetching: false, totalCount: 0,
  fetchCompanies: vi.fn(), setSearchTerm: vi.fn(), createCompany: vi.fn(),
  updateCompany: vi.fn(), deleteCompany: vi.fn(), fetchNextPage: vi.fn(),
  hasNextPage: false, isFetchingNextPage: false,
}) }));
vi.mock('@/hooks/useContacts', () => ({ useContacts: () => ({ contacts: [] }) }));
vi.mock('@/hooks/useInteractions', () => ({ useInteractions: () => ({ interactions: [] }) }));
vi.mock('@/hooks/useCompanyFilterOptions', () => ({ useCompanyFilterOptions: () => ({}) }));
vi.mock('@/hooks/useKeyboardShortcutsEnhanced', () => ({
  useListNavigation: () => ({ selectedIndex: -1 }), useKeyboardShortcutsEnhanced: vi.fn(),
}));
vi.mock('@/hooks/useSuccessCelebration', () => ({ useSuccessCelebration: () => ({ celebrate: vi.fn() }) }));
vi.mock('@/hooks/usePageTitle', () => ({ usePageTitle: vi.fn() }));
vi.mock('@/hooks/useActionToast', () => ({ useActionToast: () => ({ destructive: vi.fn() }) }));
vi.mock('@/hooks/useRestoreEntity', () => ({ useRestoreEntity: () => ({ restore: vi.fn() }) }));
vi.mock('@/hooks/useSavedViews', () => ({ useSavedViews: () => ({ views: [] }) }));
vi.mock('@/components/layout/AppLayout', () => ({ AppLayout: ({ children }: { children: ReactNode }) => <div>{children}</div> }));
vi.mock('@/components/layout/Header', () => ({ Header: () => <header /> }));
vi.mock('@/components/seo/SEOHead', () => ({ SEOHead: () => null }));
vi.mock('@/components/quick-actions/FloatingQuickActions', () => ({ FloatingQuickActions: () => null }));
vi.mock('@/components/forms/CompanyForm', () => ({
  CompanyForm: ({ preenchida }: { preenchida?: unknown }) => <div data-testid="form-empresa">{JSON.stringify(preenchida)}</div>,
}));
vi.mock('@/components/views/SavedViewsBar', () => ({ SavedViewsBar: () => null }));
vi.mock('@/components/companies/CompaniesExportButton', () => ({ CompaniesExportButton: () => null }));
vi.mock('@/components/companies/PipelineSummaryCard', () => ({ PipelineSummaryCard: () => null }));
vi.mock('@/components/companies/SocialMediaCoverageCard', () => ({ SocialMediaCoverageCard: () => null }));
vi.mock('./empresas/EmpresasContent', () => ({ EmpresasContent: () => <section /> }));

function AtalhoNovaEmpresa() {
  const navigate = useNavigate();
  return <button type="button" onClick={() => navigate('/empresas?novo=1')}>Nova empresa</button>;
}

describe('Abrir o formulário de nova empresa pela URL', () => {
  it('abre entrando de fora com ?novo=1', async () => {
    render(<MemoryRouter initialEntries={['/empresas?novo=1']}><Empresas /></MemoryRouter>);
    expect(await screen.findByTestId('form-empresa')).toBeInTheDocument();
  });

  it('abre também quando já se está em /empresas — a rota não remonta', async () => {
    render(
      <MemoryRouter initialEntries={['/empresas']}>
        <AtalhoNovaEmpresa />
        <Empresas />
      </MemoryRouter>,
    );
    expect(screen.queryByTestId('form-empresa')).toBeNull();
    await userEvent.click(screen.getByRole('button', { name: 'Nova empresa' }));
    expect(await screen.findByTestId('form-empresa')).toBeInTheDocument();
  });

  it('leva papel, nome e CNPJ do link para o formulário', async () => {
    render(<MemoryRouter initialEntries={['/empresas?novo=1&papel=fornecedor&nome=Gr%C3%A1fica+Nova&cnpj=12.345.678%2F0001-95']}><Empresas /></MemoryRouter>);
    expect(JSON.parse((await screen.findByTestId('form-empresa')).textContent ?? '')).toEqual({
      is_supplier: true, nome_crm: 'Gráfica Nova', cnpj: '12345678000195',
    });
  });
});

describe('empresaPelaUrl', () => {
  const ler = (q: string) => empresaPelaUrl(new URLSearchParams(q));

  it('ignora o que não reconhece: papel de fora da lista, CPF e campo que o link não pode mexer', () => {
    expect(ler('novo=1')).toBeNull();
    expect(ler('novo=1&papel=dono&cnpj=12345678901&nome=%20%20')).toBeNull();
    expect(ler('papel=constructor')).toBeNull();
    expect(ler('nome=Loja&status=inativo&matriz_id=x')).toEqual({ nome_crm: 'Loja' });
    expect(ler('papel=transportadora&cnpj=12abc34501de35')).toEqual({ is_carrier: true, cnpj: '12ABC34501DE35' });
  });
});
