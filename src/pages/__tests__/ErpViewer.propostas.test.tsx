import { render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { HelmetProvider } from 'react-helmet-async';
import { describe, expect, it, vi } from 'vitest';
import { queryExternalData } from '@/lib/externalData';
import ErpViewer from '../ErpViewer';

vi.mock('@/lib/externalData', () => ({ queryExternalData: vi.fn() }));

const PROPOSTA = {
  id: 'p1', numero: 'PROP-001', titulo: 'Brindes de fim de ano', status: 'sent', valor_total: 1500,
  validade_dias: 10, data_envio: '2026-03-05T12:00:00Z',
  company: { nome_crm: '', nome_fantasia: 'Acme Brindes', razao_social: 'Acme Ltda' },
};

describe('Aba Propostas do ERP', () => {
  it('mostra cliente, título e validade com as colunas reais de proposals', async () => {
    vi.mocked(queryExternalData).mockImplementation(async (query) => ({
      data: query.table === 'proposals' ? [PROPOSTA] : [], count: 1, error: null,
    }));
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    render(
      <HelmetProvider>
        <QueryClientProvider client={client}><MemoryRouter><ErpViewer /></MemoryRouter></QueryClientProvider>
      </HelmetProvider>,
    );
    await userEvent.click(screen.getByRole('tab', { name: /propostas/i }));
    const linha = (await screen.findByText('PROP-001')).closest('tr') as HTMLTableRowElement;
    expect(within(linha).getByText('Acme Brindes')).toBeInTheDocument();
    expect(within(linha).getByText('Brindes de fim de ano')).toBeInTheDocument();
    expect(within(linha).getByText('15/03/2026')).toBeInTheDocument();
    const consulta = vi.mocked(queryExternalData).mock.calls.map(([q]) => q).find((q) => q.table === 'proposals');
    expect(consulta?.select).toContain('company:companies(');
    client.clear();
  });
});
