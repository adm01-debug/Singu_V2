/**
 * Testes de contrato do envelope 422.
 *
 * Garantia que estes testes travam: para a MESMA classe de defeito no payload
 * (campo ausente, tipo errado, valor vazio, fora de faixa, enum inválido), o
 * validador próprio (`validateAll`) e o Zod (`parseContract`) devolvem o mesmo
 * status, o mesmo código por campo e o mesmo formato de corpo. Sem isso, cada
 * edge continuaria inventando o seu próprio erro.
 *
 * Rodar: deno test --no-lock --node-modules-dir=none supabase/functions/_shared/contract-envelope_test.ts
 */
import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { z } from "npm:zod@3.23.8";
import { validate, validateAll, type Schema } from "./validate.ts";
import { parseContract, zodIssuesToFields } from "./zod-contract.ts";
import {
  type ContractErrorBody,
  type FieldIssue,
  jsonValidationError,
  summarizeIssues,
  VALIDATION_FAILED,
} from "./contract-error.ts";

const req = new Request("https://exemplo.test/edge", { method: "POST" });

async function corpo(res: Response): Promise<ContractErrorBody> {
  return await res.json() as ContractErrorBody;
}

function codigoDe(fields: FieldIssue[], campo: string): string | undefined {
  return fields.find((f) => f.field === campo)?.code;
}

// --- Envelope ---------------------------------------------------------------

Deno.test("envelope: 422 com error, code, message e fields", async () => {
  const res = jsonValidationError(
    [{ field: "titulo", code: "required", message: "O campo 'titulo' é obrigatório." }],
    req,
  );
  assertEquals(res.status, 422);
  assertEquals(res.headers.get("Content-Type"), "application/json");
  const body = await corpo(res);
  assertEquals(body.error, VALIDATION_FAILED);
  assertEquals(body.code, VALIDATION_FAILED);
  assertEquals(body.fields.length, 1);
  assertEquals(body.fields[0].field, "titulo");
  assertEquals(body.fields[0].code, "required");
  assert(body.message.includes("titulo"), "mensagem cita o campo recusado");
});

Deno.test("envelope: lista todos os campos recusados, não só o primeiro", async () => {
  const res = jsonValidationError([
    { field: "a", code: "required", message: "x" },
    { field: "b", code: "invalid_type", message: "y" },
    { field: "c", code: "empty", message: "z" },
  ], req);
  const body = await corpo(res);
  assertEquals(body.fields.map((f) => f.field), ["a", "b", "c"]);
  assert(body.message.includes("3 campos"), `resumo deve contar os campos: ${body.message}`);
});

Deno.test("envelope: traceId só aparece quando informado", async () => {
  const sem = await corpo(jsonValidationError([], req));
  assertEquals(sem.traceId, undefined);
  const com = await corpo(jsonValidationError([], req, { traceId: "abc-123" }));
  assertEquals(com.traceId, "abc-123");
});

Deno.test("summarizeIssues: payload sem campo recusado ainda devolve frase", () => {
  assertEquals(summarizeIssues([]), "Payload inválido.");
});

// --- Paridade entre o validador próprio e o Zod ------------------------------

const ESQUEMA_PROPRIO: Schema = {
  titulo: { type: "string", required: true, maxLength: 5 },
  nota: { type: "integer", required: true, min: 0, max: 10 },
  ativo: { type: "boolean" },
  itens: { type: "array", maxItems: 2 },
};

const ESQUEMA_ZOD = z.object({
  titulo: z.string().max(5),
  nota: z.number().int().min(0).max(10),
  ativo: z.boolean().optional(),
  itens: z.array(z.string()).max(2).optional(),
});

