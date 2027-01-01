#!/usr/bin/env bash
# Banco descartável para os gates de banco do CI (matriz RLS e cobertura de RLS).
#
# Antes estes gates rodavam no banco de PRODUÇÃO: aplicavam as migrations da PR numa transação,
# seguravam advisory lock com pg_sleep e rodavam ~70 fixtures, disputando conexão e lock com os
# usuários (incidente de 10/12/2026). Aqui o mesmo gate roda num PostgreSQL efêmero:
#   - imagem supabase/postgres (mesma versão de produção), SEM REDE (--network none), pg_cron sem
#     disparar jobs: nada chega à produção, nem por pg_net;
#   - stub de plataforma (supabase/tests/replay/stub.sql) e TODAS as migrations do checkout, como em
#     scripts/migration/dr/replay-from-empty.sh. Em produção quem cria os objetos é `postgres`, cujos
#     privilégios padrão em public NÃO dão nada a anon; no container quem cria é supabase_admin, que
#     dá tudo a anon. Antes das migrations os privilégios padrão de supabase_admin em public passam a
#     ser os de `postgres` em produção (pg_default_acl medido em 16/12/2026), senão o gate acusaria
#     grants a anon que a produção não tem;
#   - ledger supabase_migrations preenchido e três usuários de prova (RLS_USER_A/B/ADMIN).
# O psql do gate fala com o container por scripts/ci/psql-descartavel/psql (docker exec).
#
# Uso: scripts/ci/banco-descartavel.sh [nome-do-container]
set -uo pipefail

NOME="${1:-singu-ci-descartavel}"
# Fixa o binario, nao so a versao: a 17.6.1.100 tem defeito medido (funcao RETURNS TABLE
# negada para authenticated cai com signal 11 em vez de 42501). Producao roda 17.6.1.159.
# Diagnostico: docs/lacunas/SEGFAULT_PLPGSQL_17_6_1_100.md
IMAGEM="${IMAGEM_DESCARTAVEL:-supabase/postgres:17.6.1.159}"
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MIGRATIONS="$RAIZ/supabase/migrations"
STUB="$RAIZ/supabase/tests/replay/stub.sql"
: "${RLS_USER_A:=00000000-0000-0000-0000-00000000000a}"
: "${RLS_USER_B:=00000000-0000-0000-0000-00000000000b}"
: "${RLS_USER_ADMIN:=00000000-0000-0000-0000-00000000000c}"

docker rm -fv "$NOME" >/dev/null 2>&1 || true
docker run -d --name "$NOME" --network none -e POSTGRES_PASSWORD=pw "$IMAGEM" \
  postgres -D /etc/postgresql -c cron.launch_active_jobs=off >/dev/null \
  || { echo "FALHA: não subiu $IMAGEM" >&2; exit 1; }

ADMIN=(docker exec -i "$NOME" env PGPASSWORD=pw psql -h 127.0.0.1 -U supabase_admin -d postgres -X -q -v ON_ERROR_STOP=1)
for _ in $(seq 1 90); do "${ADMIN[@]}" -tAc 'select 1' >/dev/null 2>&1 && break; sleep 2; done
"${ADMIN[@]}" -tAc 'select 1' >/dev/null 2>&1 || { echo "FALHA: PostgreSQL não ficou pronto" >&2; exit 1; }

echo "== stub de plataforma"
"${ADMIN[@]}" < "$STUB" > /tmp/descartavel-stub.log 2>&1 || { grep -m5 ERROR /tmp/descartavel-stub.log >&2; exit 1; }

echo "== privilégios padrão iguais aos de postgres em produção"
"${ADMIN[@]}" <<'SQL' > /tmp/descartavel-acl.log 2>&1 || { cat /tmp/descartavel-acl.log >&2; exit 1; }
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public REVOKE ALL ON TABLES FROM anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE, MAINTAIN ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT USAGE, SELECT, UPDATE ON SEQUENCES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT EXECUTE ON FUNCTIONS TO authenticated;
SQL

echo "== migrations"
# O laço roda DENTRO do contêiner: uma conexão por arquivo, como antes, mas sem abrir um "docker exec" para cada um
# (são mais de 1.300 arquivos; em máquina carregada isso levava 15 minutos).
total=0; falhas=(); versoes=()
docker exec "$NOME" mkdir -p /tmp/migrations && docker cp "$MIGRATIONS/." "$NOME:/tmp/migrations/" >/dev/null || { echo "FALHA: não copiou as migrations" >&2; exit 1; }
while IFS='|' read -r situacao arquivo erro; do
  case "$situacao" in
    ok) total=$((total + 1)); versoes+=("${arquivo%%_*}") ;;
    passo) ;; # particoes-mensais: passo do laço, não migration
    falha) total=$((total + 1)); versoes+=("${arquivo%%_*}"); falhas+=("$arquivo"); echo "  FALHA $arquivo: $erro" ;;
  esac
