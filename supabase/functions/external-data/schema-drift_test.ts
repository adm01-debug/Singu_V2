import { assertEquals } from "jsr:@std/assert@1";
import { diffSchema, persistDrift, readExternalSchema, type DriftStore, type ExternalSchema } from "./schema-drift.ts";
import { ALLOWED_RPCS, ALLOWED_TABLES } from "./tables.ts";

function schemaCompleto(): ExternalSchema {
  const tables = new Map<string, Set<string>>();
  for (const t of ALLOWED_TABLES) tables.set(t, new Set(["id"]));
  return { tables, rpcs: new Set<string>(ALLOWED_RPCS) };
}

Deno.test("diffSchema: schema completo nao gera achado", () => {
  assertEquals(diffSchema(schemaCompleto()), []);
});

Deno.test("diffSchema: tabela faltante gera um achado, nao um por coluna", () => {
  const real = schemaCompleto();
  real.tables.delete("contacts");
  const findings = diffSchema(real);
  assertEquals(findings.length, 1);
  assertEquals(findings[0].error_type, "missing_table");
  assertEquals(findings[0].entity_name, "contacts");
  assertEquals(findings[0].entity_type, "table");
});

Deno.test("diffSchema: rpc faltante e detectada", () => {
  const real = schemaCompleto();
  real.rpcs.delete(ALLOWED_RPCS[0]);
  const findings = diffSchema(real);
  assertEquals(findings.length, 1);
  assertEquals(findings[0].error_type, "missing_rpc");
  assertEquals(findings[0].entity_name, ALLOWED_RPCS[0]);
});

function storeFalso(existentes: { error_type: string; entity_name: string }[]) {
  const inseridos: Record<string, unknown>[][] = [];
  const store: DriftStore = {
    from: () => ({
      select: () => ({
        eq: () => ({
          limit: () => Promise.resolve({ data: existentes, error: null }),
        }),
      }),
      insert: (rows) => {
        inseridos.push(rows);
        return Promise.resolve({ error: null });
      },
    }),
  };
  return { store, inseridos };
}

Deno.test("persistDrift: nao duplica alerta aberto identico", async () => {
  const real = schemaCompleto();
  real.tables.delete("contacts");
  real.tables.delete("companies");
  const findings = diffSchema(real);
  const { store, inseridos } = storeFalso([{ error_type: "missing_table", entity_name: "contacts" }]);

  const r = await persistDrift(findings, store);

  assertEquals(r.inserted, 1);
  assertEquals(r.skipped, 1);
  assertEquals(inseridos.length, 1);
  assertEquals(inseridos[0][0].entity_name, "companies");
});

Deno.test("persistDrift: nada a gravar quando tudo ja esta aberto", async () => {
  const real = schemaCompleto();
  real.tables.delete("contacts");
  const findings = diffSchema(real);
  const { store, inseridos } = storeFalso([{ error_type: "missing_table", entity_name: "contacts" }]);

  const r = await persistDrift(findings, store);

  assertEquals(r.inserted, 0);
  assertEquals(inseridos.length, 0);
});

Deno.test("readExternalSchema: le tabelas do swagger e RPCs da listagem", async () => {
  const fetchFalso = ((url: string) =>
    Promise.resolve(new Response(
      url.endsWith("/rpc/") ? JSON.stringify(["uma_rpc"]) : JSON.stringify({ definitions: { contatos: { properties: { id: {} } } } }),
      { status: 200, headers: { "content-type": "application/json" } },
    ))) as unknown as typeof fetch;

  const real = await readExternalSchema("https://exemplo.invalido", "chave", fetchFalso);

  assertEquals([...real.tables.keys()], ["contatos"]);
  assertEquals([...real.tables.get("contatos")!], ["id"]);
  assertEquals([...real.rpcs], ["uma_rpc"]);
});

Deno.test("readExternalSchema: HTTP de erro falha em vez de fingir schema vazio", async () => {
  const fetchFalso = (() => Promise.resolve(new Response("nope", { status: 500 }))) as unknown as typeof fetch;
  let falhou = false;
  try {
    await readExternalSchema("https://exemplo.invalido", "chave", fetchFalso);
  } catch {
    falhou = true;
  }
  assertEquals(falhou, true);
});
