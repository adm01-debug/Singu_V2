#!/usr/bin/env bash
# Executa os testes RLS contra o banco apontado por PG* sem deixar resíduo:
# cada arquivo roda numa transação revertida que antes aplica as migrations
# do repositório mais novas que o ledger remoto (estado "banco + este branch").
# Saída de arquivo com "SKIP:" conta como pulado e é listada no resumo.
# Execuções concorrentes do gate são serializadas por advisory lock; conflito
# de lock com o tráfego do banco (deadlock/lock_timeout) é repetido até 3 vezes.
set -euo pipefail

if [ -z "${PGHOST:-}" ]; then
  echo "::warning::PGHOST não definido — pulando testes RLS"
  exit 0
fi

: "${RLS_USER_A:=00000000-0000-0000-0000-00000000000a}"
: "${RLS_USER_B:=00000000-0000-0000-0000-00000000000b}"
: "${RLS_USER_ADMIN:=00000000-0000-0000-0000-00000000000c}"

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TESTS="$ROOT/tests/rls"
node --test "$TESTS/prepare-sql.node-test.mjs"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PSQL=(psql -X -q -v ON_ERROR_STOP=1
  -v "user_a=${RLS_USER_A}" -v "user_b=${RLS_USER_B}" -v "user_admin=${RLS_USER_ADMIN}")
COMPATIBILITY_MIGRATION="$ROOT/supabase/migrations/20261011125900_align_report_schema.sql"
PSQL+=(-v "compatibility_migration=$(node "$TESTS/prepare-sql.mjs" migration "$COMPATIBILITY_MIGRATION")")

MAXV="$("${PSQL[@]}" -At -c "SELECT coalesce(max(version), '0') FROM supabase_migrations.schema_migrations")"
# Pendente = versao do arquivo AUSENTE do ledger, nao "versao > max". Comparar com max()
# escondia buraco no meio do historico: em 2026-12-07 o ledger de producao tinha 1153
# linhas com max=20261207090305 enquanto o repo tinha 1194 migrations, e este gate
# reportava 0 pendentes — as 45 migrations das branches absorvidas nunca eram aplicadas.
APPLIED="$("${PSQL[@]}" -At -c "SELECT version FROM supabase_migrations.schema_migrations")"
PENDING=()
for m in "$ROOT"/supabase/migrations/*.sql; do
  v="$(basename "$m")"; v="${v%%_*}"
  if ! grep -qxF -- "$v" <<< "$APPLIED"; then PENDING+=("$m"); fi
done
echo "ledger remoto: $MAXV ($(wc -l <<< "$APPLIED") versoes) — migrations pendentes aplicadas em transacao: ${#PENDING[@]}"
NORMALIZED=()
for m in "${PENDING[@]}"; do
  name="$(basename "$m")"
  echo "  • $name"
  node "$TESTS/prepare-sql.mjs" migration "$m" > "$WORK/migration_$name"
  NORMALIZED+=("$WORK/migration_$name")
done

FAILED=(); SKIPPED=(); PASSED=0
for f in "$TESTS"/*.sql; do
  name="$(basename "$f")"
  [ "$name" = "schema.sql" ] && continue
  node "$TESTS/prepare-sql.mjs" fixture "$f" > "$WORK/body_$name"
  {
    echo 'BEGIN;'
    echo "SET LOCAL lock_timeout = '180s';"
    # statement_timeout tem de cobrir os 180s de lock_timeout ANTES do advisory lock:
    # com o default da role (menor que 180s) a espera pelo lock morria como
    # "canceling statement due to statement timeout", mensagem que o retry abaixo
    # não reconhece — a execução falhava em vez de tentar de novo.
    echo "SET LOCAL statement_timeout = '190s';"
    # O gate valida o isolamento e a cobertura de RLS, nao a limpeza de objetos
    # improvisados: o fixture roda em savepoint revertido, sem deixar tabela temporaria
    # public.zz_* visivel para a verificacao de cobertura (que falhava com a tabela de
    # uma execucao anterior da propria matriz).
    echo 'SAVEPOINT fixture_side_effects;'
    echo '-- probe:fixture-savepoint'
    echo "SELECT pg_advisory_xact_lock(hashtext('singu-rls-gate'));"
    echo "SET LOCAL lock_timeout = '5s';"
    echo "SET LOCAL statement_timeout = '60s';"
    for m in "${NORMALIZED[@]}"; do echo "\\i '$m'"; done
    echo "\\i '$WORK/body_$name'"
    echo 'ROLLBACK TO SAVEPOINT fixture_side_effects;'
    echo 'ROLLBACK;'
  } > "$WORK/run_$name"

  ok=0
  for attempt in 1 2 3; do
    if (cd "$TESTS" && "${PSQL[@]}" -f "$WORK/run_$name") > "$WORK/out_$name" 2>&1; then ok=1; break; fi
    # Falha passageira de conexao/pooler tambem merece nova tentativa: nao e o resultado
    # do fixture, e o gate nao pode reprovar por indisponibilidade do banco.
    grep -qE 'deadlock detected|lock timeout|ECHECKOUTTIMEOUT|unable to check out connection|PGRST002|could not connect to server|server closed the connection|connection to server .* failed' "$WORK/out_$name" || break
    echo "↻  $name: indisponibilidade do banco ou conflito de lock — tentativa $((attempt + 1))"; sleep 5
  done
  if [ "$ok" = 1 ]; then
    if grep -q 'SKIP:' "$WORK/out_$name"; then
      SKIPPED+=("$name: $(grep -o 'SKIP:.*' "$WORK/out_$name" | head -1)")
      echo "⏭️  $name PULADO"
    else
      PASSED=$((PASSED + 1)); echo "✅ $name OK"
    fi
  else
    FAILED+=("$name"); echo "❌ $name FALHOU"; cat "$WORK/out_$name"
  fi
done

echo "Resumo: ${PASSED} OK, ${#SKIPPED[@]} pulado(s), ${#FAILED[@]} falha(s)"
for s in "${SKIPPED[@]}"; do echo "::warning::RLS $s"; done
[ ${#FAILED[@]} -eq 0 ] || { echo "⚠️  Falhas: ${FAILED[*]}"; exit 1; }
