import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";

// O select de interactions so aceita colunas reais: pedir uma inexistente faz o
// PostgREST responder 400 e a analise inteira falhar antes de gerar qualquer IA.
const interaction = {
  id: "22222222-2222-4222-8222-222222222222",
  user_id: "11111111-1111-4111-8111-111111111111",
  contact_id: "33333333-3333-4333-8333-333333333333",
  content: "x".repeat(120),
  type: "call",
  duracao_segundos: 90,
  title: "Ligacao",
};

// Colunas reais de interactions lidas do schema gerado, para o teste acompanhar o banco.
const typesTs = await Deno.readTextFile(new URL("../../../src/integrations/supabase/types.ts", import.meta.url));
const blocoInteractions = /interactions: \{\s*Row: \{([\s\S]*?)\}/.exec(typesTs)?.[1] ?? "";
const COLUNAS_REAIS = new Set(
  blocoInteractions.split("\n")
    .map((linha) => /^\s*([a-z0-9_]+)\s*:/.exec(linha)?.[1])
    .filter((coluna): coluna is string => Boolean(coluna)),
);

const backend = async (req: Request): Promise<Response> => {
  const url = new URL(req.url);

  if (req.method === "GET" && url.pathname.endsWith("/interactions")) {
    const select = url.searchParams.get("select") ?? "";
    const desconhecidas = select.split(",").map(c => c.trim()).filter(c => c && !COLUNAS_REAIS.has(c));
    // PostgREST recusa a consulta inteira quando a projecao cita coluna inexistente.
    if (desconhecidas.length > 0) {
      return Response.json({ code: "42703", message: `column interactions.${desconhecidas[0]} does not exist` }, { status: 400 });
    }
    // maybeSingle() exige Content-Range; sem ele o supabase-js trata 200 como erro.
    return Response.json(interaction, { headers: { "Content-Range": "0-0/1" } });
  }
  return Response.json([]);
};

Deno.test("conversation-analyzer projeta apenas colunas reais de interactions", async () => {
  const codigo = await Deno.readTextFile(new URL("../conversation-analyzer/index.ts", import.meta.url));
  const select = codigo.split(`.from("interactions")`)[1]?.split(`.select("`)[1]?.split(`")`)[0];
  assertEquals(typeof select, "string", "select de interactions não encontrado");
  const ausentes = select!.split(",").map((c) => c.trim()).filter((c) => c && !COLUNAS_REAIS.has(c));
  assertEquals(ausentes, [], `colunas fora do schema: ${ausentes.join(", ")}`);
});

Deno.test("conversation-analyzer consulta interactions com colunas existentes", async () => {
  await withHandler("conversation-analyzer", backend, async submit => {
    const response = await submit({ interaction_id: interaction.id }, { Authorization: "Bearer token-test" });
    // O select inválido faz o PostgREST recusar a consulta; o handler transforma isso
    // em 500 com a mensagem fixa, que é o sintoma a impedir.
    const texto = await response.text();
    assertEquals(response.status >= 500, false, texto);
    assertEquals(texto.includes("Falha ao consultar interação"), false, texto);
  }, true, base => ({ SUPABASE_URL: base }));
});
