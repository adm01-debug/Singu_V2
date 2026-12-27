#!/usr/bin/env bash
# Backend descartável dos testes de navegador: login, API e edge functions deste checkout sobre o banco de
# scripts/ci/banco-descartavel.sh. Nenhum segredo e nenhum acesso à produção: tudo roda no espaço de rede do banco,
# que não tem rede (--network none), e o navegador chega por um soquete Unix.
#
# Uso: backend-descartavel/subir.sh [contêiner-do-banco] [porta]
# Escreve em $GITHUB_ENV (ou na saída) as variáveis que o build e o Playwright usam.
set -euo pipefail
BANCO="${1:-singu-ci-descartavel}"; PORTA="${2:-54321}"
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; RAIZ="${RAIZ:-$(cd "$AQUI/../../.." && pwd)}"
IMG_AUTH="${IMG_AUTH:-public.ecr.aws/supabase/gotrue:v2.200.0}"
IMG_API="${IMG_API:-public.ecr.aws/supabase/postgrest:v16.8}"
IMG_DENO="${IMG_DENO:-denoland/deno:2.9.7}"
CACHE="${DENO_DIR:-$HOME/.cache/deno}"
SOQ="$(mktemp -d)"; chmod 777 "$SOQ"
URL="http://127.0.0.1:$PORTA"
EMAIL="e2e@rls.example.invalid"; SENHA="$(openssl rand -hex 12)Aa1!"; SEGREDO="$(openssl rand -hex 32)"
jwt() { node -e '
  const c=require("node:crypto"),b=(o)=>Buffer.from(JSON.stringify(o)).toString("base64url"),t=Math.floor(Date.now()/1000);
  const p=b({alg:"HS256",typ:"JWT"})+"."+b({iss:"descartavel",role:process.argv[1],iat:t,exp:t+86400});
  process.stdout.write(p+"."+c.createHmac("sha256",process.argv[2]).update(p).digest("base64url"))' "$1" "$SEGREDO"; }
ANON="$(jwt anon)"; SERVICO="$(jwt service_role)"
sql() { docker exec -i "$BANCO" env PGPASSWORD=pw psql -h 127.0.0.1 -U supabase_admin -d postgres -X -q -v ON_ERROR_STOP=1 "$@"; }

echo "== papéis dos serviços"
sql <<'SQL'
ALTER ROLE authenticator LOGIN PASSWORD 'pw';
ALTER ROLE supabase_auth_admin LOGIN PASSWORD 'pw';
GRANT anon, authenticated, service_role TO authenticator;
-- O andaime cria as tabelas de auth como supabase_admin; em produção o dono é o serviço de login.
DO $$ DECLARE r record; BEGIN
  FOR r IN SELECT format('ALTER %s %I.%I OWNER TO supabase_auth_admin', CASE c.relkind WHEN 'S' THEN 'SEQUENCE' WHEN 'v' THEN 'VIEW' ELSE 'TABLE' END, 'auth', c.relname) AS c
           FROM pg_class c WHERE c.relnamespace = 'auth'::regnamespace AND c.relkind IN ('r','p','v','S')
             AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.objid = c.oid AND d.deptype IN ('a','i') AND c.relkind = 'S')
  LOOP EXECUTE r.c; END LOOP;
  FOR r IN SELECT format('ALTER ROUTINE %s OWNER TO supabase_auth_admin', p.oid::regprocedure) AS c FROM pg_proc p WHERE p.pronamespace = 'auth'::regnamespace
  LOOP EXECUTE r.c; END LOOP;
END $$;
SQL

