// Contrato do webhook de telefonia propria (substituto da ingestao que vinha do Bitrix24).
// Nao sobe a edge: exercita as regras puras que decidem o que entra em public.call_logs.
import { assertEquals } from "jsr:@std/assert@1";
import { normalizaTelefone, paraSegundos, telefoneValido } from "./regras.ts";

Deno.test("normaliza telefone com DDI, DDD e nono digito", () => {
  assertEquals(normalizaTelefone("+55 (11) 98765-4321"), "11987654321");
  assertEquals(normalizaTelefone("5511987654321"), "11987654321");
  assertEquals(normalizaTelefone("11 98765-4321"), "11987654321");
  assertEquals(normalizaTelefone("(11) 3456-7890"), "1134567890");
});

Deno.test("telefone curto nao e aceito", () => {
  assertEquals(telefoneValido(normalizaTelefone("3456-7890")), false);
  assertEquals(telefoneValido(normalizaTelefone("(11) 3456-7890")), true);
});

Deno.test("duracao aceita segundos e HH:MM:SS", () => {
  assertEquals(paraSegundos(42), 42);
  assertEquals(paraSegundos("42"), 42);
  assertEquals(paraSegundos("01:02"), 62);
  assertEquals(paraSegundos("01:02:03"), 3723);
  assertEquals(paraSegundos(undefined), 0);
  assertEquals(paraSegundos("abc"), 0);
  assertEquals(paraSegundos(-5), 0);
});
