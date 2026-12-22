import { render } from "@testing-library/react";
import { MemoryRouter } from "react-router-dom";
import { describe, it, expect, vi, beforeAll } from "vitest";
const ex = vi.hoisted(() => vi.fn().mockResolvedValue({ data: [] }));
vi.mock("@/lib/externalData", () => ({ queryExternalData: ex }));
vi.setConfig({ testTimeout: 5000 });
vi.mock("@/integrations/supabase/client", () => ({
  supabase: { rpc: vi.fn().mockResolvedValue({ data: [], error: null }),
    from: () => ({ select: () => ({ eq: () => ({ in: () => Promise.resolve({ data: [], error: null }) }) , order:()=>({limit:()=>Promise.resolve({data:[],error:null})}) }) }),
    auth: { getSession: () => Promise.resolve({ data: { session: null } }), onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }) } },
}));
vi.mock("@/hooks/useAuth", () => ({ useAuth: () => ({ user: { id: "u1" } }) }));
vi.mock("@/hooks/useSemanticSearch", () => ({ useSemanticSearch: () => ({ search: vi.fn(), isLoading: false, cached: false, variations: [], reset: vi.fn() }) }));
vi.mock("@/hooks/useConversationalSearch", () => ({ useConversationalSearch: () => ({ ask: vi.fn(), reset: vi.fn(), loading: false, interpretation: null, items: [], history: [] }) }));
import { GlobalSearch } from "../GlobalSearch";
beforeAll(() => {
  vi.stubGlobal("ResizeObserver", class { observe() {} unobserve() {} disconnect() {} });
  Element.prototype.scrollIntoView = vi.fn();
});
describe("probe", () => {
  it("renderiza", () => {
    const { container } = render(<MemoryRouter><GlobalSearch open onOpenChange={() => {}} /></MemoryRouter>);
    expect(container).toBeTruthy();
  });
});
