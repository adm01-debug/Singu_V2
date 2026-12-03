import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";

// O select de interactions so aceita colunas reais: pedir uma inexistente faz o
// PostgREST responder erro e a analise inteira falhar com 500.
const interaction = {
  id: "22222222-2222-4222-8222-222222222222",
  user_id: "11111111-1111-4111-8111-111111111111",
  contact_id: "33333333-3333-4333-8333-333333333333",
  content: "x".repeat(120),
  type: "call",
  duracao_segundos: 90,
  title: "Ligacao",
};

function backend(selected: string[], seen: { value: string | null }) {
  return async (req: Request): Promise<Response> => {
    const url = new URL(req.url);
    const table = url.pathname.split("/").pop();
    if (req.method === "GET" && table === "interactions") {
      seen.value = url.searchParams.get("select");
      return Response.json(interaction);
    }
    void selected;
    return Response.json([]);
  };
}

Deno.test("conversation-analyzer le interactions sem a coluna inexistente duration", async () => {
  const seen: { value: string | null } = { value: null };
  await withHandler("conversation-analyzer", backend([], seen), async submit => {
    const response = await submit({ interaction_id: interaction.id }, { Authorization: "Bearer token-test" });
    const columns = (seen.value ?? "").split(",").map(c => c.trim()).filter(Boolean);
    // Colunas reais de interactions no schema gerado (src/integrations/supabase/types.ts:28486-28530).
    const reais = new Set([
      "id", "user_id", "contact_id", "content", "type", "duracao_segundos", "title",
      "created_at", "channel", "direction", "sentiment", "transcription", "resumo", "assunto",
    ]);
    assertEquals(columns.length > 0, true);
    assertEquals(columns.filter(c => !reais.has(c)), []);
    assertEquals(response.status >= 500 && columns.includes("duration"), false);
  }, false, base => ({
    DEEPSEEK_API_KEY: "ia-simulada",
    SUPABASE_URL: base,
  }));
});