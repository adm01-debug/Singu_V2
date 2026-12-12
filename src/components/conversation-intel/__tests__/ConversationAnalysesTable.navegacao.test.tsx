import { describe, expect, it } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import { MemoryRouter, useLocation } from 'react-router-dom';
import { ConversationAnalysesTable } from '../ConversationAnalysesTable';

function Localizacao() {
  const loc = useLocation();
  return <div data-testid="loc">{`${loc.pathname}${loc.search}`}</div>;
}

const rows = [{
  id: 'analise-1',
  interaction_id: 'int-777',
  coaching_score: 80,
  sentiment_overall: 'positive',
  talk_ratio_rep: 45,
  analyzed_at: '2026-12-10T12:00:00.000Z',
  topics: [{ label: 'Preço' }],
  interactions: { title: 'Call de descoberta', type: 'call' },
}];

// IA_I-062: a tabela levava para /interacoes/<id>, rota que não existe no router
// (só /interacoes). O clique caía em 404; deve abrir a interação via ?focus=.
describe('ConversationAnalysesTable — navegação', () => {
  it('abre a interação pelo parâmetro focus em vez de rota inexistente', () => {
    render(
      <MemoryRouter initialEntries={['/conversation-intelligence']}>
        <ConversationAnalysesTable rows={rows} />
        <Localizacao />
      </MemoryRouter>,
    );

    fireEvent.click(screen.getByText('Call de descoberta'));

    expect(screen.getByTestId('loc').textContent).toBe('/interacoes?focus=int-777');
  });

  it('o botão Visualizar usa o mesmo destino', () => {
    render(
      <MemoryRouter initialEntries={['/conversation-intelligence']}>
        <ConversationAnalysesTable rows={rows} />
        <Localizacao />
      </MemoryRouter>,
    );

    fireEvent.click(screen.getByRole('button', { name: 'Visualizar' }));

    expect(screen.getByTestId('loc').textContent).toBe('/interacoes?focus=int-777');
  });
});
