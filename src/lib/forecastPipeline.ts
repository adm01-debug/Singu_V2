// FNC-024: a tela de Forecasting nunca recebia negócio nenhum.
//
// `deal_forecasts` só era gravada pela análise de IA, e a análise de IA só
// recebia o que já estava em `deal_forecasts` — ciclo fechado: com a tabela
// vazia a tela ficava vazia para sempre e o botão "Re-analisar" desabilitado.
// Este módulo monta as linhas do forecast a partir dos negócios reais do
// pipeline (`public.deals`), para o período carregar sozinho ao ser criado.

/** Categorias aceitas pelo CHECK de `deal_forecasts.category`. */
export type CategoriaForecast = "commit" | "best_case" | "pipeline";

/** Status que significam negócio encerrado — os únicos que saem do forecast. */
const STATUS_FECHADOS = new Set(["ganho", "won", "perdido", "lost"]);

export interface NegocioDoPipeline {
  id: string;
  titulo: string | null;
  valor: number | null;
  status: string | null;
  pipeline_stage: string | null;
  probabilidade: number | null;
  previsao_fechamento: string | null;
  contact_id: string | null;
  company_id: string | null;
  updated_at: string | null;
  closed_at: string | null;
}

export interface PeriodoForecast {
  id: string;
  period_start: string;
  period_end: string;
}

export interface LinhaDealForecast {
  user_id: string;
  deal_id: string;
  deal_name: string | null;
  contact_id: string | null;
  company_id: string | null;
  period_id: string;
  category: CategoriaForecast;
  confidence_score: number;
  forecasted_amount: number;
  forecasted_close_date: string | null;
  stage: string | null;
  last_activity_at: string | null;
}

/**
 * Probabilidade do negócio define a categoria, como no padrão de forecast:
 * >= 80 é compromisso, >= 50 é melhor caso, o resto é pipeline.
 * Sem probabilidade informada assume 50 (neutro) e cai em melhor caso.
 */
export function categoriaPorProbabilidade(probabilidade: number | null | undefined): CategoriaForecast {
  const p = typeof probabilidade === "number" && Number.isFinite(probabilidade) ? probabilidade : 50;
  if (p >= 80) return "commit";
  if (p >= 50) return "best_case";
  return "pipeline";
}

/** Negócio aberto = ainda não ganho nem perdido (status nulo conta como aberto). */
export function negocioAberto(negocio: Pick<NegocioDoPipeline, "status">): boolean {
  const status = (negocio.status ?? "").trim().toLowerCase();
  return !STATUS_FECHADOS.has(status);
}

/**
 * Negócios abertos cuja previsão de fechamento cai dentro do período.
 * Comparação por string ISO (AAAA-MM-DD), que é como o Postgres devolve `date`.
 */
export function negociosDoPeriodo(
  negocios: NegocioDoPipeline[],
  periodo: Pick<PeriodoForecast, "period_start" | "period_end">,
): NegocioDoPipeline[] {
  return negocios.filter((negocio) => {
    const previsao = negocio.previsao_fechamento;
    if (!previsao) return false;
    if (!negocioAberto(negocio)) return false;
    return previsao >= periodo.period_start && previsao <= periodo.period_end;
  });
}

/**
 * Soma o que já foi ganho dentro do período.
 * `forecast_periods.actual_won_amount` nunca era escrito por ninguém: attainment
 * e gap da tela ficavam sempre contando ganho zero.
 */
export function somarGanhosDoPeriodo(
  negocios: NegocioDoPipeline[],
  periodo: Pick<PeriodoForecast, "period_start" | "period_end">,
): number {
  return negocios.reduce((total, negocio) => {
    const status = (negocio.status ?? "").trim().toLowerCase();
    if (status !== "ganho" && status !== "won") return total;
    const fechadoEm = negocio.closed_at;
    if (!fechadoEm) return total;
    const dia = fechadoEm.slice(0, 10);
    if (dia < periodo.period_start || dia > periodo.period_end) return total;
    return total + Number(negocio.valor ?? 0);
  }, 0);
}

/** Linhas prontas para upsert em `deal_forecasts` (conflito: deal_id + period_id). */
export function montarForecastsDoPeriodo(input: {
  userId: string;
  periodo: PeriodoForecast;
  negocios: NegocioDoPipeline[];
}): LinhaDealForecast[] {
  const { userId, periodo, negocios } = input;
  return negociosDoPeriodo(negocios, periodo).map((negocio) => {
    const probabilidade = typeof negocio.probabilidade === "number" && Number.isFinite(negocio.probabilidade)
      ? Math.min(100, Math.max(0, Math.round(negocio.probabilidade)))
      : 50;
    return {
      user_id: userId,
      deal_id: negocio.id,
      deal_name: negocio.titulo,
      contact_id: negocio.contact_id,
      company_id: negocio.company_id,
      period_id: periodo.id,
      category: categoriaPorProbabilidade(probabilidade),
      confidence_score: probabilidade,
      forecasted_amount: Number(negocio.valor ?? 0),
      forecasted_close_date: negocio.previsao_fechamento,
      stage: negocio.pipeline_stage,
      last_activity_at: negocio.updated_at,
    };
  });
}
