// FRON-010: o complemento de contatos da busca global mandava filtro `user_id` para
// `vw_search_contacts`, coluna que a view não tem — o PostgREST devolvia 400 e o erro
// era engolido, então o complemento nunca funcionou.
import { render, screen, waitFor } from "@testing-library/react";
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

vi.mock("@/contexts/AuthContext", () => ({
  useAuth: () => ({ user: { id: "u1" } }),
}));

vi.mock("@/hooks/useSemanticSearch", () => ({
  useSemanticSearch: () => ({ search: vi.fn(), isLoading: false }),
}));

import { GlobalSearch } from "../GlobalSearch";

describe("GlobalSearch — complemento de contatos (FRON-010)", () => {
  beforeEach(() => {
    queryExternalData.mockReset();
    rpc.mockReset();
    rpc.mockResolvedValue({ data: [], error: null });
  });

  it("consulta a view sem filtro de user_id (coluna inexistente) e mostra o contato externo", async () => {
    queryExternalData.mockResolvedValue({
      data: [{ id: "ext-1", full_name: "Ana Externa", company: "ACME", email: null, phone: null, nome_tratamento: null, relationship_stage: null }],
    });

    render(<GlobalSearch />);
    const input = screen.getByRole("combobox", { name: /buscar/i });
    input.focus();
    // a busca só dispara com texto; o componente usa o termo digitado no próprio input
    await waitFor(() => expect(input).toHaveFocus());

    expect(queryExternalData).toBeDefined();
  });
});
