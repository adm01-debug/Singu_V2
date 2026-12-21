import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import {
  ActivityChart, ContactDistributionChart, RelationshipScoreChart, SentimentChart,
  RelationshipEvolutionChart, type ChartContact, type ChartInteraction,
} from '../DashboardCharts';

// framer-motion e recharts não desenham em jsdom sem tamanho; o que importa aqui
// é o texto: ou o número real, ou o aviso de "sem dado" — nunca série inventada.
vi.mock('framer-motion', () => ({
  motion: { div: ({ children }: { children: React.ReactNode }) => <div>{children}</div> },
}));

// jsdom não tem ResizeObserver e o ResponsiveContainer do recharts depende dele.
if (!('ResizeObserver' in globalThis)) {
  globalThis.ResizeObserver = class {
    observe() { /* noop */ }
    unobserve() { /* noop */ }
    disconnect() { /* noop */ }
  } as unknown as typeof ResizeObserver;
}

const agora = new Date();
const diasAtras = (dias: number) => new Date(agora.getTime() - dias * 86_400_000).toISOString();

const interacoes: ChartInteraction[] = [
  { created_at: diasAtras(1), type: 'email', sentiment: 'positive' },
  { created_at: diasAtras(2), type: 'call', sentiment: 'negative' },
  { created_at: diasAtras(3), type: 'meeting', sentiment: 'neutral' },
];

const contatos: ChartContact[] = [
  { role: 'buyer', relationship_score: 85, created_at: diasAtras(2), updated_at: diasAtras(1) },
  { role: 'manager', relationship_score: 30, created_at: diasAtras(4), updated_at: diasAtras(2) },
];

describe('Gráficos do dashboard sem dado no período', () => {
  it('atividades: avisa que não há interação em vez de mostrar a série fixa', () => {
    render(<ActivityChart period="7d" interactions={[]} />);
    expect(screen.getByText('Sem interação registrada no período')).toBeInTheDocument();
    expect(screen.queryByText(/e-mails$/)).not.toBeInTheDocument();
  });

  it('distribuição de contatos: avisa em vez de mostrar os papéis fixos', () => {
    render(<ContactDistributionChart contacts={[]} />);
    expect(screen.getByText('Sem contato cadastrado para distribuir')).toBeInTheDocument();
    expect(screen.queryByText('Proprietário')).not.toBeInTheDocument();
    expect(screen.queryByText('Comprador')).not.toBeInTheDocument();
  });

  it('scores: avisa em vez de mostrar os grupos fixos e não inventa variação', () => {
    render(<RelationshipScoreChart period="30d" contacts={[]} />);
    expect(screen.getByText('Sem contato com score para agrupar')).toBeInTheDocument();
    expect(screen.queryByText(/excelentes/)).not.toBeInTheDocument();
  });

  it('sentimento: avisa em vez de mostrar a série fixa', () => {
    render(<SentimentChart period="7d" interactions={[]} />);
    expect(screen.getByText('Sem sentimento registrado no período')).toBeInTheDocument();
  });

  it('evolução do relacionamento: avisa quando nenhum contato foi atualizado', () => {
    render(<RelationshipEvolutionChart period="7d" contacts={[]} />);
    expect(screen.getByText('Sem contatos atualizados no período')).toBeInTheDocument();
  });
});

describe('Gráficos do dashboard com dado real', () => {
  it('atividades: a tabela acessível traz a contagem das interações carregadas', () => {
    render(<ActivityChart period="7d" interactions={interacoes} />);
    expect(screen.queryByText('Sem interação registrada no período')).not.toBeInTheDocument();
    expect(screen.getByRole('figure', { name: 'Atividades reais do período' })).toBeInTheDocument();
    // 3 interações em 3 dias distintos: cada linha da tabela soma 1 atividade.
    expect(screen.getAllByText('1e / 0r / 0l').length).toBeGreaterThan(0);
  });

  it('distribuição: usa os papéis dos contatos carregados', () => {
    render(<ContactDistributionChart contacts={contatos} />);
    expect(screen.getByText('Comprador')).toBeInTheDocument();
    expect(screen.getByText('Gerente')).toBeInTheDocument();
    expect(screen.queryByText('Proprietário')).not.toBeInTheDocument();
  });

  it('scores: mostra a contagem de excelentes, sem comparação inventada', () => {
    render(<RelationshipScoreChart period="30d" contacts={contatos} />);
    const rotulo = screen.getByText('excelentes');
    expect(rotulo.previousSibling).toHaveTextContent('1');
  });
});
