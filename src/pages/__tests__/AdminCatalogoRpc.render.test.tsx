import { render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import type { RpcCatalogItem } from '@/hooks/useRpcCatalog';

const LEITURA: RpcCatalogItem = {
  nome: 'get_pipeline_summary',
  categoria: 'pipeline',
  argumentos: [{ nome: 'p_user_id', tipo: 'uuid', tem_default: true }],
  assinatura: 'p_user_id uuid DEFAULT NULL',
  tipo_retorno: 'jsonb',
  somente_leitura: true,
  security_definer: true,
  retorna_conjunto: false,
  comentario: null,
};

const MUTACAO: RpcCatalogItem = {
  ...LEITURA,
  nome: 'merge_companies',
  categoria: 'merge',
  somente_leitura: false,
  argumentos: [],
  assinatura: 'p_company_keep uuid, p_company_remove uuid',
};

vi.mock('@/hooks/useRpcCatalog', async (importOriginal) => {
  const real = (await importOriginal()) as Record<string, unknown>;
  return {
    ...real,
    useRpcCatalog: () => ({ data: [LEITURA, MUTACAO], isLoading: false, error: null }),
    useRunRpc: () => ({
      mutate: vi.fn(), reset: vi.fn(), isPending: false, isError: false, isSuccess: false,
      data: undefined, error: null,
    }),
  };
});
vi.mock('react-helmet-async', () => ({ Helmet: () => null }));

const { default: AdminCatalogoRpc } = await import('@/pages/AdminCatalogoRpc');

describe('AdminCatalogoRpc', () => {
  it('lista as funções do banco separando leitura de mutação', () => {
    render(<AdminCatalogoRpc />);

    expect(screen.getByText('get_pipeline_summary')).toBeInTheDocument();
    expect(screen.getByText('merge_companies')).toBeInTheDocument();
    expect(screen.getByText('leitura')).toBeInTheDocument();
    expect(screen.getByText('mutação')).toBeInTheDocument();
  });

  it('só habilita execução para função de leitura', () => {
    render(<AdminCatalogoRpc />);

    const executar = screen.getByTitle('Executar consulta');
    const bloqueada = screen.getByTitle('Função de mutação: use a tela do módulo correspondente');

    expect(executar).toBeEnabled();
    expect(bloqueada).toBeDisabled();
  });
});