done < <(docker exec -i "$NOME" env PGPASSWORD=pw LC_ALL=C bash -s <<'LACO'
# Garante as partições mensais de ai_gateway_metrics até o mês corrente: as migrations de 23/07/2026 criam só
# de now()-3 a now()+3 meses (e a 20261216235000 cita 2026_09..2027_01 pelo nome); sem isto o banco do zero
# quebra a cada virada de mês.
particoes_sql="select public.ensure_ai_gateway_metrics_partition(d::date) from generate_series('2026-07-01'::date, date_trunc('month', now())::date, interval '1 month') d"
for m in /tmp/migrations/*.sql; do
  if ! psql -h 127.0.0.1 -U supabase_admin -d postgres -X -q -v ON_ERROR_STOP=1 < "$m" > /tmp/m.log 2>&1 || grep -q 'ERROR:' /tmp/m.log; then
    echo "falha|$(basename "$m")|$(grep -m1 ERROR /tmp/m.log | tr '|' ' ')"
  else echo "ok|$(basename "$m")|"; fi
  case "$(basename "$m")" in
    20260723154140_*.sql)
      if ! psql -h 127.0.0.1 -U supabase_admin -d postgres -X -q -v ON_ERROR_STOP=1 -c "$particoes_sql" > /tmp/m.log 2>&1 || grep -q 'ERROR:' /tmp/m.log; then
        echo "falha|particoes-mensais|$(grep -m1 ERROR /tmp/m.log | tr '|' ' ')"
      else echo "passo|particoes-mensais|"; fi ;;
  esac
done
LACO
)
esperadas="$(find "$MIGRATIONS" -maxdepth 1 -name '*.sql' | wc -l)"
[ "$total" -eq "$esperadas" ] || { echo "FALHA: rodaram $total de $esperadas migrations" >&2; exit 1; }
echo "== $((total - ${#falhas[@]}))/$total aplicadas"
[ "${#falhas[@]}" -eq 0 ] || { echo "FALHA: migrations não aplicaram no banco descartável" >&2; exit 1; }

echo "== dono dos objetos = postgres (como em produção)"
"${ADMIN[@]}" <<'SQL' > /tmp/descartavel-dono.log 2>&1 || { cat /tmp/descartavel-dono.log >&2; exit 1; }
DO $dono$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT c.oid, c.relkind, format('%I.%I', n.nspname, c.relname) AS nome
      FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
     WHERE n.nspname IN ('public', '_dormant', 'zapp_history', 'reporting')
       AND c.relkind IN ('r', 'p', 'v', 'm', 'S', 'f')
       AND pg_get_userbyid(c.relowner) = 'supabase_admin'
       AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid AND d.deptype = 'e')
       AND NOT (c.relkind = 'S' AND EXISTS (SELECT 1 FROM pg_depend d WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid AND d.deptype IN ('a', 'i')))
  LOOP
    EXECUTE format('ALTER %s %s OWNER TO postgres',
      CASE r.relkind WHEN 'v' THEN 'VIEW' WHEN 'm' THEN 'MATERIALIZED VIEW' WHEN 'S' THEN 'SEQUENCE'
                     WHEN 'f' THEN 'FOREIGN TABLE' ELSE 'TABLE' END, r.nome);
  END LOOP;
  FOR r IN
    SELECT p.oid::regprocedure AS sig
      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname IN ('public', '_dormant', 'zapp_history', 'reporting')
       AND pg_get_userbyid(p.proowner) = 'supabase_admin'
       AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.deptype = 'e')
  LOOP
    EXECUTE format('ALTER ROUTINE %s OWNER TO postgres', r.sig);
  END LOOP;
END $dono$;
SQL

echo "== tabela de arquivos protegida (como o serviço de verdade cria)"
"${ADMIN[@]}" <<'SQL' > /tmp/descartavel-arquivos.log 2>&1 || { cat /tmp/descartavel-arquivos.log >&2; exit 1; }
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
GRANT ALL ON storage.objects TO postgres WITH GRANT OPTION;
GRANT SELECT, INSERT, UPDATE, DELETE ON storage.objects TO anon, authenticated, service_role;
SQL

echo "== ledger e usuários de prova"
{
  echo "CREATE SCHEMA IF NOT EXISTS supabase_migrations;"
  echo "CREATE TABLE IF NOT EXISTS supabase_migrations.schema_migrations (version text PRIMARY KEY, statements text[], name text);"
  printf "INSERT INTO supabase_migrations.schema_migrations(version) VALUES %s ON CONFLICT DO NOTHING;\n" \
    "$(printf "('%s')," "${versoes[@]}" | sed 's/,$//')"
  cat <<SQL
INSERT INTO public.config_regras_negocio (chave, valor) VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'rls.example.invalid')
ON CONFLICT (chave) DO UPDATE SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'rls.example.invalid');
INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
  ('$RLS_USER_A', 'user-a@rls.example.invalid', '{"first_name":"Prova","last_name":"A"}'),
  ('$RLS_USER_B', 'user-b@rls.example.invalid', '{"first_name":"Prova","last_name":"B"}'),
  ('$RLS_USER_ADMIN', 'admin@rls.example.invalid', '{"first_name":"Prova","last_name":"Admin"}')
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.profiles(id, email, is_active)
SELECT u.id, u.email, true FROM auth.users u WHERE u.email LIKE '%@rls.example.invalid'
ON CONFLICT (id) DO UPDATE SET is_active = true;
INSERT INTO public.user_roles(user_id, role) VALUES ('$RLS_USER_ADMIN', 'admin') ON CONFLICT DO NOTHING;
SQL
} | "${ADMIN[@]}" > /tmp/descartavel-seed.log 2>&1 || { cat /tmp/descartavel-seed.log >&2; exit 1; }
echo "OK: banco descartável $NOME pronto"
