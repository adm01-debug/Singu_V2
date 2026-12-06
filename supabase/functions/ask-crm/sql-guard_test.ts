import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { validarSqlGerado, temOrNoNivelPrincipal } from "./sql-guard.ts";

const EU = "11111111-1111-1111-1111-111111111111";
const OUTRO = "22222222-2222-2222-2222-222222222222";
const opcoes = { userId: EU, exigirFiltroDeUsuario: true };

function recusa(sql: string): string {
  const r = validarSqlGerado(sql, opcoes);
  if (r.ok) throw new Error(`deveria recusar: ${sql}`);
  return r.motivo;
}

Deno.test("aceita consulta com filtro do proprio usuario", () => {
  const r = validarSqlGerado(
    `SELECT name FROM contacts WHERE user_id = '${EU}' ORDER BY name LIMIT 20`,
    opcoes,
  );
  assertEquals(r.ok, true);
});

Deno.test("aceita OR dentro de parenteses junto do filtro de usuario", () => {
  const r = validarSqlGerado(
    `SELECT name FROM contacts WHERE user_id = '${EU}' AND (relationship_stage = 'customer' OR relationship_stage = 'advocate') LIMIT 20`,
    opcoes,
  );
  assertEquals(r.ok, true);
});

Deno.test("recusa OR no nivel principal, que alarga o filtro de usuario", () => {
  recusa(`SELECT * FROM contacts WHERE user_id = '${EU}' OR 1=1 LIMIT 20`);
  recusa(`SELECT * FROM contacts WHERE user_id = '${EU}' or user_id = '${OUTRO}' LIMIT 20`);
});

Deno.test("recusa UNION que le linhas de outro usuario", () => {
  recusa(
    `SELECT name FROM contacts WHERE user_id = '${EU}' UNION SELECT name FROM contacts WHERE user_id = '${OUTRO}'`,
  );
});

Deno.test("recusa subconsulta que vaza dados fora do filtro", () => {
  recusa(
    `SELECT (SELECT count(*) FROM contacts) AS total FROM contacts WHERE user_id = '${EU}' LIMIT 1`,
  );
});

Deno.test("recusa consulta sem o predicado do usuario", () => {
  assertEquals(recusa("SELECT * FROM contacts LIMIT 20"), "Consulta deve filtrar por usuário autenticado.");
});

Deno.test("recusa filtro de outro usuario", () => {
  recusa(`SELECT * FROM contacts WHERE user_id = '${OUTRO}' LIMIT 20`);
});

Deno.test("mantem as travas anteriores", () => {
  recusa(`SELECT * FROM contacts WHERE user_id = '${EU}'; DROP TABLE contacts`);
  recusa(`SELECT * FROM contacts WHERE user_id = '${EU}' -- comentario`);
  recusa("SELECT * FROM auth.users");
  recusa(`DELETE FROM contacts WHERE user_id = '${EU}'`);
  recusa(`SELECT * FROM contacts WHERE user_id = '${EU}' AND name = '${"x".repeat(2100)}'`);
});

Deno.test("consulta de integracoes nao exige filtro de usuario", () => {
  const r = validarSqlGerado(
    "SELECT name, last_test_status FROM connection_configs WHERE is_active = true LIMIT 20",
    { userId: EU, exigirFiltroDeUsuario: false },
  );
  assertEquals(r.ok, true);
});

Deno.test("temOrNoNivelPrincipal ignora OR dentro de literal", () => {
  assertEquals(temOrNoNivelPrincipal("SELECT * FROM contacts WHERE name = 'a or b'"), false);
  assertEquals(temOrNoNivelPrincipal("SELECT * FROM contacts WHERE a = 1 OR b = 2"), true);
  assertEquals(temOrNoNivelPrincipal("SELECT * FROM orders WHERE order_id = 1"), false);
});
