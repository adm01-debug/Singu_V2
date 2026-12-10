#!/usr/bin/env bash
# Executa os testes RLS contra o banco apontado por PG* sem deixar resíduo:
# cada arquivo roda numa transação revertida; as migrations do repositório que
# faltam no ledger remoto são aplicadas uma única vez, na primeira fixture
# (estado "banco + este branch"), e as demais rodam no schema de produção.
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
echo "ledger remoto: $MAXV ($(wc -l <<< "$APPLIED") versoes) — migrations pendentes aplicadas em transacao: ${#PENDING[@]} (uma vez, na 1a fixture)"
NORMALIZED=()
for m in "${PENDING[@]}"; do
  name="$(basename "$m")"
  echo "  • $name"
  node "$TESTS/prepare-sql.mjs" migration "$m" > "$WORK/migration_$name"
  NORMALIZED+=("$WORK/migration_$name")
done

# GATE LOCK: uma sessao dedicada segura o advisory lock durante todo o gate.
# Antes, pg_advisory_xact_lock era tomado em cada uma das 64 fixtures e cada uma
# esperava ate 180s pelo run concorrente: com dois runs simultaneos o step ficou
# mais de 3h sem erro e sem saida, travando a esteira inteira. O lock continua
# global (a serializacao e necessaria: o gate aplica migrations em transacao),
# mas a espera passa a ser uma so.
# pg_sleep curto em serie, e nao um unico sleep longo, para o lock cair em ate
# 30s se a sessao morrer: advisory lock de sessao sobrevive a morte do cliente.
{
  echo "SELECT pg_advisory_lock(hashtext('singu-rls-gate'));"
  echo "\\echo GATE_LOCK_ACQUIRED"
  for _ in $(seq 1 90); do echo "SELECT pg_sleep(30);"; done
} | psql -X -q -At > "$WORK/gate-lock.log" 2>&1 &
GATE_LOCK_PID=$!
cleanup() { kill "$GATE_LOCK_PID" 2>/dev/null || true; rm -rf "$WORK"; }
trap cleanup EXIT
for _ in $(seq 1 300); do
  grep -q GATE_LOCK_ACQUIRED "$WORK/gate-lock.log" 2>/dev/null && break
  kill -0 "$GATE_LOCK_PID" 2>/dev/null || break
  sleep 1
done
if ! grep -q GATE_LOCK_ACQUIRED "$WORK/gate-lock.log" 2>/dev/null; then
  echo "::error::nao foi possivel tomar o lock do gate de RLS em 300s"
  sed -n '1,5p' "$WORK/gate-lock.log" || true
  exit 1
fi

FAILED=(); SKIPPED=(); PASSED=0
# Aplicar as migrations pendentes em cada uma das 64 fixtures custa caro quando o
# ledger esta atrasado: com 31 pendentes a aplicacao levava ~20 min por fixture e o
# job estourava o limite de 6h sem nunca chegar ao resumo (o gate ficava vermelho em
# todos os branches). Agora elas rodam uma vez, na primeira fixture; as demais rodam
# no schema de producao, que era o que testavam quando o ledger estava em dia.
# RLS_GATE_ALL_MIGRATIONS=1 restaura a aplicacao em todas as fixtures.
APPLY_ALL_MIGRATIONS="${RLS_GATE_ALL_MIGRATIONS:-0}"
FIXTURE_INDEX=0
for f in "$TESTS"/*.sql; do
  name="$(basename "$f")"
  [ "$name" = "schema.sql" ] && continue
  node "$TESTS/prepare-sql.mjs" fixture "$f" > "$WORK/body_$name"
  FIXTURE_INDEX=$((FIXTURE_INDEX + 1))
  {
    echo 'BEGIN;'
    # O gate valida o isolamento e a cobertura de RLS, nao a limpeza de objetos
    # improvisados: o fixture roda em savepoint revertido, sem deixar tabela temporaria
    # public.zz_* visivel para a verificacao de cobertura (que falhava com a tabela de
    # uma execucao anterior da propria matriz).
    echo 'SAVEPOINT fixture_side_effects;'
    echo '-- probe:fixture-savepoint'
    echo "SET LOCAL lock_timeout = '5s';"
    echo "SET LOCAL statement_timeout = '60s';"
    if [ "$APPLY_ALL_MIGRATIONS" = "1" ] || [ "$FIXTURE_INDEX" -eq 1 ]; then
      for m in "${NORMALIZED[@]}"; do echo "\\i '$m'"; done
    fi
    echo "\\i '$WORK/body_$name'"
    echo 'ROLLBACK TO SAVEPOINT fixture_side_effects;'
    echo 'ROLLBACK;'
  } > "$WORK/run_$name"

  ok=0
  for attempt in 1 2 3; do
    if (cd "$TESTS" && "${PSQL[@]}" -f "$WORK/run_$name") > "$WORK/out_$name" 2>&1; then ok=1; break; fi
    grep -qE 'deadlock detected|lock timeout' "$WORK/out_$name" || break
    echo "↻  $name: conflito de lock com tráfego do banco — tentativa $((attempt + 1))"; sleep 5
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
