#!/usr/bin/env bash
# BD-1 / H-04 ? replay desde banco vazio.
#
# Prova que as migrations em supabase/migrations/ sobem do zero, na ordem, sem
# nenhuma falha, num PostgreSQL vazio. O teste anterior (restore-drill.yml)
# partia de um dump j? existente: se uma migration antiga quebrasse, o dump
# mascarava o problema.
#
# Uso:
#   bash scripts/migration/dr/replay-from-empty.sh [imagem]
#
# Requer Docker. A imagem padrao reproduz a versao de producao (PostgreSQL 17.6);
# a imagem `supabase/postgres` ja traz as extensoes e os schemas de plataforma.
# O stub supabase/tests/replay/stub.sql completa o que os servicos Go/Realtime
# criam em runtime (auth.users, auth.jwt(), colunas de storage.buckets, etc.) e
# que NAO vem no banco vazio.
#
#
# Cuidado ao criar tabela nova no stub: migrations posteriores usam
# CREATE TABLE IF NOT EXISTS, entao a tabela do stub nao e recriada, e qualquer
# coluna que uma migration seguinte referencie (FK, indice, policy) precisa
# existir no stub com a forma real de producao. trigger_templates e o caso vivo:
# 20261207245000 cria a FK em trigger_type_id e so 20261207250000 acrescenta a
# coluna -- sem trigger_type_id no stub o replay quebra.
# Saida: codigo 0 somente se todas as migrations aplicarem. Lista as falhas.
set -uo pipefail

# Mesmo binario de producao: a 17.6.1.100 tem defeito medido, ver
# docs/lacunas/SEGFAULT_PLPGSQL_17_6_1_100.md
IMAGEM="${1:-supabase/postgres:17.6.1.171}"
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
MIGRATIONS="$RAIZ/supabase/migrations"
STUB="$RAIZ/supabase/tests/replay/stub.sql"
CONTAINER="sing-${REPLAY_NOME:-replay}-$$"

# Garante as partições mensais de ai_gateway_metrics até o mês corrente: as migrations de 23/07/2026 criam só
# de now()-3 a now()+3 meses, e a 20261216235000 cita 2026_09..2027_01 pelo nome; sem isto o banco do zero
# quebra a cada virada de mês.
PARTICOES_SQL="select public.ensure_ai_gateway_metrics_partition(d::date) from generate_series('2026-07-01'::date, date_trunc('month', now())::date, interval '1 month') d;"

if ! command -v docker >/dev/null 2>&1; then
  echo "SKIP: Docker nao disponivel ? drill de replay exige container efemero." >&2
  exit 0
fi
[ -d "$MIGRATIONS" ] || { echo "FALHA: $MIGRATIONS nao existe" >&2; exit 1; }
[ -f "$STUB" ] || { echo "FALHA: stub ausente em $STUB" >&2; exit 1; }

limpar() { docker rm -f -v "$CONTAINER" >/dev/null 2>&1 || true; }
trap limpar EXIT

echo "== subindo $IMAGEM como $CONTAINER"
# Sem rede e sem agendador: as migrations criam rotinas e gatilhos que chamam a produção de verdade.
docker run -d --name "$CONTAINER" --network none -e POSTGRES_PASSWORD=pw "$IMAGEM" \
  postgres -D /etc/postgresql -c cron.launch_active_jobs=off >/dev/null || {
  echo "FALHA: nao foi possivel subir $IMAGEM" >&2; exit 1; }

# pg_isready sem host responde pelo socket local, que o supabase/postgres
# desliga; a espera precisa ser pelo mesmo caminho TCP usado depois.
pronto=""
for _ in $(seq 1 60); do
  if docker exec "$CONTAINER" bash -lc "pg_isready -h 127.0.0.1 -p 5432" >/dev/null 2>&1; then pronto=1; break; fi
  sleep 2
done
[ -n "$pronto" ] || { echo "FALHA: PostgreSQL nao ficou pronto" >&2; exit 1; }

