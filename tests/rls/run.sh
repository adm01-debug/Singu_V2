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

PSQL=(psql -X -q -v ON_ERROR_STOP=1
  -v "user_a=${RLS_USER_A}" -v "user_b=${RLS_USER_B}" -v "user_admin=${RLS_USER_ADMIN}")
COMPATIBILITY_MIGRATION="$ROOT/supabase/migrations/20261011125900_align_report_schema.sql"
PSQL+=(-v "compatibility_migration=$(node "$TESTS/prepare-sql.mjs" migration "$COMPATIBILITY_MIGRATION")")

# As leituras de ledger abaixo nao tinham retentativa: com varios runs de PR em paralelo
# o pooler do banco de producao recusa conexao por 15s (`ECHECKOUTTIMEOUT: unable to check
# out connection from the pool`) e o gate morria ali, antes de aplicar qualquer fixture.
# O sintoma virava "gate quebrado" em PRs que nao tocavam no banco.
psql_retry() {
  local out attempt
  for attempt in 1 2 3 4 5; do
    if out="$("${PSQL[@]}" "$@" 2>"$WORK/psql_err.log")"; then
      printf '%s\n' "$out"
      return 0
    fi
    if grep -qE 'ECHECKOUTTIMEOUT|unable to check out connection|could not connect|server closed the connection' "$WORK/psql_err.log"; then
      echo "↻  leitura do ledger: pool de conexao recusou — tentativa $((attempt + 1))" >&2
      sleep 5
      continue
    fi
    cat "$WORK/psql_err.log" >&2
    return 1
  done
  cat "$WORK/psql_err.log" >&2
  return 1
}

