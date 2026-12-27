import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import type { LeadLinha } from '@/hooks/useLeads';

const mocks = vi.hoisted(() => ({
  mutate: vi.fn(),
  recarregar: vi.fn(),
  estado: {
    leads: [] as LeadLinha[],
    total: 0,
    paginas: 1,
    carregando: false,
    atualizando: false,
    erro: null as unknown,
  },
  filtros: [] as Array<{ status: string; busca: string; pagina: number }>,
}));

vi.mock('@/hooks/useLeads', async () => {
  const real = await vi.importActual<typeof import('@/hooks/useLeads')>('@/hooks/useLeads');
  return {
    ...real,
    useLeads: (filtro: { status: string; busca: string; pagina: number }) => {
      mocks.filtros.push(filtro);
      return { ...mocks.estado, recarregar: mocks.recarregar };
    },
    useAtualizarStatusLead: () => ({ mutate: mocks.mutate, isPending: false, variables: undefined }),
  };
});

import Leads from './Leads';

// jsdom não implementa a API de pointer capture nem scrollIntoView, de que o Select do Radix precisa.
type ElementoDeTeste = Element & {
  hasPointerCapture: () => boolean;
  setPointerCapture: () => void;
  releasePointerCapture: () => void;
  scrollIntoView: () => void;
};
const proto = Element.prototype as ElementoDeTeste;
proto.hasPointerCapture = () => false;
proto.setPointerCapture = () => { /* noop */ };
proto.releasePointerCapture = () => { /* noop */ };
proto.scrollIntoView = () => { /* noop */ };

const LEAD: LeadLinha = {
  id: 'l1', codigo: 'B24-46294', status: 'novo',
  empresaNome: 'Padaria do Zé', empresaCnpj: null,
  contatoNome: 'Zé da Silva', contatoEmail: 'ze@exemplo.com', contatoTelefone: '4499990000',
  origem: 'WhatsApp', etapa: 'Novo Lead', temperatura: 'morno', score: 0, valorEstimado: null,
  companyId: 'empresa-1', contactId: 'contato-1',
  criadoEm: '2026-12-08T13:17:41+00:00', ultimoContatoEm: null, motivoDesqualificacao: null,
  meu: true, nomeInformado: 'Zé da Silva', entrada: null,
};

function montar() {
  return render(<MemoryRouter><Leads /></MemoryRouter>);
}

beforeEach(() => {
  vi.clearAllMocks();
  mocks.filtros = [];
  mocks.estado = { leads: [], total: 0, paginas: 1, carregando: false, atualizando: false, erro: null };
});

describe('Tela de leads', () => {
  it('mostra o lead com nome, origem e link para as fichas', () => {
    mocks.estado = { ...mocks.estado, leads: [LEAD], total: 1 };
    montar();

    expect(screen.getByRole('heading', { name: 'Leads' })).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Zé da Silva' })).toHaveAttribute('href', '/contatos/contato-1');
    expect(screen.getByRole('link', { name: 'Padaria do Zé' })).toHaveAttribute('href', '/empresas/empresa-1');
    expect(screen.getByText(/Origem: WhatsApp/)).toBeInTheDocument();
    expect(screen.getByText('B24-46294')).toBeInTheDocument();
  });

  it('mudar o status chama a gravação com o novo status', async () => {
    mocks.estado = { ...mocks.estado, leads: [LEAD], total: 1 };
    montar();

    await userEvent.click(screen.getByRole('button', { name: 'Mudar status' }));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Contatado' }));
    expect(mocks.mutate).toHaveBeenCalledWith({ id: 'l1', status: 'contatado' });
  });

  it('o filtro de status volta para a primeira página', async () => {
    mocks.estado = { ...mocks.estado, leads: [LEAD], total: 60, paginas: 3 };
    montar();

    await userEvent.click(screen.getByRole('button', { name: 'Próxima' }));
    await waitFor(() => expect(mocks.filtros.at(-1)?.pagina).toBe(1));

    await userEvent.click(screen.getByLabelText('Filtrar por status'));
    await userEvent.click(await screen.findByRole('option', { name: 'Qualificado' }));
    await waitFor(() => expect(mocks.filtros.at(-1)).toMatchObject({ status: 'qualificado', pagina: 0 }));
  });

  it('a busca chega ao hook depois do debounce', async () => {
    mocks.estado = { ...mocks.estado, leads: [LEAD], total: 1 };
    montar();

    await userEvent.type(screen.getByLabelText('Buscar leads'), 'padaria');
    await waitFor(() => expect(mocks.filtros.at(-1)?.busca).toBe('padaria'), { timeout: 2000 });
  });

  it('mostra o estado de erro com botão de tentar de novo', async () => {
    mocks.estado = { ...mocks.estado, erro: new Error('falhou') };
    montar();

    expect(screen.getByText('Não foi possível carregar os leads.')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Tentar de novo' }));
    expect(mocks.recarregar).toHaveBeenCalled();
  });

  it('diferencia lista vazia de filtro sem resultado', async () => {
    const { unmount } = montar();
    expect(screen.getByText('Nenhum lead captado até agora.')).toBeInTheDocument();
    unmount();

    mocks.estado = { ...mocks.estado, leads: [] };
    montar();
    await userEvent.type(screen.getByLabelText('Buscar leads'), 'xyz');
    await waitFor(() => expect(screen.getByText('Nenhum lead com esse filtro.')).toBeInTheDocument(), { timeout: 2000 });
  });

  it('mostra o esqueleto enquanto carrega', () => {
    mocks.estado = { ...mocks.estado, carregando: true };
    const { container } = montar();
    expect(container.querySelector('[aria-busy="true"]')).not.toBeNull();
  });
});
