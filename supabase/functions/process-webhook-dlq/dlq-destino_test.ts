import { assertEquals } from "jsr:@std/assert@1";
import { classificarDestino, MOTIVO_DESTINO_INVALIDO, MOTIVO_PAYLOAD_INVALIDO, MOTIVO_SEM_PROPRIETARIO, payloadInvalido } from "./destino.ts";

const OWNER = "11111111-1111-4111-8111-111111111111";

Deno.test("destino conhecido com proprietario resolve a tabela", () => {
  assertEquals(classificarDestino("contact", OWNER), { tabela: "contacts" });
  assertEquals(classificarDestino("note", OWNER), { tabela: "contact_notes" });
});

Deno.test("alvo desconhecido vai para quarentena com motivo explicito", () => {
  assertEquals(classificarDestino("invoice", OWNER), { motivo: MOTIVO_DESTINO_INVALIDO });
  assertEquals(classificarDestino("constructor", OWNER), { motivo: MOTIVO_DESTINO_INVALIDO });
  assertEquals(classificarDestino("", OWNER), { motivo: MOTIVO_DESTINO_INVALIDO });
});

Deno.test("webhook sem proprietario nao insere linha orfa", () => {
  assertEquals(classificarDestino("contact", null), { motivo: MOTIVO_SEM_PROPRIETARIO });
  assertEquals(classificarDestino("contact", ""), { motivo: MOTIVO_SEM_PROPRIETARIO });
  assertEquals(classificarDestino("contact", "   "), { motivo: MOTIVO_SEM_PROPRIETARIO });
});

Deno.test("payload sem nenhum campo gravavel nao e tratado como sucesso", () => {
  assertEquals(payloadInvalido({}), true);
  assertEquals(payloadInvalido(null), true);
  assertEquals(payloadInvalido(undefined), true);
  assertEquals(payloadInvalido([]), true);
  assertEquals(payloadInvalido("texto"), true);
  assertEquals(payloadInvalido({ name: "Fulano" }), false);
});

Deno.test("motivo de payload invalido e explicito para a quarentena", () => {
  assertEquals(MOTIVO_PAYLOAD_INVALIDO.length > 0, true);
  assertEquals(MOTIVO_PAYLOAD_INVALIDO.toLowerCase().includes("payload"), true);
});
