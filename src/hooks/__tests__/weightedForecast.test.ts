import { describe, expect, it } from 'vitest';
import { summarizeForecast, type PipelineDeal } from '../usePipeline';

const deal = (over: Partial<PipelineDeal> & { status: string | null; pipeline_stage: string; valor: number; probabilidade: number }) => ({
  id: Math.random().toString(36).slice(2),
  titulo: 'Negócio',
  company_id: null,
  created_at: null,
  ...over,
}) as PipelineDeal;

describe('summarizeForecast', () => {
  it('deixa negócio ganho e perdido (status em português) fora do forecast', () => {
    const forecast = summarizeForecast([
      deal({ status: 'ganho', pipeline_stage: 'fechamento', valor: 10_000, probabilidade: 100 }),
      deal({ status: 'perdido', pipeline_stage: 'fechamento', valor: 5_000, probabilidade: 0 }),
      deal({ status: 'aberto', pipeline_stage: 'proposta', valor: 2_000, probabilidade: 50 }),
    ]);

    expect(forecast).toHaveLength(1);
    expect(forecast[0]).toMatchObject({ stage: 'proposta', count: 1, total_value: 2_000, weighted_value: 1_000, probability: 50 });
  });

  it('também trata o status legado em inglês como fechado', () => {
    const forecast = summarizeForecast([
      deal({ status: 'won', pipeline_stage: 'fechamento', valor: 7_000, probabilidade: 100 }),
      deal({ status: 'lost', pipeline_stage: 'fechamento', valor: 3_000, probabilidade: 40 }),
    ]);

    expect(forecast).toEqual([]);
  });

  it('agrupa por estágio, soma o ponderado e tira a probabilidade média', () => {
    const forecast = summarizeForecast([
      deal({ status: 'aberto', pipeline_stage: 'proposta', valor: 1_000, probabilidade: 20 }),
      deal({ status: 'negociando', pipeline_stage: 'proposta', valor: 3_000, probabilidade: 60 }),
      deal({ status: null, pipeline_stage: 'qualificacao', valor: 500, probabilidade: 10 }),
    ]);

    expect(forecast.map(item => item.stage)).toEqual(['proposta', 'qualificacao']);
    expect(forecast[0]).toMatchObject({ count: 2, total_value: 4_000, weighted_value: 2_000, probability: 40 });
    expect(forecast[1]).toMatchObject({ count: 1, total_value: 500, weighted_value: 50, probability: 10 });
  });
});
