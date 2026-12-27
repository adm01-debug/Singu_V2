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
  filtros: [] as Array<{ status: string; busca: string; pagina: number; fila?: boolean }>,
  gestor: false,
  semFator: false,
  naoContatar: vi.fn(),
  correcoes: [] as Array<{ id: string; lead_id: string; campo: string; valor_novo: string }>,
  decidirCorrecao: vi.fn(),
  contato: null as Record<string, string> | null,
  acao: vi.fn(),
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

vi.mock('@/hooks/useFilaDeLeads', async () => ({
  ...(await vi.importActual<typeof import('@/hooks/useFilaDeLeads')>('@/hooks/useFilaDeLeads')),
  useGestorDeLeads: () => ({ gestor: mocks.gestor, faltaSegundoFator: mocks.semFator }),
  useDecidirNaoContatar: () => ({ mutate: mocks.naoContatar, isPending: false }),
  useCorrecoesDoLead: () => ({ data: mocks.correcoes, isError: false }),
  useDecidirCorrecao: () => ({ mutate: mocks.decidirCorrecao, isPending: false }),
  useContatoDoLead: () => ({ data: mocks.contato, isError: false }),
  useVendedoresParaLead: () => ({ data: [{ id: 'v1', nome: 'Vendedora Um' }], isLoading: false, isError: false }),
  useAcaoDaFila: () => ({ mutate: mocks.acao, isPending: false }),
}));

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
  meu: true, nomeInformado: 'Zé da Silva', abreContato: true, entrada: null,
};

const NA_FILA: LeadLinha = {
  ...LEAD, meu: false, nomeInformado: 'Joana',
  entrada: {
    origemSistema: 'site', leadCaptadoId: 'ped-1', semVendedor: true, vendedorNome: null,
    naFilaDesde: '2026-12-01T13:00:00Z', motivoFila: 'sem_vendedor', prazoEm: '2026-12-01T14:00:00Z', cidade: null,
    naoQuerMensagem: true, naoContatar: { id: 'nc1', situacao: 'a_confirmar' }, pendencias: ['empresa no cadastro'], divergencias: ['telefone'],
  },
};

function montar(rota = '/leads') {
  return render(<MemoryRouter initialEntries={[rota]}><Leads /></MemoryRouter>);
}

