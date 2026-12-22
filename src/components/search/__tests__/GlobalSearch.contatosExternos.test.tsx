// FRON-010: o complemento de contatos da busca global mandava filtro `user_id` para
// `vw_search_contacts`, coluna que a view não tem — o PostgREST devolvia 400, o erro era
// engolido sem rastro, e o complemento nunca funcionou em produção.
import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { MemoryRouter } from "react-router-dom";
import { describe, it, expect, vi, beforeEach } from "vitest";

const queryExternalData = vi.fn();
const rpc = vi.fn();

vi.mock("@/lib/externalData", () => ({
  queryExternalData: (...args: unknown[]) => queryExternalData(...args),
}));

vi.mock("@/integrations/supabase/client", () => ({
  supabase: {
    rpc: (...args: unknown[]) => rpc(...args),
    from: () => ({ select: () => ({ eq: () => ({ in: () => Promise.resolve({ data: [], error: null }) }) }) }),
    auth: { getSession: () => Promise.resolve({ data: { session: null } }) },
  },
}));

vi.mock("@/hooks/useAuth", () => ({
  useAuth: () => ({ user: { id: "u1" } }),
}));

vi.mock("@/hooks/useSemanticSearch", () => ({
  useSemanticSearch: () => ({
    search: vi.fn(), isLoading: false, cached: false, variations: [], reset: vi.fn(),
  }),
}));

vi.mock("@/hooks/useConversationalSearch", () => ({
  useConversationalSearch: () => ({
    ask: vi.fn(), reset: vi.fn(), loading: false, interpretation: null, items: [], history: [],
  }),
}));

import { GlobalSearch } from "../GlobalSearch";

describe("GlobalSearch — complemento de contatos (FRON-010)", () => {
  beforeEach(() => {
    vi.stubGlobal("ResizeObserver", class {
      observe() {}
      unobserve() {}
      disconnect() {}
    });
    Element.prototype.scrollIntoView = vi.fn();
    queryExternalData.mockReset();
    rpc.mockReset();
    rpc.mockResolvedValue({ data: [], error: null });
    queryExternalData.mockResolvedValue({
      data: [{
        id: "ext-1", full_name: "Ana Externa", company: "ACME",
        email: null, phone: null, nome_tratamento: null, relationship_stage: null,
      }],
    });
  });

  it("pede a view sem filtro de coluna inexistente e mostra o contato externo", async () => {
    render(
      <MemoryRouter>
        <GlobalSearch open onOpenChange={() => {}} />
      </MemoryRouter>,
    );

    const input = await screen.findByPlaceholderText(/Buscar contatos, empresas/i);
    await userEvent.type(input, "ana");

    await waitFor(() => expect(queryExternalData).toHaveBeenCalled(), { timeout: 3000 });
    const chamada = queryExternalData.mock.calls.at(-1)![0] as { table: string; filters?: unknown[] };
    expect(chamada.table).toBe("vw_search_contacts");
    expect(chamada.filters ?? []).toEqual([]);

    expect(await screen.findByText("Ana Externa")).toBeInTheDocument();
  });
});
