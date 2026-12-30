import { assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { bloqueadosParaEnvio } from "./quem-pode-receber.ts";

Deno.test("pergunta em lotes, sem repetir contato, e devolve o motivo", async () => {
  const chamadas: Record<string, unknown>[] = [];
  const cliente = {
    rpc: (_fn: string, args: Record<string, unknown>) => {
      chamadas.push(args);
      return Promise.resolve({ data: (args.p_contact_ids as string[]).includes("c1") ? [{ contact_id: "c1", motivo: "saiu_deste_canal" }] : [], error: null });
    },
  };
  const ids = Array.from({ length: 501 }, (_, i) => `c${i}`);
  const r = await bloqueadosParaEnvio(cliente, [...ids, "c1"], "sms");
  assertEquals([...r], [["c1", "saiu_deste_canal"]]);
  assertEquals(chamadas.map((c) => (c.p_contact_ids as string[]).length), [500, 1]);
  assertEquals(chamadas[0].p_canal, "sms");
});

Deno.test("sem resposta do banco, não deixa enviar", async () => {
  await assertRejects(() => bloqueadosParaEnvio({ rpc: () => Promise.resolve({ data: null, error: { message: "fora" } }) }, ["c1"], "email"), Error, "quem pode receber");
  await assertRejects(() => bloqueadosParaEnvio({ rpc: () => Promise.resolve({ data: null, error: null }) }, ["c1"], "email"), Error, "resposta inesperada");
});
