import { render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { TrilhaAtividadesCard } from '@/components/atividades/TrilhaAtividadesCard';
import type { AtividadeRegistrada } from '@/hooks/useTrilhaAtividades';

const estado = vi.hoisted(() => ({
  data: undefined as AtividadeRegistrada[] | undefined,
  isLoading: false,
  isError: false,
  error: null as unknown,
}));

vi.mock('@/hooks/useTrilhaAtividades', () => ({
  useTrilhaAtividades: () => ({ ...estado, refetch: vi.fn(), isFetching: false }),
}));

const atividade = (over: Partial<AtividadeRegistrada> = {}): AtividadeRegistrada => ({
  id: 'a1',
  tipo: 'contact_updated',
  descricao: 'Telefone alterado',
  criada_em: new Date().toISOString(),
  autor_id: 'u1',
  autor_nome: 'Ana',
  entidade: 'contact',
  entidade_id: 'c1',
  entidade_nome: 'Fulano',
  motivo: null,
  quantidade_registros: null,
  ...over,
});

const escopo = { tipo: 'cadastro', entidade: 'contact', entidadeId: 'c1' } as const;

beforeEach(() => {
  estado.data = undefined;
  estado.isLoading = false;
  estado.isError = false;
  estado.error = null;
});

describe('TrilhaAtividadesCard', () => {
  it('mostra o que foi registrado, com autor e rótulo em português', () => {
    estado.data = [atividade(), atividade({ id: 'a2', tipo: 'company_viewed', quantidade_registros: 12 })];
    render(<TrilhaAtividadesCard escopo={escopo} />);
    expect(screen.getByText('Contato alterado')).toBeTruthy();
    expect(screen.getByText('Empresa consultada')).toBeTruthy();
    expect(screen.getAllByText('Telefone alterado')).toHaveLength(2);
    expect(screen.getByText('12 registro(s)')).toBeTruthy();
    expect(screen.getAllByText(/Ana/)[0]).toBeTruthy();
  });

  it('mostra estado vazio quando nada foi registrado', () => {
    estado.data = [];
    render(<TrilhaAtividadesCard escopo={escopo} />);
    expect(screen.getByText(/Nada registrado ainda/)).toBeTruthy();
  });

  it('mostra o erro e o botão de tentar de novo', () => {
    estado.isError = true;
    estado.error = new Error('permissão negada');
    render(<TrilhaAtividadesCard escopo={escopo} />);
    expect(screen.getByText(/Não foi possível carregar a trilha/)).toBeTruthy();
    expect(screen.getByText('permissão negada')).toBeTruthy();
    expect(screen.getByRole('button', { name: /Tentar de novo/ })).toBeTruthy();
  });

  it('mostra carregando antes da resposta', () => {
    estado.isLoading = true;
    const { container } = render(<TrilhaAtividadesCard escopo={escopo} />);
    expect(container.querySelector('[aria-busy="true"]')).toBeTruthy();
  });

  it('usa o título informado', () => {
    estado.data = [];
    render(<TrilhaAtividadesCard escopo={{ tipo: 'global' }} titulo="Trilha de atividades e acessos" />);
    expect(screen.getByText('Trilha de atividades e acessos')).toBeTruthy();
  });
});