const CASOS: Array<{ nome: string; payload: unknown; campo: string; code: string }> = [
  { nome: "campo obrigatório ausente", payload: { nota: 5 }, campo: "titulo", code: "required" },
  { nome: "tipo errado em texto", payload: { titulo: 42, nota: 5 }, campo: "titulo", code: "invalid_type" },
  { nome: "tipo errado em inteiro", payload: { titulo: "ok", nota: "5" }, campo: "nota", code: "invalid_type" },
  { nome: "tipo errado em booleano", payload: { titulo: "ok", nota: 5, ativo: "sim" }, campo: "ativo", code: "invalid_type" },
  { nome: "tipo errado em lista", payload: { titulo: "ok", nota: 5, itens: "a" }, campo: "itens", code: "invalid_type" },
  { nome: "texto longo demais", payload: { titulo: "abcdef", nota: 5 }, campo: "titulo", code: "too_long" },
  { nome: "número acima do máximo", payload: { titulo: "ok", nota: 99 }, campo: "nota", code: "out_of_range" },
  { nome: "número abaixo do mínimo", payload: { titulo: "ok", nota: -1 }, campo: "nota", code: "out_of_range" },
  { nome: "lista com itens demais", payload: { titulo: "ok", nota: 5, itens: ["a", "b", "c"] }, campo: "itens", code: "too_many_items" },
];

for (const caso of CASOS) {
  Deno.test(`paridade: ${caso.nome} → ${caso.code} nos dois validadores`, async () => {
    const proprio = validateAll(caso.payload, ESQUEMA_PROPRIO);
    assertEquals(proprio.ok, false, "validador próprio deve recusar");
    if (!proprio.ok) {
      assertEquals(codigoDe(proprio.fields, caso.campo), caso.code, `próprio: ${JSON.stringify(proprio.fields)}`);
    }

    const viaZod = parseContract(ESQUEMA_ZOD, caso.payload, req);
    assert(viaZod instanceof Response, "zod deve recusar");
    assertEquals(viaZod.status, 422);
    const body = await corpo(viaZod);
    assertEquals(body.code, VALIDATION_FAILED);
    assertEquals(codigoDe(body.fields, caso.campo), caso.code, `zod: ${JSON.stringify(body.fields)}`);
  });
}

Deno.test("paridade: payload válido passa nos dois validadores", () => {
  const payload = { titulo: "ok", nota: 7, ativo: true, itens: ["a"] };
  const proprio = validateAll<{ titulo: string }>(payload, ESQUEMA_PROPRIO);
  assertEquals(proprio.ok, true);
  const viaZod = parseContract(ESQUEMA_ZOD, payload, req);
  assert(!(viaZod instanceof Response), "zod deve aceitar payload válido");
});

// --- Valores vazios ----------------------------------------------------------

Deno.test("vazio: string vazia e só-espaços recusadas como obrigatórias", () => {
  for (const vazio of ["", "   ", "\t\n"]) {
    const r = validateAll({ titulo: vazio, nota: 1 }, ESQUEMA_PROPRIO);
    assertEquals(r.ok, false, `recusa "${vazio}"`);
    if (!r.ok) {
      const code = codigoDe(r.fields, "titulo");
      assert(code === "required" || code === "empty", `código de vazio, veio ${code}`);
    }
  }
});

Deno.test("vazio: string vazia no Zod vira 'empty' e não 'too_short'", () => {
  const schema = z.object({ nome: z.string().min(1) });
  const parsed = schema.safeParse({ nome: "" });
  assert(!parsed.success);
  assertEquals(zodIssuesToFields(parsed.error)[0].code, "empty");
});

Deno.test("vazio: null e undefined contam como ausentes, não como tipo errado", () => {
  for (const ausente of [null, undefined]) {
    const r = validateAll({ titulo: ausente, nota: 1 }, ESQUEMA_PROPRIO);
    assertEquals(r.ok, false);
    if (!r.ok) assertEquals(codigoDe(r.fields, "titulo"), "required");
  }
});

// --- Corpo que nem é objeto --------------------------------------------------

Deno.test("corpo não-objeto recusado com campo _body", () => {
  for (const bad of [null, [], "texto", 42, true]) {
    const r = validateAll(bad, ESQUEMA_PROPRIO);
    assertEquals(r.ok, false, `recusa ${JSON.stringify(bad)}`);
    if (!r.ok) {
      assertEquals(r.fields[0].field, "_body");
      assertEquals(r.fields[0].code, "invalid_type");
    }
  }
});

