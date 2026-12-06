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
