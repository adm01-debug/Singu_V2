import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { fetchCompanyDedupRelations, useDedupEngine } from '../useDedupEngine';
import { useMergeRecords } from '../useMergeRecords';

const mocks = vi.hoisted(() => ({ from: vi.fn(), merge: vi.fn() }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: mocks.merge }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));

function queryResult(data: unknown, error: Error | null = null) {
  const response = Promise.resolve({ data, error });
  const query = { select: vi.fn(), eq: vi.fn(), is: vi.fn(), order: vi.fn(), limit: vi.fn(), in: vi.fn(), gt: vi.fn(), then: response.then.bind(response) };
  for (const method of [query.select, query.eq, query.is, query.order, query.limit, query.in, query.gt]) method.mockReturnValue(query);
  return query;
}

beforeEach(() => {
  vi.resetAllMocks();
});

/** Tabela falsa com paginação por `id`: respeita `gt` e devolve no máximo `teto` linhas. */
function tabela(rows: { id: string }[], teto = 1000) {
  let after = '';
  let max = teto;
  const query = queryResult([]);
  query.gt.mockImplementation((_column: string, value: string) => { after = value; return query; });
  query.limit.mockImplementation((value: number) => { max = Math.min(value, teto); return query; });
  query.then = ((resolve, reject) => Promise.resolve({
    data: rows.filter(row => row.id > after).slice(0, max), error: null,
  }).then(resolve, reject)) as typeof query.then;
  return query;
}

function makeClient() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  const wrapper = ({ children }: { children: React.ReactNode }) =>
    React.createElement(QueryClientProvider, { client }, children);
  return { client, wrapper };
}

const contato = (id: string, extra: Record<string, unknown> = {}) => ({
  id, first_name: `Pessoa ${id}`, last_name: null, email: null, phone: null, whatsapp: null, company_id: null, ...extra,
});

describe('Origem da deduplicação', () => {
  it.each(['contacts', 'companies'] as const)('exclui registros arquivados da consulta de %s', async entity => {
    const rows = entity === 'contacts'
      ? [contato('contato-1')]
      : [{ id: 'empresa-1', nome_crm: 'Ativa', cnpj: null }];
    const source: ReturnType<typeof queryResult>[] = [];
    mocks.from.mockImplementation(table => {
      if (table !== entity) return queryResult([]);
      source.push(tabela(rows));
      return source[source.length - 1];
    });
    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => useDedupEngine(entity), { wrapper });

    await waitFor(() => expect(result.current.totalScanned).toBe(1));
    for (const query of source) {
      expect(query.eq).toHaveBeenCalledWith('user_id', 'usuario-1');
      expect(query.is).toHaveBeenCalledWith('deleted_at', null);
    }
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

describe('Cobertura da base inteira', () => {
  it('compara telefone de registros além dos 2.000 primeiros, mesmo com teto menor no servidor', async () => {
    const rows = Array.from({ length: 2300 }, (_, i) => contato(`c-${String(i).padStart(5, '0')}`));
    rows[3] = contato(rows[3].id, { first_name: 'Ana', phone: '(11) 98888-7777' });
    rows[2299] = contato(rows[2299].id, { first_name: 'Beatriz', whatsapp: '+55 11 98888-7777' });
    mocks.from.mockImplementation(() => tabela(rows, 500));

    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => useDedupEngine('contacts', 0.85), { wrapper });

    await waitFor(() => expect(result.current.totalScanned).toBe(2300), { timeout: 20000 });
    expect(result.current.pairs.filter(p => p.reasons.includes('Telefone similar')).map(p => [p.a.id, p.b.id]))
      .toContainEqual(['c-00003', 'c-02299']);
    client.clear();
  }, 30000);

  it('pagina empresas e mantém as relações', async () => {
    const rows = Array.from({ length: 1001 }, (_, i) => ({
      id: `e-${String(i).padStart(5, '0')}`, nome_crm: `${i}`, cnpj: null as string | null,
    }));
    rows[0].cnpj = rows[1000].cnpj = '12345678000199';
    mocks.from.mockImplementation(table => (table === 'companies' ? tabela(rows) : queryResult([])));

    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => useDedupEngine('companies'), { wrapper });

    await waitFor(() => expect(result.current.totalScanned).toBe(1001), { timeout: 20000 });
    expect(result.current.pairs[0]?.reasons).toContain('CNPJ idêntico');
    expect(result.current.pairs[0]?.b.id).toBe('e-01000');
    client.clear();
  }, 30000);

  it('depois de mesclar, tira o registro da análise sem baixar a base de novo', async () => {
    const [primaryId, secondaryId] = ['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002'];
    const rows = [primaryId, secondaryId].map(id => contato(id, { phone: '11988887777' }));
    mocks.from.mockImplementation(() => tabela(rows));
    mocks.merge.mockResolvedValue({
      data: { success: true, primary_id: primaryId, secondary_id: secondaryId }, error: null,
    });

    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => ({ dedup: useDedupEngine('contacts'), merge: useMergeRecords() }), { wrapper });

    await waitFor(() => expect(result.current.dedup.pairs).toHaveLength(1));
    const reads = mocks.from.mock.calls.length;
    await result.current.merge.mutateAsync({ entity: 'contacts', primaryId, secondaryId });

    await waitFor(() => expect(result.current.dedup.pairs).toHaveLength(0));
    expect(result.current.dedup.totalScanned).toBe(1);
    expect(mocks.from).toHaveBeenCalledTimes(reads);
    client.clear();
  });

  it('expõe a falha de uma página em vez de analisar a base pela metade', async () => {
    const failure = new Error('Página recusada');
    mocks.from.mockReturnValueOnce(tabela([contato('c-1')])).mockReturnValue(queryResult(null, failure));

    const { client, wrapper } = makeClient();
    const { result } = renderHook(() => useDedupEngine('contacts'), { wrapper });

    await waitFor(() => expect(result.current.error).toBe(failure));
    expect(result.current.totalScanned).toBe(0);
    client.clear();
  });
});