Deno.test("zod: erro na raiz usa o campo _body", () => {
  const parsed = z.object({ a: z.string() }).safeParse("texto");
  assert(!parsed.success);
  assertEquals(zodIssuesToFields(parsed.error)[0].field, "_body");
});

// --- Campos aninhados e listas ------------------------------------------------

Deno.test("zod: caminho aninhado vira nome pontuado", () => {
  const schema = z.object({ contato: z.object({ email: z.string().email() }) });
  const parsed = schema.safeParse({ contato: { email: "nao-e-email" } });
  assert(!parsed.success);
  const fields = zodIssuesToFields(parsed.error);
  assertEquals(fields[0].field, "contato.email");
  assertEquals(fields[0].code, "invalid_format");
});

Deno.test("zod: índice de lista entra no nome do campo", () => {
  const schema = z.object({ itens: z.array(z.object({ id: z.string() })) });
  const parsed = schema.safeParse({ itens: [{ id: "ok" }, { id: 9 }] });
  assert(!parsed.success);
  assertEquals(zodIssuesToFields(parsed.error)[0].field, "itens.1.id");
});

Deno.test("zod: chave desconhecida vira um campo por chave", () => {
  const schema = z.object({ a: z.string() }).strict();
  const parsed = schema.safeParse({ a: "ok", b: 1, c: 2 });
  assert(!parsed.success);
  const fields = zodIssuesToFields(parsed.error);
  assertEquals(fields.map((f) => f.field).sort(), ["b", "c"]);
  assertEquals(fields[0].code, "unknown_field");
});

Deno.test("zod: enum fora da lista vira invalid_enum", () => {
  const schema = z.object({ tipo: z.enum(["a", "b"]) });
  const parsed = schema.safeParse({ tipo: "z" });
  assert(!parsed.success);
  assertEquals(zodIssuesToFields(parsed.error)[0].code, "invalid_enum");
});

Deno.test("zod: mensagem própria do schema é preservada", () => {
  const schema = z.object({ cpf: z.string().regex(/^\d{11}$/, "CPF deve ter 11 dígitos.") });
  const parsed = schema.safeParse({ cpf: "123" });
  assert(!parsed.success);
  assertEquals(zodIssuesToFields(parsed.error)[0].message, "CPF deve ter 11 dígitos.");
});

Deno.test("zod: mensagem genérica em inglês é substituída por português", () => {
  const parsed = z.object({ a: z.string() }).safeParse({});
  assert(!parsed.success);
  const msg = zodIssuesToFields(parsed.error)[0].message;
  assert(!msg.includes("Required"), `mensagem não deve vazar o inglês do Zod: ${msg}`);
  assert(msg.includes("obrigatório"), msg);
});

// --- Compatibilidade do validador herdado -------------------------------------

Deno.test("validate() segue devolvendo a mensagem herdada em inglês", () => {
  const r = validate({}, { nome: { type: "string", required: true } });
  assertEquals(r.ok, false);
  if (!r.ok) assertEquals(r.error, "Field 'nome' is required");
});

Deno.test("validate() e validateAll() concordam sobre aceitar ou recusar", () => {
  const amostras: unknown[] = [
    {}, { titulo: "ok", nota: 1 }, { titulo: 1, nota: 1 }, { titulo: "ok" },
    { titulo: "ok", nota: 1, itens: [] }, null, [],
  ];
  for (const amostra of amostras) {
    assertEquals(
      validate(amostra, ESQUEMA_PROPRIO).ok,
      validateAll(amostra, ESQUEMA_PROPRIO).ok,
      `divergência em ${JSON.stringify(amostra)}`,
    );
  }
});

Deno.test("validateAll() devolve os dados saneados iguais aos de validate()", () => {
  const payload = { titulo: "  ok  ", nota: 3 };
  const a = validate<{ titulo: string }>(payload, ESQUEMA_PROPRIO);
  const b = validateAll<{ titulo: string }>(payload, ESQUEMA_PROPRIO);
  assert(a.ok && b.ok);
  if (a.ok && b.ok) assertEquals(b.data, a.data);
});
