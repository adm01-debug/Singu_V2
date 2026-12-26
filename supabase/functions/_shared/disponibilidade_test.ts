import { assertEquals } from "jsr:@std/assert@1";
import { lerPaginado, statusGeral } from "./disponibilidade.ts";

Deno.test("nao configurado e e-mail sem envio nao derrubam a disponibilidade", () => {
  assertEquals(
    statusGeral({
      database_local: { status: "up" },
      whatsapp: { status: "not_configured" },
      email_pipeline: { status: "down" },
    }),
    "healthy",
  );
});

Deno.test("falha real continua contando", () => {
  assertEquals(
    statusGeral({ database_local: { status: "up" }, email_pipeline: { status: "down", error: "x" } }),
    "unhealthy",
  );
  assertEquals(statusGeral({ database_external: { status: "degraded" } }), "degraded");
  assertEquals(statusGeral({ database_local: { status: "down" } }), "unhealthy");
});

Deno.test("le alem das 1000 linhas do PostgREST e propaga erro", async () => {
  const linhas = Array.from({ length: 2500 }, (_, i) => i);
  const r = await lerPaginado((de, ate) => Promise.resolve({ data: linhas.slice(de, ate + 1), error: null }));
  assertEquals(r.data.length, 2500);
  const falha = await lerPaginado(() => Promise.resolve({ data: null, error: "boom" }));
  assertEquals(falha.error, "boom");
});
