import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';
import { useBulkImport } from './useBulkImport';

/**
 * UX-010: a importação em massa não dava progresso nem permitia parar. Aqui
 * fica travado que o cancelamento acontece ENTRE lotes — o que já entrou no
 * banco continua lá — e que o resultado não posa de concluído.
 */
const mocks = vi.hoisted(() => ({
  parse: vi.fn(),
  insert: vi.fn(),
  success: vi.fn(),
  warning: vi.fn(),
  error: vi.fn(),
}));

vi.mock('papaparse', () => ({ default: { parse: mocks.parse } }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: () => ({ insert: mocks.insert }) },
}));
vi.mock('./useAuth', () => ({ useAuth: () => ({ user: { id: 'dono' } }) }));
vi.mock('sonner', () => ({ toast: { success: mocks.success, warning: mocks.warning, error: mocks.error } }));
vi.mock('@/hooks/useCompanies', () => ({ prepareCompanyWrite: vi.fn(), prepareCompanyRelations: vi.fn() }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: vi.fn() }));

const LINHAS = Array.from({ length: 120 }, (_, i) => ({ Nome: `Contato ${i + 1}` }));

let client: QueryClient;
const wrapper = ({ children }: { children: ReactNode }) => (
  <QueryClientProvider client={client}>{children}</QueryClientProvider>
);

beforeEach(() => {
  vi.clearAllMocks();
  client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  mocks.parse.mockImplementation((_arquivo: File, config: { complete: (r: unknown) => void }) => {
    config.complete({ data: LINHAS, meta: { fields: ['Nome'] } });
  });
});

describe('Cancelamento da importação em massa', () => {
  it('para no fim do lote, mantém o que gravou e marca o resultado como interrompido', async () => {
    const { result } = renderHook(() => useBulkImport('contacts'), { wrapper });
    act(() => { result.current.parseFile(new File(['x'], 'contatos.csv')); });

    // Cancela assim que o primeiro lote termina de gravar.
    mocks.insert.mockImplementation(async () => {
      result.current.cancelarImportacao();
      return { error: null };
    });

    let resultado: Awaited<ReturnType<typeof result.current.importMutation.mutateAsync>> | undefined;
    await act(async () => { resultado = await result.current.importMutation.mutateAsync(); });

    expect(mocks.insert).toHaveBeenCalledTimes(1);
    expect(resultado).toMatchObject({ total: 120, success: 50, cancelado: true });
    expect(mocks.success).not.toHaveBeenCalled();
    expect(mocks.warning).toHaveBeenCalledWith(
      'Importação interrompida: 50 de 120 registros foram gravados',
    );
  });

  it('sem cancelamento grava todos os lotes e informa o progresso', async () => {
    const { result } = renderHook(() => useBulkImport('contacts'), { wrapper });
    act(() => { result.current.parseFile(new File(['x'], 'contatos.csv')); });
    mocks.insert.mockResolvedValue({ error: null });

    let resultado: Awaited<ReturnType<typeof result.current.importMutation.mutateAsync>> | undefined;
    await act(async () => { resultado = await result.current.importMutation.mutateAsync(); });

    expect(mocks.insert).toHaveBeenCalledTimes(3);
    expect(resultado).toMatchObject({ total: 120, success: 120, cancelado: false });
    await waitFor(() => expect(result.current.progresso).toEqual({ processados: 120, total: 120 }));
    expect(mocks.success).toHaveBeenCalledWith('Importação concluída: 120/120 registros');
  });
});
