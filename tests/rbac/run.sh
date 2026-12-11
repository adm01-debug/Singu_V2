#!/usr/bin/env bash
# Testes de RBAC que precisam de um banco descartável (não tocam o banco do gate RLS): monta a
# fixture e roda o MESMO teste sem a correção (tem de reprovar) e com a correção (tem de passar).
# Exige DOCKER ou um POSTGRESQL_URL apontando para uma instância descartável (cria o banco $TESTE).
# Rodar: bash tests/rbac/run.sh
set -euo pipefail


AQUI="$(cd "$(dirname "$0")" && pwd)"
RAIZ="$(cd "$AQUI/../.." && pwd)"
PSQL=(psql -X -q -w -v ON_ERROR_STOP=1)  # -w: nunca pedir senha (travaria o CI)
TESTE=singu_rbac_teste

if [ -n "${POSTGRESQL_URL:-}" ]; then
  BASE="${POSTGRESQL_URL%/*}"
  PSQL_T=("${PSQL[@]}" "$BASE/$TESTE")
  recriar() { dropdb -w --if-exists -f "$BASE/$TESTE" >/dev/null 2>&1 || true; createdb -w --template template0 "$BASE/$TESTE"; }
  limpar()  { :; }
  # copiar para dentro do container e rodar com -f: o `docker exec -i` entrega o arquivo em pedacos
  aplicar() { docker cp "$1" "$NOME:/tmp/$(basename "$1")" >/dev/null; "${PSQL_T[@]}" -f "/tmp/$(basename "$1")" </dev/null; }
else
  command -v docker >/dev/null || { echo "::warning::sem docker e sem POSTGRESQL_URL - testes de RBAC pulados"; exit 0; }
  NOME="singu_rbac_$$"
  docker run -d --rm --name "$NOME" -e POSTGRES_PASSWORD=x -e POSTGRES_DB=postgres postgres:16-alpine >/dev/null
  limpar() { docker rm -f -v "$NOME" >/dev/null 2>&1 || true; }
  :
  # pg_isready pode passar antes de o initdb terminar; quem confirma e uma consulta de verdade
  pronto=0
  for _ in $(seq 1 60); do
    if docker exec "$NOME" psql -X -q -w -U postgres -d postgres -c 'select 1' >/dev/null 2>&1; then pronto=1; break; fi
    sleep 1
  done
  [ "$pronto" = 1 ] || { echo "FALHA: o container $NOME nao aceitou conexoes em 60s"; exit 1; }
  # -P pager=off: sem pager nada fica pendente entre os arquivos do teste.
  PSQL_T=(docker exec -i "$NOME" "${PSQL[@]}" --no-psqlrc -P pager=off -U postgres -d "$TESTE")
  # o banco e criado a partir de template0 (o template1 do container recem-criado pode estar em uso)
  recriar() {
    docker exec "$NOME" dropdb -U postgres --if-exists -f "$TESTE" >/dev/null 2>&1 || true
    for _ in $(seq 1 30); do
      docker exec "$NOME" createdb -U postgres --template template0 "$TESTE" >/dev/null 2>&1 && return 0
      sleep 1
    done
    echo "FALHA: nao foi possivel criar o banco $TESTE"
    return 1
  }
  # `docker exec -i` entrega o arquivo em pedacos e o psql perde CREATE FUNCTION e meta-comandos
  # lidos por stdin; por isso o arquivo e copiado para dentro do container e executado com -f.
  # -i + stdin de /dev/null: sem isso o psql herda o stdin da funcao (que sob `bash run.sh` e o
  # proprio script), o -q nao vale e o arquivo pode ser lido como se tivesse vindo de stdin.
  aplicar() {
    docker cp "$1" "$NOME:/tmp/$(basename "$1")" >/dev/null
    "${PSQL_T[@]}" -f "/tmp/$(basename "$1")" </dev/null
  }
