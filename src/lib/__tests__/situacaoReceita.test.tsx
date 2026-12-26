import { describe, expect, it } from 'vitest';
import { render, screen } from '@testing-library/react';
import { FiscalDataCard } from '@/components/company-detail/profile/FiscalDataCard';
import { situacaoReceitaAtiva, textoSituacaoReceita } from '@/lib/situacaoReceita';

describe('situação na Receita', () => {
  it('reconhece ativa em qualquer caixa (o banco tem "Ativa" e "ATIVA")', () => {
    expect(situacaoReceitaAtiva('Ativa')).toBe(true);
    expect(situacaoReceitaAtiva('ATIVA')).toBe(true);
    expect(situacaoReceitaAtiva('Inapta')).toBe(false);
    expect(situacaoReceitaAtiva(null)).toBe(false);
  });

  it('encerrada mostra o motivo com a data, sem trocar o dia pelo fuso', () => {
    expect(textoSituacaoReceita('Baixada', '2024-03-01')).toBe('Baixada na Receita em 01/03/2024');
    expect(textoSituacaoReceita('INAPTA', null)).toBe('Inapta na Receita');
    expect(textoSituacaoReceita('ATIVA', '2005-11-03')).toBe('Ativa');
  });

  it('a ficha mostra a data da baixa', () => {
    render(<FiscalDataCard data={{ situacao_rf: 'Baixada', situacao_rf_data: '2024-03-01' }} />);
    expect(screen.getByText('Baixada na Receita em 01/03/2024')).toBeInTheDocument();
  });
});
