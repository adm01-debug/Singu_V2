import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  emLotes,
  montarDestinatarios,
  normalizarTelefone,
  TAMANHO_LOTE_INSERT,
  type ContatoSms,
} from "./recipients.ts";

const contato = (id: string, phone: string | null, whatsapp: string | null = null): ContatoSms => ({
  id,
  first_name: "Ana",
  last_name: "Souza",
  phone,
  whatsapp,
});

// EF-7: base com mais de 1000 contatos perdia destinatario quando a paginacao
// por `.range()` sem ordem repetia linhas. Aqui o contrato e o de montagem:
// um destinatario por telefone normalizado, opt-out fora, lote ate o limite.

Deno.test("normaliza telefone sem DDI para +55", () => {
  assertEquals(normalizarTelefone("(11) 98888-7777"), "+5511988887777");
  assertEquals(normalizarTelefone("5511988887777"), "+5511988887777");
  assertEquals(normalizarTelefone("119"), null);
});

Deno.test("monta destinatarios pulando telefone invalido, repetido e opt-out", () => {
  const linhas = montarDestinatarios(
    [
      contato("c1", "11988887777"),
      contato("c2", "(11) 98888-7777"),
      contato("c3", null, "11977776666"),
      contato("c4", "123"),
      contato("c5", "11966665555"),
    ],
    ["+5511966665555"],
    "campanha",
    "usuario",
  );
  assertEquals(linhas.map((l) => l.contact_id), ["c1", "c3"]);
  assertEquals(linhas[0].phone_number, "+5511988887777");
  assertEquals(linhas[0].status, "pending");
});

Deno.test("1001 contatos geram 1001 destinatarios e tres lotes de insert", () => {
  const contatos = Array.from({ length: 1001 }, (_, i) =>
    contato(`c${i}`, `1198${String(i).padStart(7, "0")}`)
  );
  const linhas = montarDestinatarios(contatos, [], "campanha", "usuario");
  assertEquals(linhas.length, 1001);
  const lotes = emLotes(linhas);
  assertEquals(lotes.map((l) => l.length), [500, 500, 1]);
  assertEquals(lotes.flat().length, 1001);
});

Deno.test("lote vazio nao gera insert", () => {
  assertEquals(emLotes([]), []);
  assertEquals(TAMANHO_LOTE_INSERT, 500);
});
