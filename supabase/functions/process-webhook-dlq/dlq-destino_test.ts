import { assertEquals } from "jsr:@std/assert@1";
import { classificarDestino, MOTIVO_DESTINO_INVALIDO, MOTIVO_SEM_PROPRIETARIO } from "./destino.ts";

const OWNER = "11111111-1111-4111-8111-111111111111";

Deno.test("destino conhecido com proprietario resolve a tabela", () => {
  assertEquals(classificarDestino("contact", OWNER), { tabela: "contacts" });
  assertEquals(classificarDestino("note", OWNER), { tabela: "notes" });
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