# supabase/postgres: o superusuario real e supabase_admin; so via TCP a senha vale.
PSQL=(psql -q -v ON_ERROR_STOP=1)
EXEC=(docker exec -i "$CONTAINER" bash -lc)
# O superusuario real do supabase/postgres e supabase_admin; na imagem vanilla e postgres.
# pg_isready aceita conexao ANTES do servidor abrir o socket TCP: o teste tem que
# repetir ate o login funcionar, senao o script cai no ramo sem senha e o stub falha
# com "permission denied" sem motivo real.
USUARIO=""
for _ in $(seq 1 30); do
  for u in supabase_admin postgres; do
    if docker exec "$CONTAINER" bash -lc "PGPASSWORD=pw psql -h 127.0.0.1 -U $u -d postgres -tAc 'select 1'" >/dev/null 2>&1; then
      USUARIO="$u"; break
    fi
  done
  [ -n "$USUARIO" ] && break
  sleep 2
done
if [ -n "$USUARIO" ]; then
  CONN="PGPASSWORD=pw psql -h 127.0.0.1 -U $USUARIO -d postgres"
else
  CONN="psql -U postgres -d postgres"
fi

echo "== aplicando stub de plataforma"
${EXEC[@]} "$CONN -q -v ON_ERROR_STOP=1" < "$STUB" >/tmp/replay-stub.log 2>&1
if grep -qi 'ERROR:' /tmp/replay-stub.log; then
  echo "FALHA: stub nao aplicou" >&2; grep -i 'ERROR:' /tmp/replay-stub.log | head -10 >&2; exit 1
fi

echo "== aplicando migrations"
total=0; falhas=()
while IFS= read -r arquivo; do
  total=$((total+1))
  ${EXEC[@]} "$CONN -v ON_ERROR_STOP=1 -q" < "$arquivo" >/tmp/replay-um.log 2>&1
  if grep -qi 'ERROR:' /tmp/replay-um.log; then
    falhas+=("$(basename "$arquivo")")
    echo "  FALHA $(basename "$arquivo")"
    grep -i 'ERROR:' /tmp/replay-um.log | head -2 | sed 's/^/    /'
  fi
  case "$(basename "$arquivo")" in
    20260723154140_*.sql)
      ${EXEC[@]} "$CONN -v ON_ERROR_STOP=1 -q -c \"$PARTICOES_SQL\"" >/tmp/replay-part.log 2>&1
      if grep -qi 'ERROR:' /tmp/replay-part.log; then
        falhas+=("particoes-mensais")
        echo "  FALHA particoes-mensais"
        grep -i 'ERROR:' /tmp/replay-part.log | head -2 | sed 's/^/    /'
      fi ;;
  esac
done < <(find "$MIGRATIONS" -maxdepth 1 -name '*.sql' | sort)

echo "== resultado: $((total-${#falhas[@]}))/$total aplicadas, ${#falhas[@]} falha(s)"
if [ "${#falhas[@]}" -gt 0 ]; then
  printf '  %s\n' "${falhas[@]}"
  exit 1
fi

contagens=$(${EXEC[@]} "$CONN -tA -F' ' -c \"
  select (select count(*) from pg_tables where schemaname='public'),
         (select count(*) from pg_views where schemaname='public'),
         (select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public'),
         (select count(*) from pg_policies where schemaname='public')\"" 2>/dev/null | tail -1)
echo "== objetos em public (tabelas views funcoes policies): $contagens"

# Tests de contrato SQL (GS-1): rodam contra o banco recem-montado, na mesma
# transacao com ROLLBACK do proprio arquivo. Sem isso o fixture existia mas
# nunca era executado em lugar nenhum.
TESTES=("$RAIZ/supabase/tests/get_contact_sidebar_by_phone.sql" "$RAIZ/supabase/tests/check-rls-coverage.sql")
falhas_teste=()
for t in "${TESTES[@]}"; do
  [ -f "$t" ] || continue
  nome="$(basename "$t")"
  if ${EXEC[@]} "$CONN -q -v ON_ERROR_STOP=1" < "$t" >/tmp/replay-teste.log 2>&1; then
    echo "  OK teste $nome"
  else
    falhas_teste+=("$nome")
    echo "  FALHA teste $nome"
    grep -iE 'ERROR:|assert' /tmp/replay-teste.log | head -5 | sed 's/^/    /'
  fi
done
if [ "${#falhas_teste[@]}" -gt 0 ]; then
  printf '  %s\n' "${falhas_teste[@]}"
  echo "FALHA: testes SQL de contrato falharam" >&2
  exit 1
fi

echo "OK: replay desde banco vazio sem falhas"
