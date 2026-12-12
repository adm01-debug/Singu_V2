import { assertEquals, assertThrows } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { AiToolJsonError, parseToolArguments } from "./ai-tool-json.ts";

Deno.test("argumentos válidos voltam tipados", () => {
  const args = parseToolArguments<{ title: string; confidence: number }>(
    '{"title":"Preço","confidence":0.82}',
  );
  assertEquals(args.title, "Preço");
  assertEquals(args.confidence, 0.82);
});

Deno.test("JSON truncado lança AiToolJsonError em vez de SyntaxError", () => {
  const erro = assertThrows(
    () => parseToolArguments('{"title":"Pre'),
    AiToolJsonError,
  );
  assertEquals(erro instanceof SyntaxError, false);
  assertEquals(erro.name, "AiToolJsonError");
  assertEquals(erro.message.includes("formato inválido"), true);
});

Deno.test("argumentos ausentes ou vazios lançam erro explícito", () => {
  for (const vazio of ["", "   ", undefined, null]) {
    const erro = assertThrows(() => parseToolArguments(vazio), AiToolJsonError);
    assertEquals(erro.message.includes("argumentos vazios"), true);
  }
});

Deno.test("JSON que não é objeto é recusado", () => {
  assertEquals(
    assertThrows(() => parseToolArguments("[1,2]"), AiToolJsonError).message.includes("esperado objeto"),
    true,
  );
  assertEquals(
    assertThrows(() => parseToolArguments("null"), AiToolJsonError).message.includes("esperado objeto"),
    true,
  );
});

Deno.test("mensagem corta a amostra em 200 caracteres", () => {
  const enorme = `{"a":"${"x".repeat(400)}`;
  const erro = assertThrows(() => parseToolArguments(enorme), AiToolJsonError);
  assertEquals(erro.amostra, enorme);
  // Motivo ("Unexpected end of JSON input") varia entre engines; a fronteira não.
  const trechoCitado = erro.message.slice(erro.message.lastIndexOf("): ") + 3);
  assertEquals(trechoCitado.endsWith("…"), true);
  assertEquals(trechoCitado.slice(0, -1), enorme.slice(0, 200));
});
