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
const opcoes = { userId: EU };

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
    opcoes,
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
    const r = validarSqlGerado(sql, opcoes);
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

const MEU = `user_id = '${EU}'`;

Deno.test("B7: recusa formas que alcancam dado de outro usuario", () => {
  for (const sql of [
    // lista de tabelas por virgula
    `SELECT * FROM contacts, profiles WHERE contacts.${MEU}`,
    `SELECT * FROM contacts, api_keys WHERE contacts.${MEU}`,
    `SELECT * FROM contacts JOIN companies ON companies.${MEU}, profiles WHERE contacts.${MEU}`,
    `SELECT * FROM contacts, companies WHERE contacts.${MEU}`,
    // JOIN sem o filtro de cada tabela
    `SELECT * FROM contacts LEFT JOIN companies ON companies.${MEU}`,
    `SELECT * FROM contacts JOIN companies ON companies.id = contacts.company_id WHERE contacts.${MEU}`,
    `SELECT * FROM contacts LEFT JOIN companies ON contacts.${MEU} AND companies.${MEU}`,
    `SELECT * FROM contacts RIGHT JOIN companies ON companies.${MEU} AND contacts.${MEU}`,
    `SELECT * FROM contacts CROSS JOIN companies WHERE contacts.${MEU} AND companies.${MEU}`,
    `SELECT * FROM contacts NATURAL JOIN companies WHERE contacts.${MEU}`,
    `SELECT * FROM contacts JOIN companies ON companies.id = contacts.company_id WHERE ${MEU}`,
    // operador que inverte o filtro
    `SELECT * FROM contacts WHERE ${MEU} IS FALSE`,
    `SELECT * FROM contacts WHERE ${MEU} = false`,
    `SELECT * FROM contacts WHERE NOT ${MEU}`,
    `SELECT * FROM contacts WHERE id IS NOT NULL AND NOT ${MEU}`,
    `SELECT * FROM contacts WHERE name BETWEEN 'a' AND ${MEU}`,
    `SELECT * FROM contacts WHERE CASE WHEN true THEN true AND ${MEU} AND true ELSE true END`,
    `SELECT * FROM contacts WHERE (${MEU}) IS NOT TRUE`,
    `SELECT name AS "x'" FROM contacts WHERE ${MEU} AND id IS NULL OR true`,
    // leitura sem FROM/JOIN
    `SELECT * FROM contacts WHERE ${MEU} AND EXISTS (TABLE profiles)`,
    `SELECT 1FROM contacts, profiles WHERE contacts.${MEU}`,
    `SELECT * FROM"profiles" WHERE ${MEU}`,
    `SELECT * FROM ONLY profiles WHERE ${MEU}`,
    `SELECT * FROM contacts AS c(a, b, user_id) WHERE ${MEU}`,
    `SELECT E'a\\'' FROM profiles --' FROM contacts WHERE ${MEU}`,
  ]) recusa(sql);
});

Deno.test("B7: recusa funcao capaz de ler alem do filtro", () => {
  for (const funcao of [
    "database_to_xml(true, false, '')",
    '"database_to_xml"(true, false, \'\')',
    "table_to_xml('profiles', true, false, '')",
    "ts_stat('sel' || 'ect 1')",
    "current_setting('app.jwt_secret')",
    "public.funcao_qualquer()",
  ]) {
    assertEquals(
      recusa(`SELECT ${funcao} FROM contacts WHERE ${MEU}`),
      "Consulta não permitida: função fora do escopo do assistente.",
    );
  }
});

Deno.test("B7: recusa nome escondido por U& com UESCAPE", () => {
  for (const sql of [
    // query_to_xml('select * from profiles') escrito sem o nome aparecer
    `SELECT U&"query!005fto!005fxml" UESCAPE '!'('sel' || 'ect * from profiles', true, false, '') FROM contacts WHERE ${MEU}`,
    `SELECT u&"database!005fto!005fxml" uescape '!'(true, false, '') FROM contacts WHERE ${MEU}`,
    `SELECT public.U&"funcao!005fqualquer" UESCAPE '!'() FROM contacts WHERE ${MEU}`,
  ]) recusa(sql);
});

Deno.test("B7: consulta de integracao nao libera tabela de CRM sem filtro", () => {
  recusa("SELECT contacts.email FROM connection_configs JOIN contacts ON true");
  recusa("SELECT * FROM contacts WHERE name <> 'connection_configs'");
});

Deno.test("B7: continua aceitando as consultas legitimas", () => {
  for (const sql of [
    `SELECT name FROM contacts WHERE ${MEU}::uuid`,
    `SELECT name FROM public.contacts WHERE public.contacts.${MEU}`,
    `SELECT name FROM contacts AS c WHERE ${MEU}`,
    `SELECT count(*) FROM interactions WHERE ${MEU} AND created_at > NOW() - INTERVAL '7 days'`,
    `SELECT title FROM deals WHERE ${MEU} AND value BETWEEN 100 AND 500 AND title ILIKE '%brinde%'`,
    `SELECT date_trunc('month', created_at) AS mes, count(*) FILTER (WHERE type IN ('meeting', 'email')) AS total FROM interactions WHERE ${MEU} GROUP BY 1 ORDER BY mes DESC LIMIT 20`,
    `SELECT CASE WHEN value > 10 THEN 'alto' ELSE 'baixo' END AS faixa, coalesce(title, '-') FROM deals WHERE ${MEU} LIMIT 20`,
    `SELECT contacts.first_name, companies.name FROM contacts JOIN companies ON companies.id = contacts.company_id WHERE contacts.${MEU} AND companies.${MEU} LIMIT 20`,
    `SELECT contacts.first_name, companies.name FROM contacts LEFT JOIN companies ON companies.id = contacts.company_id AND companies.${MEU} WHERE contacts.${MEU} LIMIT 20`,
    `SELECT contacts.first_name FROM contacts JOIN companies ON left(companies.name, 1) = 'a' AND companies.${MEU} WHERE (contacts.first_name = 'a' OR contacts.first_name = 'b') AND contacts.${MEU}`,
    `SELECT type, count(*) FROM interactions WHERE ${MEU} GROUP BY type HAVING (count(*) > 1) LIMIT (20)`,
    `SELECT connection_configs.name, connection_test_logs.status FROM connection_configs INNER JOIN connection_test_logs ON connection_test_logs.connection_id = connection_configs.id LIMIT 20`,
  ]) {
    assertEquals(validarSqlGerado(sql, opcoes), { ok: true }, `deveria aceitar ${sql}`);
  }
});