MAXV="$(psql_retry -At -c "SELECT coalesce(max(version), '0') FROM supabase_migrations.schema_migrations")"
# Pendente = versao do arquivo AUSENTE do ledger, nao "versao > max". Comparar com max()
# escondia buraco no meio do historico: em 2026-12-07 o ledger de producao tinha 1153
# linhas com max=20261207090305 enquanto o repo tinha 1194 migrations, e este gate
# reportava 0 pendentes — as 45 migrations das branches absorvidas nunca eram aplicadas.
APPLIED="$(psql_retry -At -c "SELECT version FROM supabase_migrations.schema_migrations")"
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
# Reaplicar as migrations pendentes em cada uma das 64 fixtures custa caro quando o
# ledger esta atrasado: no run 48462969607 as 31 pendentes levaram ~24 min por
# fixture (~25 h no total, contra o limite de 6 h do job), e o gate ficou vermelho
# em todos os branches. A matriz passa a rodar numa transacao unica: as pendentes
# sao aplicadas uma vez e cada fixture roda em savepoint revertido, entao toda
# fixture continua vendo o schema "banco + branch" sem pagar a aplicacao 64 vezes.
FIXTURE_MARKER="GATE_FIXTURE_INICIO"
FIXTURES=()
for f in "$TESTS"/*.sql; do
  name="$(basename "$f")"
  [ "$name" = "schema.sql" ] && continue
  node "$TESTS/prepare-sql.mjs" fixture "$f" > "$WORK/body_$name"
  FIXTURES+=("$name")
done

{
  echo 'BEGIN;'
  # As migrations pendentes fazem DDL em tabelas que estao em producao: com 5s de
  # espera por lock o bloco inteiro aborta assim que o trafego segura a tabela
  # (run 152495785768: todas as tentativas em lock timeout). O DDL ganha 90s de
  # espera, ainda dentro do statement_timeout de 180s; logo depois o limite volta
  # a 5s para os fixtures, que rodam na sequencia.
  echo "SET LOCAL lock_timeout = '90s';"
  # A matriz roda contra o banco de producao: com o volume atual, uma fixture que
  # le as views do dashboard (contagens globais em interactions/companies) passa dos
  # 60s e derrubava o gate em PRs que nem tocavam no banco. 180s cobre a medicao
  # real sem esconder loop infinito.
  echo "SET LOCAL statement_timeout = '180s';"
  for m in "${NORMALIZED[@]}"; do echo "\\i '$m'"; done
  echo "SET LOCAL lock_timeout = '5s';"
  # O gate valida o isolamento e a cobertura de RLS, nao a limpeza de objetos
  # improvisados: cada fixture roda em savepoint revertido, sem deixar tabela
  # temporaria public.zz_* visivel para a verificacao de cobertura.
  echo 'SAVEPOINT fixture_side_effects;'
  for name in "${FIXTURES[@]}"; do
    # O marcador sai pelos dois canais: cada um vai para o seu arquivo e tem de saber de que teste e cada linha.
    echo "\\echo $FIXTURE_MARKER $name"
    echo "\\warn $FIXTURE_MARKER $name"
    echo "\\i '$WORK/body_$name'"
    # Dez fixtures fazem \set ON_ERROR_STOP on, que vale para o resto da sessão: depois delas o primeiro
    # erro encerrava o psql e as fixtures seguintes nunca rodavam. Volta ao modo da matriz a cada fixture.
    echo "\\set ON_ERROR_STOP off"
    echo 'ROLLBACK TO SAVEPOINT fixture_side_effects;'
  done
  echo 'ROLLBACK;'
  # Prova de que a sessao chegou ao fim: sem ela, a conexao que cai no ultimo teste sem escrever erro passava por aprovada.
  echo "\\warn GATE_FIM"
} > "$WORK/gate.sql"

# ON_ERROR_STOP=0 porque a matriz inteira roda na mesma transacao: o erro de uma
# fixture aborta o bloco, o ROLLBACK TO SAVEPOINT seguinte recupera e as demais
# rodam normalmente. O desfecho de cada fixture sai da propria saida do psql.
# Padrao de indisponibilidade do banco (pooler/PostgREST), nao de resultado do fixture.
# Em uma so definicao: o retry da matriz e o relato de banco fora leem a mesma lista.
INFRA_RE='deadlock detected|lock timeout|DD-137: supplier_evaluations ocupada|ECHECKOUTTIMEOUT|unable to check out connection|PGRST002|could not connect to server|server closed the connection|connection to server .* failed|canceling statement due to statement timeout'

PSQL_GATE=( "${PSQL[@]/ON_ERROR_STOP=1/ON_ERROR_STOP=0}" )
for attempt in 1 2 3; do
  # Saida e erro em arquivos separados, juntados depois. Os dois no mesmo arquivo se misturavam no meio da linha: o marcador
  # sumia ("NÃO EXECUTOU" de um teste que rodou) e o erro de um teste podia cair no trecho de outro, sem ser contado.
  (cd "$TESTS" && "${PSQL_GATE[@]}" -f "$WORK/gate.sql") > "$WORK/gate.stdout" 2> "$WORK/gate.stderr" || true
  { cat "$WORK/gate.stdout"; echo "$FIXTURE_MARKER -"; cat "$WORK/gate.stderr"; } > "$WORK/gate.out"
  grep -qE "$INFRA_RE" "$WORK/gate.out" || break
  # Nao espera depois da ULTIMA tentativa: aquele sleep nao precede nada.
  [ "$attempt" -lt 3 ] || break
  # Espera crescente (5s, 15s): espera fixa devolve carga a um pool que ainda esta
  # esgotado, e o retry vira parte do problema que tenta contornar.
  espera=$((attempt * 10 - 5))
  echo "↻  matriz: conflito de conexão/lock/timeout com o banco — tentativa $((attempt + 1)) em ${espera}s"; sleep "$espera"
done

if grep -qE 'migration_[0-9]+_[a-z0-9_]+\.sql:[0-9]+: (ERROR|FATAL)' "$WORK/gate.out"; then
  echo "::error::migrations pendentes não aplicaram no schema de teste"
  grep -E 'migration_[0-9]+_[a-z0-9_]+\.sql:[0-9]+: (ERROR|FATAL)' "$WORK/gate.out" | head -5
fi

awk -F' ' -v out="$WORK" 'index($0, "GATE_FIXTURE_INICIO ")==1 {name=$2; next} name != "" {print > (out "/seg_" name)}' "$WORK/gate.out"

if ! grep -qE "^$FIXTURE_MARKER [^-]" "$WORK/gate.out"; then  # o "-" separa saida e erro, nao e teste
  # Banco fora nao se conserta repetindo a matriz: diz o que e, sem mascarar como
  # divergencia de RLS. Foi assim que o gate passou de vitima a causa do incidente.
  if grep -qE "$INFRA_RE" "$WORK/gate.out"; then
    echo "::error::Banco indisponivel depois de 3 tentativas — gate interrompido sem rodar fixture. Nao e divergencia de RLS: ver o pool do Supavisor (max_connections=60) e as execucoes simultaneas de CI."
  else
    echo "::error::a matriz não executou nenhuma fixture"
  fi
  tail -30 "$WORK/gate.out"
  exit 1
fi

for name in "${FIXTURES[@]}"; do
  seg="$WORK/seg_$name"
  # Fixture que nem começou (a sessão do gate caiu antes dela) não pode contar como OK: sem o
  # marcador dela na saída, o segmento não existe e o grep de ERROR abaixo dava "aprovado".
  if ! grep -qxF "$FIXTURE_MARKER $name" "$WORK/gate.out"; then
    FAILED+=("$name"); echo "❌ $name NÃO EXECUTOU (a matriz parou antes desta fixture)"
  # O psql diz de que arquivo e o erro: procura na saida inteira, para nenhum escapar.
  elif grep -qE "body_$name:[0-9]+: (ERROR|FATAL)" "$WORK/gate.out"; then
    FAILED+=("$name"); echo "❌ $name FALHOU"; cat "$seg"
  elif grep -q 'SKIP:' "$seg" 2>/dev/null; then
    SKIPPED+=("$name: $(grep -o 'SKIP:.*' "$seg" | head -1)"); echo "⏭️  $name PULADO"
  else
    PASSED=$((PASSED + 1)); echo "✅ $name OK"
  fi
done

if ! grep -qxF GATE_FIM "$WORK/gate.out"; then
  FAILED+=("(fim)"); echo "❌ a sessao do banco caiu antes do fim: o ultimo teste iniciado nao tem resultado"
fi

echo "Resumo: ${PASSED} OK, ${#SKIPPED[@]} pulado(s), ${#FAILED[@]} falha(s)"
for s in "${SKIPPED[@]}"; do echo "::warning::RLS $s"; done
[ ${#FAILED[@]} -eq 0 ] || { echo "⚠️  Falhas: ${FAILED[*]}"; exit 1; }
