import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { registrarNoPainelInterno } from "./push.ts";

// ── espelho no painel (notifications) ─────────────────────────────────────
// O push sozinho nao deixa rastro no app; a linha em notifications e o que
// mantem o aviso visivel. Falha na gravacao NAO pode derrubar o envio.

Deno.test("registrarNoPainelInterno devolve o id quando a gravacao passa", async () => {
  const id = await registrarNoPainelInterno(
    () => Promise.resolve({ data: { id: "notif-1" }, error: null }),
    "teste:",
  );
  assertEquals(id, "notif-1");
});

Deno.test("registrarNoPainelInterno nao bloqueia o push quando a gravacao falha", async () => {
  const id = await registrarNoPainelInterno(
    () => Promise.resolve({ data: null, error: { message: "RLS" } }),
    "teste:",
  );
  assertEquals(id, null);
});

Deno.test("registrarNoPainelInterno engole excecao da query", async () => {
  const id = await registrarNoPainelInterno(
    () => Promise.reject(new Error("conexao caiu")),
    "teste:",
  );
  assertEquals(id, null);
});
