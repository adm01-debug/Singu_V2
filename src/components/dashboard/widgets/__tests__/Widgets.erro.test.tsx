// A1-005: widgets com erro sumiam (return null). Agora precisam mostrar cartão com retry.
import { render, screen } from "@testing-library/react";
import { describe, it, expect, vi, beforeEach } from "vitest";

const refetch = vi.fn();
const est = vi.hoisted(() => ({ erro: true }));

vi.mock("@/hooks/useInstantKpis", () => ({
  useInstantKpis: () => ({ data: undefined, isLoading: false, error: est.erro ? new Error("boom") : null, refetch }),
}));
vi.mock("@/hooks/useDailySummary", () => ({
  useDailySummary: () => ({ data: undefined, isLoading: false, error: est.erro ? new Error("boom") : null, refetch }),
}));
vi.mock("@/hooks/useCompanyIntelligence", () => ({
  useStrategicAccounts: () => ({ data: undefined, isLoading: false, error: est.erro ? new Error("boom") : null, refetch }),
}));
vi.mock("@/hooks/useWeeklySummary", () => ({
  useWeeklySummary: () => ({ data: undefined, isLoading: false, error: est.erro ? new Error("boom") : null, refetch }),
}));
vi.mock("@/hooks/useInteractionsRpc", () => ({
  useActivityHeatmap: () => ({ data: undefined, isLoading: false, error: est.erro ? new Error("boom") : null, refetch }),
}));

import { ExecutiveKpisWidget } from "../ExecutiveKpisWidget";
import { DailySummaryWidget } from "../DailySummaryWidget";
import { StrategicAccountsWidget } from "../StrategicAccountsWidget";
import { WeeklySummaryWidget } from "../WeeklySummaryWidget";
import { ActivityHeatmapChart } from "@/components/interactions/ActivityHeatmapChart";

const widgets: Array<[string, () => JSX.Element]> = [
  ["KPIs Executivos", () => <ExecutiveKpisWidget />],
  ["Resumo do Dia", () => <DailySummaryWidget />],
  ["Contas Estratégicas", () => <StrategicAccountsWidget />],
  ["Resumo Semanal", () => <WeeklySummaryWidget />],
  ["Mapa de Atividade", () => <ActivityHeatmapChart />],
];

describe("widgets do painel — falha visível (A1-005)", () => {
  beforeEach(() => refetch.mockClear());

  it.each(widgets)("%s mostra cartão de erro com 'Tentar novamente'", (titulo, renderizar) => {
    est.erro = true;
    render(renderizar());
    expect(screen.getByText(titulo)).toBeInTheDocument();
    expect(screen.getByText("Não foi possível carregar agora.")).toBeInTheDocument();
    screen.getByRole("button", { name: /tentar novamente/i }).click();
    expect(refetch).toHaveBeenCalled();
  });
});
