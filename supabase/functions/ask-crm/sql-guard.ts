/**
 * Validacao do SQL gerado pelo modelo antes de executar no banco.
 *
 * O SQL roda via execute_readonly_query (SECURITY DEFINER, service_role), ou seja
 * SEM RLS: o unico isolamento entre usuarios e o predicado user_id exigido aqui.
 * Por isso nao basta "existir o predicado" — a consulta nao pode ter forma capaz
 * de alargar o conjunto de linhas alem desse predicado.
 */

export type ResultadoGuard = { ok: true } | { ok: false; motivo: string; status: 400 | 403 };

const PALAVRAS_PROIBIDAS =
  /\b(INSERT|UPDATE|DELETE|DROP|ALTER|CREATE|TRUNCATE|GRANT|REVOKE|EXECUTE|COPY|CALL|DO|VACUUM|ANALYZE|CLUSTER|LISTEN|NOTIFY|RECURSIVE)\b/i;
const OPERADORES_DE_CONJUNTO = /\b(UNION|INTERSECT|EXCEPT)\b/i;
const SCHEMAS_DO_SISTEMA = /\b(auth\.|pg_|information_schema|supabase_)/i;

/** Tabelas que o assistente pode ler (CRM por usuario + integracoes globais de admin). */
export const TABELAS_PERMITIDAS = [
  "contacts",
  "companies",
  "interactions",
  "deals",
  "tasks",
  "connection_configs",
  "connection_test_logs",
  "incoming_webhooks",
  "incoming_webhook_logs",
  "connection_quotas",
  "connection_anomalies",
  "mcp_tool_calls",
] as const;

/** Tabelas globais (integracao) — leitura restrita a admin, sem filtro de user_id. */
const TABELAS_DE_INTEGRACAO_BASE: readonly string[] = TABELAS_PERMITIDAS.slice(5);
export const TABELAS_DE_INTEGRACAO: readonly string[] = TABELAS_DE_INTEGRACAO_BASE;

function escaparRegex(texto: string): string {
  return texto.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

/**
 * Nomes de tabela citados na consulta (depois de FROM/JOIN e nas colunas qualificadas
 * `tabela.coluna`). O guard precisa disso para barrar tabela fora da allowlist: o SQL
 * roda sem RLS, entao qualquer tabela nao mapeada vira leitura de dado de terceiros.
 */
export function tabelasCitadas(sql: string): string[] {
  const semLiterais = sql.replace(/'(?:[^']|'')*'/g, "''");
  const nomes = new Set<string>();
  for (const m of semLiterais.matchAll(/\b(?:from|join)\s+(?:"?public"?\.)?"?([a-z_][a-z0-9_]*)"?/gi)) {
    nomes.add(m[1].toLowerCase());
  }
  for (const m of semLiterais.matchAll(/\b([a-z_][a-z0-9_]*)\.[a-z_][a-z0-9_]*/gi)) {
    if (/^(public|extensions|storage|realtime|vault|graphql|graphql_public)$/i.test(m[1])) continue;
    nomes.add(m[1].toLowerCase());
  }
  return [...nomes];
}

/** Conta ocorrencias do token SELECT fora de literais. */
function contarSelects(sql: string): number {
  return (sql.match(/\bselect\b/gi) ?? []).length;
}

/** Existe um OR fora de parenteses? Um OR no nivel do WHERE alarga o filtro de usuario. */
export function temOrNoNivelPrincipal(sql: string): boolean {
  let profundidade = 0;
  let dentroDeLiteral = false;
  for (let i = 0; i < sql.length; i += 1) {
    const c = sql[i];
    if (c === "'") {
      dentroDeLiteral = !dentroDeLiteral;
      continue;
    }
    if (dentroDeLiteral) continue;
    if (c === "(") profundidade += 1;
    else if (c === ")") profundidade -= 1;
    else if (profundidade === 0 && (c === "o" || c === "O")) {
      const anterior = i === 0 ? " " : sql[i - 1];
      const proximo = sql[i + 1] ?? " ";
      const seguinte = sql[i + 2] ?? " ";
      if (
        (proximo === "r" || proximo === "R") &&
        /[\s(]/.test(anterior) &&
        /[\s(]/.test(seguinte)
      ) {
        return true;
      }
    }
  }
  return false;
}

/** Monta o regex do predicado user_id = '<id>' ligado por WHERE/AND/ON. */
export function predicadoDoUsuario(userId: string): RegExp {
  const escapado = userId.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  return new RegExp(`(?:where|and|on)\\s+(?:[\\w.]+\\.)?user_id\\s*=\\s*'${escapado}'`, "i");
}

export function validarSqlGerado(
  sqlBruto: string,
  opcoes: { userId: string; exigirFiltroDeUsuario: boolean },
): ResultadoGuard {
  const sql = sqlBruto.trim();

  if (sql.length > 2000) {
    return { ok: false, motivo: "Consulta muito complexa. Tente uma pergunta mais simples.", status: 400 };
  }
  if (sql.includes(";")) {
    return { ok: false, motivo: "Consulta inválida: múltiplos statements não são permitidos.", status: 403 };
  }
  if (/--/.test(sql) || /\/\*/.test(sql)) {
    return { ok: false, motivo: "Consulta inválida: comentários SQL não são permitidos.", status: 403 };
  }
  if (!sql.toUpperCase().startsWith("SELECT") || PALAVRAS_PROIBIDAS.test(sql)) {
    return { ok: false, motivo: "Consulta não permitida. Apenas leituras são aceitas.", status: 403 };
  }
  if (SCHEMAS_DO_SISTEMA.test(sql)) {
    return { ok: false, motivo: "Acesso a schemas do sistema não é permitido.", status: 403 };
  }
  if (OPERADORES_DE_CONJUNTO.test(sql)) {
    return { ok: false, motivo: "Consulta inválida: UNION/INTERSECT/EXCEPT não são permitidos.", status: 403 };
  }
  for (const tabela of tabelasCitadas(sql)) {
    if (!(TABELAS_PERMITIDAS as readonly string[]).includes(tabela)) {
      return { ok: false, motivo: "Consulta não permitida: tabela fora do escopo do assistente.", status: 403 };
    }
  }

  if (!opcoes.exigirFiltroDeUsuario) return { ok: true };

  if (contarSelects(sql) > 1) {
    return { ok: false, motivo: "Consulta inválida: subconsultas não são permitidas.", status: 403 };
  }
  if (temOrNoNivelPrincipal(sql)) {
    return { ok: false, motivo: "Consulta inválida: OR fora de parênteses não é permitido.", status: 403 };
  }
  if (!predicadoDoUsuario(opcoes.userId).test(sql)) {
    return { ok: false, motivo: "Consulta deve filtrar por usuário autenticado.", status: 403 };
  }

  return { ok: true };
}
