import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { AccessibleChart } from '../AccessibleChart';

const COLUMNS = [
  { key: 'month', label: 'Mes' },
  { key: 'total', label: 'Total' },
];

const DATA = [
  { month: 'Jan', total: 1200 },
  { month: 'Fev', total: 1350.5 },
  { month: 'Mar', total: null as unknown as number },
];

describe('AccessibleChart', () => {
  it('nomeia o grafico e expoe uma tabela equivalente', () => {
    render(
      <AccessibleChart title="Vendas por mes" summary="Total vendido em cada mes." data={DATA} columns={COLUMNS}>
        <div data-testid="visual-chart" />
      </AccessibleChart>,
    );

    expect(screen.getByRole('group', { name: 'Vendas por mes' })).toBeInTheDocument();
    expect(screen.getByRole('table')).toHaveAccessibleDescription('Total vendido em cada mes.');
    expect(screen.getByTestId('visual-chart').closest('[aria-hidden="true"]')).not.toBeNull();
  });

  it('formata numeros em pt-BR e marca ausencia de dado', () => {
    render(
      <AccessibleChart title="Vendas" data={DATA} columns={COLUMNS}>
        <div />
      </AccessibleChart>,
    );

    expect(screen.getByRole('rowheader', { name: 'Jan' })).toBeInTheDocument();
    expect(screen.getByText('1.200')).toBeInTheDocument();
    expect(screen.getByText('1.350,5')).toBeInTheDocument();
    expect(screen.getByText('\u2014')).toBeInTheDocument();
  });
});
