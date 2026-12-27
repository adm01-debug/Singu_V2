import { cleanup, fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { CasoRevisaoCartao } from '../CasoRevisaoCartao';
import { nomeDoTipo, textoDoValor } from '../revisaoTextos';
import { CasoRevisaoSchema, type CasoRevisao } from '@/hooks/useFilaRevisao';

const mutate = vi.fn();
vi.mock('@/hooks/useFilaRevisao', async (importOriginal) => {
  const original = await importOriginal<typeof import('@/hooks/useFilaRevisao')>();
  return { ...original, useDecisaoRevisao: () => ({ mutate, isPending: false }) };
});

vi.mock('@/hooks/useRevisaoLead', () => ({
  TIPO_LEAD: 'lead_bitrix_vinculo', useHistoricoDoCaso: () => ({ data: undefined }), useDesfazerCaso: () => ({ mutate: vi.fn(), isPending: false }),
  useCandidatosDoCaso: vi.fn(), useEscolherNoCaso: vi.fn(), useNenhumServe: vi.fn(),
}));

const caso: CasoRevisao = CasoRevisaoSchema.parse({
  id: 'c1',
  tipo: 'lead_bitrix_vinculo',
  chave_origem: 'lead:123:empresa',
  origem: 'ligar_leads_bitrix',
  payload: {
    titulo: 'Lead 123 → Acme Brindes',
    motivo_texto: 'Empresa ligada só pelo domínio do e-mail',
    proposta: { Empresa: 'Acme Brindes', Ação: 'ligar empresa' },
    prova: { Domínio: 'acme.com.br', Fonte: ['dominio', 'media'] },
    referencias: { company_id: 'emp-1', contact_id: '' },
  },
  status: 'pendente',
  decidido_por: null,
  decidido_em: null,
  motivo: null,
  created_at: '2026-12-25T10:00:00Z',
});

function renderizar(c: CasoRevisao, podeDecidir = true) {
  render(<MemoryRouter><CasoRevisaoCartao caso={c} podeDecidir={podeDecidir} /></MemoryRouter>);
}

describe('Cartão da fila de revisão', () => {
  beforeEach(() => vi.clearAllMocks());
  afterEach(cleanup);

  it('mostra proposta e prova lado a lado e o link da empresa', () => {
    renderizar(caso);
    expect(screen.getByText('Proposta')).toBeInTheDocument();
    expect(screen.getByText('Prova')).toBeInTheDocument();
    expect(screen.getByText('Acme Brindes')).toBeInTheDocument();
    expect(screen.getByText('dominio, media')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Abrir empresa' })).toHaveAttribute('href', '/empresas/emp-1');
    expect(screen.queryByRole('link', { name: 'Abrir contato' })).not.toBeInTheDocument();
  });

  it('aprova direto e só recusa com motivo', () => {
    renderizar(caso);
    fireEvent.click(screen.getByRole('button', { name: /Aprovar/ }));
    expect(mutate).toHaveBeenCalledWith({ id: 'c1', decisao: 'aprovada' });

    fireEvent.click(screen.getByRole('button', { name: /Recusar/ }));
    const confirmar = screen.getAllByRole('button', { name: 'Recusar' }).at(-1)!;
    expect(confirmar).toBeDisabled();
    fireEvent.change(screen.getByLabelText('Motivo (obrigatório)'), { target: { value: 'Empresa errada' } });
    expect(confirmar).toBeEnabled();
    fireEvent.click(confirmar);
    expect(mutate).toHaveBeenLastCalledWith({ id: 'c1', decisao: 'recusada', motivo: 'Empresa errada' }, expect.anything());
  });

  it('quem não decide e caso já decidido não têm botões', () => {
    renderizar(caso, false);
    expect(screen.queryByRole('button', { name: /Aprovar/ })).not.toBeInTheDocument();
    cleanup();
    renderizar({ ...caso, status: 'recusada', decidido_por: 'u1', decidido_em: '2026-12-26T10:00:00Z', motivo: 'Empresa errada' });
    expect(screen.queryByRole('button', { name: /Aprovar/ })).not.toBeInTheDocument();
    expect(screen.getByText(/Motivo: Empresa errada/)).toBeInTheDocument();
  });
});

describe('Textos da fila de revisão', () => {
  it('nomeia tipos conhecidos e novos', () => {
    expect(nomeDoTipo('pa_nome_padrao')).toBe('Nome de PA');
    expect(nomeDoTipo('tipo_novo_qualquer')).toBe('Tipo novo qualquer');
  });
  it('resume valores do payload', () => {
    expect(textoDoValor(null)).toBe('');
    expect(textoDoValor(['a', '', 2])).toBe('a, 2');
    expect(textoDoValor({})).toBe('');
    expect(textoDoValor({ a: 1 })).toBe('{"a":1}');
  });

  it('avisa que aprovar junta as empresas só nos casos de cadastro repetido', () => {
    renderizar({ ...caso, tipo: 'cnpj_repetido', payload: { ...caso.payload, referencias: { company_id: 'emp-1', arquiva_id: 'emp-2' } } });
    expect(screen.getByText(/Aprovar arquiva a repetida/)).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Abrir a que seria arquivada' }).getAttribute('href')).toBe('/empresas/emp-2');
    cleanup();
    renderizar(caso);
    expect(screen.queryByText(/Aprovar arquiva/)).toBeNull();
  });
});
