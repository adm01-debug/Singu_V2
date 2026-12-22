import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { integrationEnabled, FLAG_PREFIX } from "./integration-flags.ts";

function clientReturning(result: { data: { enabled?: boolean } | null; error?: unknown }) {
  return {
    from: () => ({
      select: () => ({
        eq: (column: string, value: string) => {
          assertEquals(column, "name");
          assertEquals(value, `${FLAG_PREFIX}${value.slice(FLAG_PREFIX.length)}`);
          return { maybeSingle: () => Promise.resolve({ data: result.data, error: result.error ?? null }) };
        },
      }),
    }),
  };
}

Deno.test("flag desligada bloqueia a integracao", async () => {
  assertEquals(await integrationEnabled("firecrawl", clientReturning({ data: { enabled: false } })), false);
});

Deno.test("flag ligada libera a integracao", async () => {
  assertEquals(await integrationEnabled("firecrawl", clientReturning({ data: { enabled: true } })), true);
});

Deno.test("flag ausente mantem a integracao ligada (fail-open)", async () => {
  assertEquals(await integrationEnabled("firecrawl", clientReturning({ data: null })), true);
});

Deno.test("erro de leitura mantem a integracao ligada (fail-open)", async () => {
  assertEquals(
    await integrationEnabled("enrichlayer", clientReturning({ data: null, error: { message: "rls" } })),
    true,
  );
});

Deno.test("sem cliente e sem env nao bloqueia nada", async () => {
  assertEquals(await integrationEnabled("firecrawl"), true);
});

Deno.test("evolution (API, webhook e nurturing) honra o kill switch integration.evolution", async () => {
  const arquivos = [
    "supabase/functions/evolution-api/index.ts",
    "supabase/functions/evolution-webhook/index.ts",
    "supabase/functions/nurturing-runner/index.ts",
  ];
  for (const arquivo of arquivos) {
    const fonte = await Deno.readTextFile(arquivo);
    if (!fonte.includes('integrationEnabled("evolution")')) {
      throw new Error(`${arquivo} nao consulta integration.evolution`);
    }
  }
});
