import { describe, it, expect } from 'vitest';
import { toAnalyticsExportRows, calcChange } from '../analyticsData';

const stats = {
  totalInteractions: calcChange(10, 5),
  contatosAlcancados: calcChange(4, 4),
  taxaPositiva: calcChange(50, 80),
  recebidas: calcChange(3, 0),
};

describe('toAnalyticsExportRows (REV-034)', () => {
  it('monta uma linha por metrica de cada secao', () => {
    const linhas = toAnalyticsExportRows(
      'Ultimos 30 dias',
      stats,
      [{ date: '01/12', interactions: 7, newContacts: 2 }],
      [{ name: 'Positivo', value: 5, prevValue: 4 }],
      [{ channel: 'WhatsApp', sent: 8, received: 3, rate: 38 }],
      [{ metric: 'Taxa de resposta', value: 38 }],
    );

    // 4 indicadores + 1 ponto da serie + 1 sentimento + 1 canal + 1 eixo
    expect(linhas).toHaveLength(8);
    expect(linhas.map(l => l.secao)).toEqual([
      'Indicadores', 'Indicadores', 'Indicadores', 'Indicadores',
      'Evolucao', 'Sentimento', 'Canal', 'Engajamento',
    ]);
    expect(linhas[0]).toMatchObject({
      metrica: 'Total de interacoes', valor: 10, periodo_anterior: 5,
      variacao_pct: 100, periodo: 'Ultimos 30 dias',
    });
  });

  it('mantem as mesmas chaves em todas as linhas — exportToCSV tira o cabecalho de Object.keys(data[0])', () => {
    const linhas = toAnalyticsExportRows(
      '7 dias', stats,
      [{ date: '01/12', interactions: 1, newContacts: 1 }],
      [{ name: 'Neutro', value: 2 }],
      [{ channel: 'E-mail', sent: 1, received: 0, rate: 0 }],
      [{ metric: 'Consistencia', value: 10 }],
    );
    const esperadas = Object.keys(linhas[0]);
    for (const linha of linhas) expect(Object.keys(linha)).toEqual(esperadas);
  });

  it('sem dados, devolve apenas os 4 indicadores', () => {
    expect(toAnalyticsExportRows('7 dias', stats, [], [], [], [])).toHaveLength(4);
  });
});
