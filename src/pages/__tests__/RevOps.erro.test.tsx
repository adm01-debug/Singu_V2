// A1-004: quando compute_revops_kpis falhava, a tela ficava em skeleton para sempre.
import { render, screen } from "@testing-library/react";
import { MemoryRouter } from "react-router-dom";
import { describe, it, expect, vi } from "vitest";

const estado = vi.hoisted(() => ({ isError: false, isLoading: false, refetch: vi.fn() }));

vi.mock("@/hooks/useRevOps", () => ({
  useRevOpsKPIs: () => ({ data: estado.isError ? undefined : {}, isLoading: estado.isLoading, isError: estado.isError, refetch: estado.refetch }),
  useTriggerRevOpsSnapshot: () => ({ mutate: vi.fn(), isPending: false }),
}));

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

const renderPagina = () => render(<MemoryRouter><RevOps /></MemoryRouter>);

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
    const { container } = renderPagina();
    expect(container.querySelectorAll("[data-slot='skeleton'], .animate-pulse").length).toBeGreaterThan(0);
  });
});