beforeEach(() => {
  vi.clearAllMocks();
  mocks.filtros = [];
  mocks.gestor = false;
  mocks.semFator = false;
  mocks.contato = null;
  mocks.correcoes = [];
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

  it('a correção da pessoa só muda o cadastro quando quem cuida do contato confirma', async () => {
    mocks.correcoes = [{ id: 'cor1', lead_id: 'l1', campo: 'telefone', valor_novo: '44988880000' }];
    mocks.estado = { ...mocks.estado, leads: [{ ...NA_FILA, meu: true }], total: 1 };
    montar('/leads');
    expect(screen.getByText('44988880000')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Confirmado: atualizar o cadastro' }));
    expect(mocks.decidirCorrecao).toHaveBeenCalledWith({ id: 'cor1', situacao: 'confirmada' });
  });

  it('quem atende o lead sem ser dono do contato vê a correção, sem poder confirmar', () => {
    mocks.correcoes = [{ id: 'cor1', lead_id: 'l1', campo: 'telefone', valor_novo: '44988880000' }];
    mocks.estado = { ...mocks.estado, leads: [{ ...NA_FILA, meu: true, abreContato: false }], total: 1 };
    montar('/leads');
    expect(screen.getByText('Quem cuida do contato confirma.')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /Confirmado: atualizar/ })).not.toBeInTheDocument();
  });

  it('o gestor abre a fila pelo aviso, vê o que falta e entrega a um vendedor', async () => {
    mocks.gestor = true;
    mocks.estado = { ...mocks.estado, leads: [NA_FILA], total: 1 };
    montar('/leads?fila=1');

    expect(mocks.filtros.at(-1)?.fila).toBe(true);
    expect(screen.getByText('Sem vendedor na carteira')).toBeInTheDocument();
    expect(screen.getByText(/Distribuir: atrasado há/)).toBeInTheDocument();
    expect(screen.getByText('Falta: empresa no cadastro.')).toBeInTheDocument();
    expect(screen.getByText(/Não bate com o cadastro: telefone.*Joana/)).toBeInTheDocument();
    expect(screen.getByText('Pediu para não receber mensagens.')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Confirmado: não contatar' }));
    expect(mocks.naoContatar).toHaveBeenCalledWith({ id: 'nc1', situacao: 'valendo' });
    expect(screen.getByRole('link', { name: 'Ver o pedido no site' })).toHaveAttribute('href', expect.stringMatching(/pedido=ped-1$/));
    // o status é de quem atende: o gestor lê, não muda
    expect(screen.queryByRole('button', { name: 'Mudar status' })).not.toBeInTheDocument();

    expect(screen.getByRole('button', { name: 'Entregar' })).toBeDisabled();
    await userEvent.click(screen.getByLabelText('Vendedor para Zé da Silva'));
    await userEvent.click(await screen.findByRole('option', { name: 'Vendedora Um' }));
    await userEvent.click(screen.getByRole('button', { name: 'Entregar' }));
    expect(mocks.acao).toHaveBeenCalledWith({ tipo: 'distribuir', leadId: 'l1', vendedor: { id: 'v1', nome: 'Vendedora Um' } });
  });

  it('descartar exige o motivo; marcar fornecedor não; o engano volta para a fila', async () => {
    mocks.gestor = true;
    mocks.estado = { ...mocks.estado, leads: [NA_FILA], total: 1 };
    const { unmount } = montar('/leads?fila=1');
    await userEvent.click(screen.getByRole('button', { name: 'É fornecedor' }));
    expect(mocks.acao).toHaveBeenLastCalledWith({ tipo: 'triar', leadId: 'l1', destino: 'fornecedor' });
    await userEvent.click(screen.getByRole('button', { name: 'Descartar' }));
    expect(screen.getByRole('button', { name: 'Descartar' })).toBeDisabled();
    await userEvent.type(screen.getByLabelText('Motivo para descartar Zé da Silva'), 'propaganda');
    await userEvent.click(screen.getByRole('button', { name: 'Descartar' }));
    expect(mocks.acao).toHaveBeenLastCalledWith({ tipo: 'triar', leadId: 'l1', destino: 'sem_qualidade', motivo: 'propaganda' });
    unmount();

    mocks.estado = { ...mocks.estado, leads: [{ ...NA_FILA, status: 'desqualificado', entrada: { ...NA_FILA.entrada!, naFilaDesde: null, motivoFila: null } }] };
    montar();
    await userEvent.click(screen.getByRole('button', { name: 'É cliente: voltar para a fila' }));
    expect(mocks.acao).toHaveBeenLastCalledWith({ tipo: 'triar', leadId: 'l1', destino: 'cliente' });
  });

  it('quem recebeu o lead vê o comercial do cadastro, sem link para a ficha', () => {
    mocks.contato = { nome: 'Bia Lead', cargo: 'Compradora', empresa: 'Loja', telefone: '1133330009' };
    mocks.estado = { ...mocks.estado, leads: [{ ...NA_FILA, meu: true, abreContato: false }], total: 1 };
    montar();
    expect(screen.getByText('No cadastro: Bia Lead · Compradora · Loja · 1133330009')).toBeInTheDocument();
    expect(screen.queryByRole('link', { name: 'Zé da Silva' })).not.toBeInTheDocument();
  });

  it('administrador sem segundo fator é avisado e não vê a fila', () => {
    mocks.semFator = true;
    montar('/leads?fila=1');
    expect(screen.getByRole('link', { name: 'confirme o segundo fator' })).toHaveAttribute('href', '/seguranca');
    expect(mocks.filtros.at(-1)?.fila).toBe(false);
  });

  it('quem não é gestor não vê a fila, nem pelo endereço', () => {
    mocks.estado = { ...mocks.estado, leads: [NA_FILA], total: 1 };
    montar('/leads?fila=1');
    expect(mocks.filtros.at(-1)?.fila).toBe(false);
    expect(screen.queryByRole('button', { name: 'Para distribuir' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Entregar' })).not.toBeInTheDocument();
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
