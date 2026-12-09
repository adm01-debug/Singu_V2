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

# Padrao de indisponibilidade do banco (pooler/PostgREST), nao de resultado do fixture.
# Em uma so definicao: o retry por arquivo e a parada antecipada leem a mesma lista.
INFRA_RE='deadlock detected|lock timeout|ECHECKOUTTIMEOUT|unable to check out connection|PGRST002|could not connect to server|server closed the connection|connection to server .* failed'

FAILED=(); SKIPPED=(); PASSED=0
BANCO_FORA=''
for f in "$TESTS"/*.sql; do
  name="$(basename "$f")"
  [ "$name" = "schema.sql" ] && continue
  node "$TESTS/prepare-sql.mjs" fixture "$f" > "$WORK/body_$name"
  {
    echo 'BEGIN;'
    # Espera pelo advisory lock. Era 180s, dimensionado para a disputa de ate 45
    # execucoes simultaneas de CI; essa disputa saiu na raiz em 09/12 (os gates de
    # banco deixaram o caminho de PR), e 180s por arquivo x 65 arquivos x 3 tentativas
    # significava, no pior caso, uma conexao do pooler presa por ~10 min por arquivo —
    # com max_connections=60 era isso que esgotava o pool e derrubava a producao.
    # Com uma execucao por vez o lock esta livre de imediato; 30s cobre so a disputa
    # com o trafego real do banco. Diminuir aqui e seguro: o que falta vira retry.
    echo "SET LOCAL lock_timeout = '30s';"
    # INVARIANTE: statement_timeout tem de ser MAIOR que o lock_timeout acima. Com o
    # default da role (menor) a espera pelo lock morria como "canceling statement due
    # to statement timeout", mensagem que o retry abaixo nao reconhece — a execucao
    # falhava em vez de tentar de novo. Mexeu num, mexa no outro.
    echo "SET LOCAL statement_timeout = '40s';"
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
  infra=''
  for attempt in 1 2 3; do
    if (cd "$TESTS" && "${PSQL[@]}" -f "$WORK/run_$name") > "$WORK/out_$name" 2>&1; then ok=1; break; fi
    # Falha passageira de conexao/pooler tambem merece nova tentativa: nao e o resultado
    # do fixture, e o gate nao pode reprovar por indisponibilidade do banco.
    grep -qE "$INFRA_RE" "$WORK/out_$name" || break
    infra=1
    # Nao espera depois da ULTIMA tentativa: aquele sleep nao precede nada. Era assim
    # no original (3 esperas de 5s para 3 tentativas) e so custava 5s; com a espera
    # crescente custaria 25s por arquivo, atrasando justamente o relato do erro.
    [ "$attempt" -lt 3 ] || break
    # Espera crescente (5s, 15s): a espera fixa de 5s devolvia carga a um pool que
    # ainda estava esgotado, e o retry virava parte do problema que tenta contornar.
    espera=$((attempt * 10 - 5))
    echo "↻  $name: indisponibilidade do banco ou conflito de lock — tentativa $((attempt + 1)) em ${espera}s"
    sleep "$espera"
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
    # Banco fora nao se conserta percorrendo os arquivos restantes: cada um seria mais
    # 3 tentativas e mais conexoes sobre um pool ja esgotado — foi assim que o gate
    # passou de vitima a causa. Para aqui e diz o que e, sem mascarar como falha de RLS.
    if [ -n "$infra" ]; then BANCO_FORA="$name"; break; fi
  fi
done

if [ -n "$BANCO_FORA" ]; then
  # Contado por glob, nao por `ls | grep -c`: sob `set -euo pipefail` um grep sem acerto
  # devolve 1 e mataria o script exatamente no caminho de erro que ele tenta reportar.
  total=0
  for g in "$TESTS"/*.sql; do [ "$(basename "$g")" = 'schema.sql' ] || total=$((total + 1)); done
  restantes=$(( total - PASSED - ${#SKIPPED[@]} - ${#FAILED[@]} ))
  echo "::error::Banco indisponivel em $BANCO_FORA depois de 3 tentativas — gate interrompido com $restantes arquivo(s) sem rodar. Nao e divergencia de RLS: ver o pool do Supavisor (max_connections=60) e as execucoes simultaneas de CI."
  exit 1
fi

echo "Resumo: ${PASSED} OK, ${#SKIPPED[@]} pulado(s), ${#FAILED[@]} falha(s)"
for s in "${SKIPPED[@]}"; do echo "::warning::RLS $s"; done
[ ${#FAILED[@]} -eq 0 ] || { echo "⚠️  Falhas: ${FAILED[*]}"; exit 1; }
