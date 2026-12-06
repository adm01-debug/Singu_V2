import { describe, expect, it, vi } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';

const rpc = vi.fn();
vi.mock('@/lib/carteiraRpc', () => ({ callCarteiraRpc: (...args: unknown[]) => rpc(...args) }));

import { PesquisaExistenciaCard } from '@/components/carteira/PesquisaExistenciaCard';

function montar() {
  const qc = new QueryClient({ defaultOptions: { mutations: { retry: false } } });
  return render(
    <QueryClientProvider client={qc}><MemoryRouter><PesquisaExistenciaCard /></MemoryRouter></QueryClientProvider>,
  );
}

function pesquisar(termo: string) {
  fireEvent.change(screen.getByLabelText('CNPJ ou nome da empresa'), { target: { value: termo } });
  fireEvent.click(screen.getByRole('button', { name: /Pesquisar/ }));
}

describe('PesquisaExistenciaCard', () => {
  it('empresa de outro vendedor: só o veredito, com o CNPJ digitado', async () => {
    rpc.mockResolvedValueOnce({ status: 'success', tipo: 'CNPJ', cnpj: '22333444000155', resultados: [{ veredito: 'DE_OUTRO_VENDEDOR' }] });
    montar();
    pesquisar('22.333.444/0001-55');
    expect(await screen.findByText('De outro vendedor')).toBeInTheDocument();
    expect(screen.getByText('CNPJ pesquisado: 22.333.444/0001-55')).toBeInTheDocument();
    expect(screen.queryByRole('link', { name: /Abrir ficha/ })).toBeNull();
    expect(rpc).toHaveBeenCalledWith('carteira_pesquisar_existencia', { p_termo: '22.333.444/0001-55' });
  });

  it('empresa própria mostra o nome e o link para a ficha; não cadastrada oferece cadastro', async () => {
    rpc.mockResolvedValueOnce({ status: 'success', tipo: 'NOME', cnpj: null, resultados: [
      { veredito: 'SUA', company_id: 'c1', nome: 'Cooperativa Alfa' }, { veredito: 'FORA_DO_PERFIL' },
    ] });
    montar();
    pesquisar('Cooperativa');
    expect(await screen.findByText('Cooperativa Alfa')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: /Abrir ficha/ })).toHaveAttribute('href', '/empresas/c1');
    expect(screen.getByText('Já cadastrada, fora do perfil. Fale com o gestor.')).toBeInTheDocument();

    rpc.mockResolvedValueOnce({ status: 'success', tipo: 'CNPJ', cnpj: '99888777000100', resultados: [{ veredito: 'NAO_CADASTRADA' }] });
    pesquisar('99888777000100');
    expect(await screen.findByRole('link', { name: /Cadastrar na minha carteira/ })).toHaveAttribute('href', '/empresas?novo=1');
  });

  it('erro de validação do banco aparece em português', async () => {
    rpc.mockResolvedValueOnce({ status: 'error', code: 'LIMITE_CONSULTAS' });
    montar();
    pesquisar('Cooperativa');
    await waitFor(() => expect(screen.getByRole('alert')).toHaveTextContent('Limite de 30 consultas'));
  });
});