subir() { local nome="$1"; shift; docker rm -fv "$BANCO-$nome" >/dev/null 2>&1 || true; docker run -d --name "$BANCO-$nome" --network "container:$BANCO" "$@" >/dev/null; }
echo "== login"
AUTH_ENV=(-e GOTRUE_API_HOST=127.0.0.1 -e GOTRUE_API_PORT=9999 -e API_EXTERNAL_URL="$URL/auth/v1" -e GOTRUE_SITE_URL=http://localhost:8080
  -e GOTRUE_DB_DRIVER=postgres -e DATABASE_URL=postgres://supabase_auth_admin:pw@127.0.0.1:5432/postgres -e GOTRUE_DB_DATABASE_URL=postgres://supabase_auth_admin:pw@127.0.0.1:5432/postgres
  -e GOTRUE_JWT_SECRET="$SEGREDO" -e GOTRUE_JWT_EXP=3600 -e GOTRUE_JWT_AUD=authenticated -e GOTRUE_JWT_DEFAULT_GROUP_NAME=authenticated -e GOTRUE_JWT_ADMIN_ROLES=service_role
  -e GOTRUE_EXTERNAL_EMAIL_ENABLED=true -e GOTRUE_MAILER_AUTOCONFIRM=true -e GOTRUE_DISABLE_SIGNUP=true -e GOTRUE_LOG_LEVEL=warn)
docker run --rm --network "container:$BANCO" "${AUTH_ENV[@]}" "$IMG_AUTH" auth migrate
subir auth "${AUTH_ENV[@]}" "$IMG_AUTH" auth
echo "== API"
subir api -e PGRST_DB_URI=postgres://authenticator:pw@127.0.0.1:5432/postgres -e PGRST_DB_SCHEMAS="${ESQUEMAS:-public}" -e PGRST_DB_ANON_ROLE=anon \
  -e PGRST_JWT_SECRET="$SEGREDO" -e PGRST_DB_MAX_ROWS=1000 -e PGRST_SERVER_HOST=127.0.0.1 -e PGRST_SERVER_PORT=3000 "$IMG_API"
echo "== funções"
subir porta -v "$RAIZ/supabase:/repo/supabase:ro" -v "$CACHE:/deno-dir" -v "$AQUI:/porta:ro" -v "$SOQ:/soq" -e DENO_DIR=/deno-dir -e SOQUETE=/soq/porta.sock --user 0 \
  -e SUPABASE_URL=http://127.0.0.1:8000 -e SUPABASE_ANON_KEY="$ANON" -e SUPABASE_SERVICE_ROLE_KEY="$SERVICO" -e EXTERNAL_SUPABASE_URL=http://127.0.0.1:8000 \
  -e EXTERNAL_SUPABASE_SERVICE_ROLE_KEY="$SERVICO" -e CRON_SECRET=descartavel "$IMG_DENO" run --cached-only --no-lock --allow-all /porta/porta.ts
nohup node "$AQUI/ponte.mjs" "$PORTA" "$SOQ/porta.sock" >/dev/null 2>&1 &
espera() { for _ in $(seq 1 120); do curl -fsS -m 5 -o /dev/null -H "apikey: $SERVICO" "$URL$1" 2>/dev/null && return 0; sleep 1; done
  echo "FALHA: $1 não respondeu" >&2; for n in auth api porta; do echo "--- $n" >&2; docker logs --tail 25 "$BANCO-$n" >&2 || true; done; return 1; }
espera /pronto; espera /auth/v1/health; espera "/rest/v1/profiles?select=id&limit=1"

echo "== usuário de teste"
ID="$(curl -fsS "$URL/auth/v1/admin/users" -H "apikey: $SERVICO" -H "authorization: Bearer $SERVICO" -H 'content-type: application/json' \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$SENHA\",\"email_confirm\":true,\"user_metadata\":{\"first_name\":\"Teste\",\"last_name\":\"E2E\"}}" | node -pe 'JSON.parse(require("fs").readFileSync(0,"utf8")).id')"
sql -v id="$ID" -v email="$EMAIL" <<'SQL'
INSERT INTO public.profiles(id, email, is_active) VALUES (:'id', :'email', true) ON CONFLICT (id) DO UPDATE SET is_active = true;
-- O contato que e2e/support/contacts.ts criaria na primeira vez; a conta de teste da produção também já tem um.
INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (:'id', 'Contato E2E', 'Jornada Logada');
SQL
{
  echo "VITE_SUPABASE_URL=$URL"; echo "VITE_SUPABASE_PUBLISHABLE_KEY=$ANON"
  echo "E2E_USER_EMAIL=$EMAIL"; echo "E2E_USER_PASS=$SENHA"; echo "E2E_BACKEND_DESCARTAVEL=1"
} >> "${GITHUB_ENV:-/dev/stdout}"
echo "OK: backend descartável em $URL"
