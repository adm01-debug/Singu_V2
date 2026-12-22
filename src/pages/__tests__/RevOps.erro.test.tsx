// A1-004: quando compute_revops_kpis falhava, a tela ficava em skeleton para sempre.
import { render, screen } from "@testing-library/react";
import { MemoryRouter } from "react-router-dom";
import { HelmetProvider } from "react-helmet-async";
import { describe, it, expect, vi } from "vitest";

const estado = vi.hoisted(() => ({ isError: false, isLoading: false, refetch: vi.fn() }));

vi.mock("@/hooks/useRevOps", () => ({
  useRevOpsKPIs: () => ({ data: estado.isError ? undefined : {}, isLoading: estado.isLoading, isError: estado.isError, refetch: estado.refetch }),
  useTriggerRevOpsSnapshot: () => ({ mutate: vi.fn(), isPending: false }),
}));

vi.mock("@/components/ui/skeleton", () => ({ Skeleton: () => <div data-testid="skeleton" /> }));
vi.mock("@/components/revops/RevenueFunnelChart", () => ({ RevenueFunnelChart: () => <div>funil</div> }));
vi.mock("@/components/revops/KPIComparisonGrid", () => ({ KPIComparisonGrid: () => <div>kpis</div> }));
vi.mock("@/components/revops/BenchmarkConfigForm", () => ({ BenchmarkConfigForm: () => <div>bench</div> }));
vi.mock("@/components/revops/RevOpsAlertList", () => ({ RevOpsAlertList: () => <div>alertas</div> }));
vi.mock("@/components/revops/RevOpsPeriodSelector", () => ({
  RevOpsPeriodSelector: () => <div>periodo</div>,
  getRange: () => ({ start: "2026-11-01", end: "2026-11-30", prevStart: "2026-10-01", prevEnd: "2026-10-31" }),
}));
vi.mock("@/components/revops/RevOpsSnapshotHistory", () => ({ RevOpsSnapshotHistory: () => <div>historico</div> }));

import RevOps from "../RevOps";

const renderPagina = () => render(<HelmetProvider><MemoryRouter><RevOps /></MemoryRouter></HelmetProvider>);

describe("RevOps — falha no carregamento (A1-004)", () => {
  it("mostra o erro e o botão de tentar novamente em vez de skeleton eterno", () => {
    estado.isError = true;
    renderPagina();
    expect(screen.getByText("Não foi possível carregar os KPIs")).toBeInTheDocument();
    expect(screen.getAllByRole("button", { name: /tentar novamente/i }).length).toBeGreaterThan(0);
  });

  it("segue mostrando skeleton enquanto carrega", () => {
    estado.isError = false;
    estado.isLoading = true;
    renderPagina();
    expect(screen.getAllByTestId("skeleton").length).toBeGreaterThan(0);
  });
});