fi
falhas=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# $1 = sim (com a migration) | nao (com a função antiga)
montar() {
  recriar
  aplicar "$AQUI/rbac_has_role_nao_expoe_papeis.setup.sql"
  aplicar "$AQUI/rbac_has_role_nao_expoe_papeis.controle.sql" || { echo "FALHA: controle"; return 1; }  # derruba as policies de admin e valida a RLS
  # Estado de producao ANTES da correcao, na ordem em que o frontend depende dele:
  #   1) `Users can view their own roles` (da fixture) e a RPC user_roles: cada conta ve a propria linha;
  #   2) `Admins can view all roles` chama has_role DEFINER: sem a correcao ela e passe livre e o admin
  #      le papel alheio. A migration reescreve ESSA policy para has_role_interno; se ela nao existir
  #      antes, a migration nao tem o que corrigir e nenhum cenario prova o vazamento.
  aplicar "$AQUI/rbac_has_role_antes.sql" || return 1
  aplicar "$AQUI/rbac_has_role_nao_expoe_papeis.policies.sql" || return 1
  if [ "$1" = "sim" ]; then
    aplicar "$RAIZ/supabase/migrations/20261204120000_rbac_has_role_nao_expoe_papeis.sql" || return 1
  fi
  aplicar "$AQUI/steps/00_preambulo.sql" || return 1
}

# Roda os passos (steps/[A-D]*.sql) e devolve a saida junta. Cada passo e um processo psql proprio:
# `\if`/`\q` so encerram o arquivo em processamento e o `\connect` de cada passo devolve a sessao ao
# superusuario. O passo entra no papel com SET LOCAL ROLE dentro da transacao - `SET ROLE` fora dela faz
# o backend planejar a RLS como superusuario e ler a tabela inteira (falso verde reproduzido).
rodar_passos() {
  local f
  for f in "$AQUI"/steps/[A-D]*.sql; do
    cp "$f" "$TMP/$(basename "$f")"
    aplicar "$TMP/$(basename "$f")" 2>&1 || true
  done
}

# `aplicar ... && rc=0 || rc=$?`: em `saida="$(...)"; rc=$?` o $? e o da atribuicao, nao o do psql.
falhas=0

# Sem a correcao os passos tem de reprovar: a conta admin le papel alheio (has_role DEFINER virou
# passe livre na policy) e has_role responde sobre outra conta. O passado bom (B e C) nao pode falhar.
if ! montar nao; then
  echo "FALHA: nao foi possivel montar o cenario sem a correcao"; exit 1
fi
saida="$(set -o pipefail; rodar_passos 2>&1)"
printf '%s\n' "$saida" >/tmp/rbac_sem.log
if echo "$saida" | grep -qF "FALHA: conta admin le papel alheio pela RPC exposta user_roles" \
   && echo "$saida" | grep -qF "FALHA: has_role responde sobre o papel de outra conta"; then
  echo "ok  reprova sem a correcao: admin le papel alheio e has_role responde sobre outra conta"
elif echo "$saida" | grep -q "FALHA:"; then
  echo "FALHA: reprovou sem a correcao, mas por outro motivo:"
  echo "$saida" | grep -E "FALHA:|ERROR|RODADA_" | head -10
  falhas=$((falhas + 1))
else
  echo "FALHA: passou sem a correcao - o teste nao pega o vazamento"
  echo "$saida" | grep -E "RODADA|ERROR" | head -8
  falhas=$((falhas + 1))
fi

# Com a correcao os quatro passos tem de passar: nenhum FALHA e nenhum erro do psql (o psql nao
# propaga erro de statement no status; so o texto prova).
if montar sim; then
  saida="$(set -o pipefail; rodar_passos 2>&1)"
  printf '%s\n' "$saida" >/tmp/rbac_com.log
  if ! echo "$saida" | grep -qE "FALHA:|ERROR:|error:" \
     && [ "$(echo "$saida" | grep -c '^RODADA_')" -eq 4 ]; then
    echo "ok  passa com a correcao (4 rodadas)"
  else
    echo "FALHA: com a correcao"
    echo "$saida" | grep -E "FALHA:|ERROR|RODADA_" | head -8
    falhas=$((falhas + 1))
  fi
else
  echo "FALHA: nao foi possivel montar o cenario com a correcao"; falhas=$((falhas + 1))
fi

# invariantes estruturais: so fazem sentido com a correcao aplicada
if montar sim; then
  if ! aplicar "$AQUI/rbac_has_role_nao_expoe_papeis.invariantes.sql" >/tmp/rbac_inv.log 2>&1; then
    echo "FALHA: invariantes"; head -5 /tmp/rbac_inv.log; falhas=$((falhas + 1))
  fi
else
  echo "FALHA: nao foi possivel montar o cenario das invariantes"; falhas=$((falhas + 1))
fi

[ "$falhas" -eq 0 ] || { echo "RESUMO: $falhas falha(s)"; exit 1; }
echo "RESUMO: todos os testes de RBAC passaram"
