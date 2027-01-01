import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { PapeisDaEmpresaCard } from '../PapeisDaEmpresaCard';

const mutate = vi.fn();
const papeis = vi.fn();
vi.mock('../ContatosVinculados', () => ({ ContatosVinculados: () => null }));
vi.mock('@/hooks/useEmpresaPapeis', async (importOriginal) => ({
  ...(await importOriginal<typeof import('@/hooks/useEmpresaPapeis')>()),
  usePapeisDaEmpresa: () => papeis(),
  useDefinirPapel: () => ({ mutate, isPending: false }),
}));

const papel = (nome: string, encerrado_em: string | null = null) => ({
  id: nome, papel: nome, subtipo: null, iniciado_em: '2026-12-26T12:00:00Z', encerrado_em,
});
const com = (data: unknown[]) => papeis.mockReturnValue({ data, isLoading: false, isError: false, refetch: vi.fn() });

describe('Papéis da empresa', () => {
  beforeEach(() => vi.clearAllMocks());
  afterEach(cleanup);

  it('mostra vários papéis abertos ao mesmo tempo e ignora o encerrado', () => {
    com([papel('cliente'), papel('fornecedor'), papel('transportadora', '2026-12-26T13:00:00Z')]);
    render(<PapeisDaEmpresaCard companyId="e1" />);
    expect(screen.getByRole('switch', { name: /Cliente/ }).getAttribute('aria-checked')).toBe('true');
    expect(screen.getByRole('switch', { name: /Fornecedor/ }).getAttribute('aria-checked')).toBe('true');
    expect(screen.getByRole('switch', { name: /Transportadora/ }).getAttribute('aria-checked')).toBe('false');
  });

  it('uma empresa com cliente, fornecedor e transportadora marcados mantem os tres depois de recarregar', () => {
    com([papel('cliente'), papel('fornecedor'), papel('transportadora')]);
    const { unmount } = render(<PapeisDaEmpresaCard companyId="e1" />);
    for (const nome of [/Cliente/, /Fornecedor/, /Transportadora/]) {
      expect(screen.getByRole('switch', { name: nome }).getAttribute('aria-checked')).toBe('true');
    }
    unmount();
    render(<PapeisDaEmpresaCard companyId="e1" />);
    for (const nome of [/Cliente/, /Fornecedor/, /Transportadora/]) {
      expect(screen.getByRole('switch', { name: nome }).getAttribute('aria-checked')).toBe('true');
    }
  });

  it('só muda o papel depois de confirmar', () => {
    com([papel('cliente')]);
    render(<PapeisDaEmpresaCard companyId="e1" />);
    fireEvent.click(screen.getByRole('switch', { name: /Prestador/ }));
    expect(mutate).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole('button', { name: 'Confirmar' }));
    expect(mutate.mock.calls[0][0]).toEqual({ papel: 'prestador', ativo: true });
  });

  it('avisa quando não carrega, sem mostrar papel nenhum como desligado', () => {
    papeis.mockReturnValue({ data: undefined, isLoading: false, isError: true, refetch: vi.fn() });
    render(<PapeisDaEmpresaCard companyId="e1" />);
    expect(screen.getByRole('alert')).toBeTruthy();
    expect(screen.queryByRole('switch')).toBeNull();
  });
});
