import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { fetchCompanyDedupRelations, useDedupEngine } from '../useDedupEngine';

const mocks = vi.hoisted(() => ({ from: vi.fn(), rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from, rpc: mocks.rpc } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));

function queryResult(data: unknown, error: Error | null = null) {
  const response = Promise.resolve({ data, error });
  const query = { select: vi.fn(), eq: vi.fn(), is: vi.fn(), order: vi.fn(), limit: vi.fn(), in: vi.fn(), gt: vi.fn(), then: response.then.bind(response) };
  for (const method of [query.select, query.eq, query.is, query.order, query.limit, query.in, query.gt]) method.mockReturnValue(query);
  return query;
}

beforeEach(() => {
  vi.resetAllMocks();
  mocks.rpc.mockResolvedValue({ data: [], error: null });
});

describe('Origem da deduplicação', () => {
  it.each(['contacts', 'companies'] as const)('exclui registros arquivados da consulta de %s', async entity => {
    const source = queryResult(entity === 'contacts'
      ? [{ id: 'contato-1', first_name: 'Ativo', last_name: null, email: null, phone: null, whatsapp: null, company_id: null }]
      : [{ id: 'empresa-1', nome_crm: 'Ativa', cnpj: null }]);
    mocks.from.mockImplementation(table => table === entity ? source : queryResult([]));
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const wrapper = ({ children }: { children: React.ReactNode }) =>
      React.createElement(QueryClientProvider, { client }, children);
    const { result } = renderHook(() => useDedupEngine(entity), { wrapper });

    await waitFor(() => expect(result.current.totalScanned).toBe(1));
    expect(source.eq).toHaveBeenCalledWith('user_id', 'usuario-1');
    expect(source.is).toHaveBeenCalledWith('deleted_at', null);
    client.clear();
  });
});

describe('Relações da deduplicação', () => {
  it('divide IDs em lotes, pagina relações e encontra o primário após a primeira página', async () => {
    const companies = Array.from({ length: 205 }, (_, index) => `empresa-${index}`);
    const firstEmails = queryResult(Array.from({ length: 500 }, (_, index) => ({ id: `email-${String(index).padStart(4, '0')}`, company_id: companies[0], email: `secundario${index}@example.test`, is_primary: false })));
    const primary = queryResult([{ id: 'email-0500', company_id: companies[0], email: 'primario@example.test', is_primary: true }]);
    const queries: ReturnType<typeof queryResult>[] = [];
    let emailCalls = 0;
    mocks.from.mockImplementation(table => {
      const query = table === 'company_emails' && ++emailCalls === 1 ? firstEmails
        : table === 'company_emails' && emailCalls === 2 ? primary : queryResult([]);
      queries.push(query);
      return query;
    });

    const result = await fetchCompanyDedupRelations(companies, 'usuario-1');
    expect(result.emails.get(companies[0])?.email).toBe('primario@example.test');
    expect(primary.gt).toHaveBeenCalledWith('id', 'email-0499');
    expect(queries.map(query => query.in.mock.calls[0][1].length)).toEqual([100, 100, 100, 100, 100, 5, 5]);
    for (const query of queries) expect(query.eq).toHaveBeenCalledWith('companies.user_id', 'usuario-1');
  });

  it('não ignora falha no lote seguinte nem retorna relações incompletas', async () => {
    const companies = Array.from({ length: 101 }, (_, index) => `empresa-${index}`);
    const failure = new Error('Segundo lote recusado');
    mocks.from.mockReturnValueOnce(queryResult([])).mockReturnValueOnce(queryResult([])).mockReturnValue(queryResult(null, failure));
    await expect(fetchCompanyDedupRelations(companies, 'usuario-1')).rejects.toBe(failure);
  });
});

describe('Cobertura do servidor', () => {
  function makeClient() {
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const wrapper = ({ children }: { children: React.ReactNode }) =>
      React.createElement(QueryClientProvider, { client }, children);
    return { client, wrapper };
  }

  it('inclui contatos que o servidor aponta como duplicados fora da amostra', async () => {
    mocks.rpc.mockResolvedValue({ data: [{ email: 'mesmo@example.test', cnt: 2, ids: ['contato-amostra', 'contato-fora'] }], error: null });
    const sample = queryResult([{ id: 'contato-amostra', first_name: 'Ana', last_name: null, email: 'mesmo@example.test', phone: null, whatsapp: null, company_id: null }]);
    const hydration = queryResult([{ id: 'contato-fora', first_name: 'Ana', last_name: 'Souza', email: 'mesmo@example.test', phone: null, whatsapp: null, company_id: null }]);
    let contactsCalls = 0;
    mocks.from.mockImplementation(table => {
      if (table !== 'contacts') return queryResult([]);
      contactsCalls += 1;
      return contactsCalls === 1 ? sample : hydration;
    });

    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => useDedupEngine('contacts'), { wrapper });

    await waitFor(() => expect(result.current.totalScanned).toBe(2));
    expect(mocks.rpc).toHaveBeenCalledWith('find_duplicate_contacts');
    expect(hydration.in).toHaveBeenCalledWith('id', ['contato-fora']);
    expect(hydration.eq).toHaveBeenCalledWith('user_id', 'usuario-1');
    expect(result.current.pairs).toHaveLength(1);
    client.clear();
  });

  it('inclui empresas agrupadas por CNPJ no servidor e mantém as relações', async () => {
    mocks.rpc.mockResolvedValue({ data: [{ cnpj: '12345678000199', count: 2, company_ids: ['empresa-a', 'empresa-b'] }], error: null });
    const sample = queryResult([{ id: 'empresa-a', nome_crm: 'Alfa Ltda', cnpj: '12345678000199' }]);
    const hydration = queryResult([{ id: 'empresa-b', nome_crm: 'Alfa Ltda', cnpj: '12345678000199' }]);
    const emailQuery = queryResult([{ id: 'email-1', company_id: 'empresa-b', email: 'contato@alfa.test', is_primary: true }]);
    let companyCalls = 0;
    mocks.from.mockImplementation(table => {
      if (table === 'companies') {
        companyCalls += 1;
        return companyCalls === 1 ? sample : hydration;
      }
      if (table === 'company_emails') return emailQuery;
      return queryResult([]);
    });

    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => useDedupEngine('companies'), { wrapper });

    await waitFor(() => expect(result.current.totalScanned).toBe(2));
    expect(mocks.rpc).toHaveBeenCalledWith('find_duplicate_companies_v2');
    expect(hydration.in).toHaveBeenCalledWith('id', ['empresa-b']);
    expect(result.current.pairs[0]?.reasons).toContain('CNPJ idêntico');
    expect(result.current.pairs[0]?.b.id).toBe('empresa-b');
    client.clear();
  });

  it('degrada para a amostra quando a RPC de duplicados falha', async () => {
    mocks.rpc.mockResolvedValue({ data: null, error: new Error('RPC indisponível') });
    const sample = queryResult([{ id: 'contato-1', first_name: 'Ana', last_name: null, email: null, phone: null, whatsapp: null, company_id: null }]);
    mocks.from.mockImplementation(() => sample);

    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => useDedupEngine('contacts'), { wrapper });

    await waitFor(() => expect(result.current.totalScanned).toBe(1));
    expect(result.current.error).toBeNull();
    client.clear();
  });
});
