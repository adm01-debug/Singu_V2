import { describe, it, expect, vi, beforeEach } from 'vitest';
import { act, renderHook, waitFor } from '@testing-library/react';
import { useContacts } from './useContacts';
import * as externalData from '@/lib/externalData';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import React from 'react';

// Mock dependencies
vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'test-user-id' } }),
}));

vi.mock('@/hooks/use-toast', () => ({
  useToast: () => ({ toast: vi.fn() }),
}));

vi.mock('@/hooks/useActivityLogger', () => ({
  useActivityLogger: () => ({ logActivity: vi.fn() }),
}));

vi.mock('@/lib/externalData', () => ({
  queryExternalData: vi.fn(),
  insertExternalData: vi.fn(),
  updateExternalData: vi.fn(),
  deleteExternalData: vi.fn(),
  updateExternalDataWithVersion: vi.fn(),
}));

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retry: false,
    },
  },
});

const wrapper = ({ children }: { children: React.ReactNode }) => (
  <QueryClientProvider client={queryClient}>
    {children}
  </QueryClientProvider>
);

describe('useContacts CRUD & Pagination', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    queryClient.clear();
  });

  it('should fetch first page of contacts (50 per page)', async () => {
    const mockData = Array.from({ length: 50 }, (_, i) => ({
      id: `id-${i}`,
      user_id: 'test-user-id',
      version: 1,
      first_name: `User ${i}`,
      last_name: 'Test',
      updated_at: new Date().toISOString(),
    }));

    vi.mocked(externalData.queryExternalData).mockResolvedValue({
      data: mockData,
      count: 100,
      error: null,
    });

    const { result } = renderHook(() => useContacts(), { wrapper });

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.contacts).toHaveLength(50);
    expect(result.current.hasMore).toBe(true);
    expect(externalData.queryExternalData).toHaveBeenCalledWith(expect.objectContaining({
      range: { from: 0, to: 49 }
    }));
  });

  it('should fetch every page when the consumer requires the full dataset', async () => {
    const firstPage = Array.from({ length: 500 }, (_, i) => ({
      id: `id-${i}`,
      user_id: 'test-user-id',
      version: 1,
      first_name: `User ${i}`,
      last_name: 'Test',
      updated_at: new Date().toISOString(),
    }));
    const secondPage = Array.from({ length: 30 }, (_, i) => ({
      id: `id-${i + 500}`,
      user_id: 'test-user-id',
      version: 1,
      first_name: `User ${i + 500}`,
      last_name: 'Test',
      updated_at: new Date().toISOString(),
    }));

    vi.mocked(externalData.queryExternalData)
      .mockResolvedValueOnce({ data: firstPage, count: 530, error: null })
      .mockResolvedValueOnce({ data: secondPage, count: null, error: null });

    const { result } = renderHook(
      () => useContacts(undefined, { fetchAll: true }),
      { wrapper },
    );

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.contacts).toHaveLength(530);
    expect(externalData.queryExternalData).toHaveBeenNthCalledWith(
      1,
      expect.objectContaining({ range: { from: 0, to: 499 } }),
    );
    expect(externalData.queryExternalData).toHaveBeenNthCalledWith(
      2,
      expect.objectContaining({ range: { from: 500, to: 999 } }),
    );
  });

  it('should stop the full-dataset loading state when a later page fails', async () => {
    const firstPage = Array.from({ length: 500 }, (_, i) => ({
      id: `id-${i}`,
      user_id: 'test-user-id',
      version: 1,
      first_name: `User ${i}`,
      last_name: 'Test',
      updated_at: new Date().toISOString(),
    }));

    vi.mocked(externalData.queryExternalData)
      .mockResolvedValueOnce({ data: firstPage, count: 1000, error: null })
      .mockResolvedValueOnce({
        data: null,
        count: null,
        error: new Error('segunda página indisponível'),
      });

    const { result } = renderHook(
      () => useContacts(undefined, { fetchAll: true }),
      { wrapper },
    );

    await waitFor(() => expect(result.current.error).toBeTruthy());

    expect(result.current.loading).toBe(false);
    expect(result.current.contacts).toHaveLength(500);
    expect(result.current.hasMore).toBe(true);
  });

  it('should not continue cached pagination while disabled', async () => {
    const firstPage = Array.from({ length: 50 }, (_, i) => ({
      id: `id-${i}`,
      user_id: 'test-user-id',
      version: 1,
      first_name: `User ${i}`,
      last_name: 'Test',
      updated_at: new Date().toISOString(),
    }));
    queryClient.setQueryData(
      ['contacts', '__all__', 'test-user-id', { pageSize: 500 }],
      {
        pages: [{ items: firstPage, totalCount: 100 }],
        pageParams: [0],
      },
    );

    const { result } = renderHook(
      () => useContacts(undefined, { enabled: false, fetchAll: true }),
      { wrapper },
    );

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.contacts).toHaveLength(50);
    expect(externalData.queryExternalData).not.toHaveBeenCalled();
  });

  it('não mistura no cache as páginas do fetchAll com as da listagem', async () => {
    const rows = Array.from({ length: 120 }, (_, i) => ({
      id: `id-${i}`, user_id: 'test-user-id', version: 1, first_name: `User ${i}`, last_name: 'Test',
    }));
    vi.mocked(externalData.queryExternalData).mockImplementation(async ({ range }) => (
      { data: rows.slice(range?.from, (range?.to ?? 0) + 1), count: rows.length, error: null }
    ));

    const lista = renderHook(() => useContacts(), { wrapper });
    await waitFor(() => expect(lista.result.current.contacts).toHaveLength(50));
    const completa = renderHook(() => useContacts(undefined, { fetchAll: true }), { wrapper });
    await waitFor(() => expect(completa.result.current.contacts).toHaveLength(120));

    expect(lista.result.current.contacts).toHaveLength(50);
    expect(vi.mocked(externalData.queryExternalData).mock.calls.map(([query]) => query.range))
      .toEqual([{ from: 0, to: 49 }, { from: 0, to: 499 }]);
  });

  it('vence a lista completa depois que a listagem grava um contato', async () => {
    const chaveCompleta = ['contacts', '__all__', 'test-user-id', { pageSize: 500 }];
    queryClient.setQueryData(chaveCompleta, { pages: [{ items: [], totalCount: 0 }], pageParams: [0] });
    vi.mocked(externalData.queryExternalData).mockResolvedValue({ data: [], count: 0, error: null });
    vi.mocked(externalData.insertExternalData).mockResolvedValue({
      data: { id: 'new-id', user_id: 'test-user-id', version: 1, first_name: 'John' },
      error: null,
    });

    const { result } = renderHook(() => useContacts(), { wrapper });
    await waitFor(() => expect(result.current.loading).toBe(false));
    await act(async () => { await result.current.createContact({ first_name: 'John' }); });

    expect(queryClient.getQueryState(chaveCompleta)?.isInvalidated).toBe(true);
  });

  it('should create a contact with mapped hobbies and interests', async () => {
    const newContact = {
      first_name: 'John',
      last_name: 'Doe',
      hobbies: ['Reading', 'Hiking'],
      interests: ['AI', 'Tech'],
      family_info: 'Married with 2 kids'
    };

    vi.mocked(externalData.insertExternalData).mockResolvedValue({
      data: { ...newContact, id: 'new-id', user_id: 'test-user-id', version: 1, updated_at: new Date().toISOString() },
      error: null,
    });

    const { result } = renderHook(() => useContacts(), { wrapper });
    
    await result.current.createContact(newContact);

    expect(externalData.insertExternalData).toHaveBeenCalledWith(
      'contacts',
      expect.objectContaining({
        first_name: 'John',
        hobbies: ['Reading', 'Hiking'],
        interests_array: ['AI', 'Tech'] // Mapped key
      })
    );
  });
});
