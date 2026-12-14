import { describe, expect, it } from "vitest";
import {
  categoriaPorProbabilidade,
  montarForecastsDoPeriodo,
  negocioAberto,
  negociosDoPeriodo,
  somarGanhosDoPeriodo,
  type NegocioDoPipeline,
  type PeriodoForecast,
} from "./forecastPipeline";

const periodo: PeriodoForecast = { id: "p1", period_start: "2026-12-01", period_end: "2026-12-31" };

const negocio = (over: Partial<NegocioDoPipeline>): NegocioDoPipeline => ({
  id: "d1",
  titulo: "Negócio",
  valor: 1000,
  status: "aberto",
  pipeline_stage: "proposta",
  probabilidade: 50,
  previsao_fechamento: "2026-12-20",
  contact_id: null,
  company_id: null,
  updated_at: "2026-12-10T10:00:00+00:00",
  closed_at: null,
  ...over,
});

describe("Pipeline de vendas no forecast (FNC-024)", () => {
  it("categoria sai da probabilidade do negócio", () => {
    expect(categoriaPorProbabilidade(90)).toBe("commit");
    expect(categoriaPorProbabilidade(50)).toBe("best_case");
    expect(categoriaPorProbabilidade(20)).toBe("pipeline");
    expect(categoriaPorProbabilidade(null)).toBe("best_case");
  });

  it("negócio ganho ou perdido não entra no forecast", () => {
    expect(negocioAberto({ status: "aberto" })).toBe(true);
    expect(negocioAberto({ status: null })).toBe(true);
    expect(negocioAberto({ status: "ganho" })).toBe(false);
    expect(negocioAberto({ status: "perdido" })).toBe(false);
  });

  it("só entram negócios com previsão de fechamento dentro do período", () => {
    const lista = [
      negocio({ id: "dentro" }),
      negocio({ id: "fora", previsao_fechamento: "2027-01-05" }),
      negocio({ id: "sem-data", previsao_fechamento: null }),
      negocio({ id: "ganho", status: "ganho" }),
    ];
    expect(negociosDoPeriodo(lista, periodo).map((n) => n.id)).toEqual(["dentro"]);
  });

  it("soma o ganho do período pelo fechamento real, ignorando aberto e outro período", () => {
    const lista = [
      negocio({ id: "g1", status: "ganho", valor: 1000, closed_at: "2026-12-05T12:00:00+00:00" }),
      negocio({ id: "g2", status: "ganho", valor: 500, closed_at: "2026-11-30T12:00:00+00:00" }),
      negocio({ id: "g3", status: "ganho", valor: 700, closed_at: null }),
      negocio({ id: "g4", status: "aberto", valor: 9999 }),
    ];
    expect(somarGanhosDoPeriodo(lista, periodo)).toBe(1000);
  });

  it("monta a linha com dono, período e valor do negócio", () => {
    const [linha] = montarForecastsDoPeriodo({ userId: "u1", periodo, negocios: [negocio({ valor: 2500, probabilidade: 85 })] });
    expect(linha).toMatchObject({
      user_id: "u1",
      deal_id: "d1",
      period_id: "p1",
      category: "commit",
      confidence_score: 85,
      forecasted_amount: 2500,
      forecasted_close_date: "2026-12-20",
      stage: "proposta",
      last_activity_at: "2026-12-10T10:00:00+00:00",
    });
  });

  it("valor nulo vira zero e probabilidade fora de 0-100 é limitada", () => {
    const [linha] = montarForecastsDoPeriodo({ userId: "u1", periodo, negocios: [negocio({ valor: null, probabilidade: 160 })] });
    expect(linha.forecasted_amount).toBe(0);
    expect(linha.confidence_score).toBe(100);
  });
});
