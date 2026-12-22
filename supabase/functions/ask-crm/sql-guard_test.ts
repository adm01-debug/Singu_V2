import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  validarSqlGerado,
  temOrNoNivelPrincipal,
  tabelasCitadas,
  TABELAS_PERMITIDAS,
  TABELAS_DE_INTEGRACAO,
} from "./sql-guard.ts";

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

Deno.test("INFR-034: recusa tabela fora da allowlist", () => {
  recusa(`SELECT email FROM auth_users WHERE user_id = '${EU}' LIMIT 20`);
  // a tabela proibida aparece mesmo sem FROM: em coluna qualificada
  recusa(`SELECT user_roles.role, name FROM contacts WHERE user_id = '${EU}' LIMIT 20`);
  recusa(`SELECT p.name FROM contacts c JOIN profiles p ON p.user_id = c.user_id WHERE c.user_id = '${EU}' LIMIT 20`);
  assertEquals(
    recusa(`SELECT * FROM webhook_secrets WHERE user_id = '${EU}' LIMIT 20`),
    "Consulta não permitida: tabela fora do escopo do assistente.",
  );
});

Deno.test("INFR-034: continua aceitando todas as tabelas da allowlist", () => {
  for (const tabela of TABELAS_PERMITIDAS) {
    const integracao = TABELAS_DE_INTEGRACAO.includes(tabela);
    const sql = integracao
      ? `SELECT name FROM ${tabela} LIMIT 20`
      : `SELECT name FROM public.${tabela} WHERE user_id = '${EU}' LIMIT 20`;
    const r = validarSqlGerado(sql, { userId: EU, exigirFiltroDeUsuario: !integracao });
    assertEquals(r.ok, true, `deveria aceitar ${tabela}`);
  }
});

Deno.test("INFR-034: nome de tabela citado dentro de literal nao conta", () => {
  const r = validarSqlGerado(
    `SELECT name FROM contacts WHERE user_id = '${EU}' AND name = 'profiles' LIMIT 20`,
    opcoes,
  );
  assertEquals(r.ok, true);
  assertEquals(tabelasCitadas(`SELECT name FROM contacts WHERE note = 'from secrets' LIMIT 20`), ["contacts"]);
});
