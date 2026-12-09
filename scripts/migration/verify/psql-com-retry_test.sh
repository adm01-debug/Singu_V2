#!/usr/bin/env bash
# Teste do psql-com-retry.sh com um psql falso no PATH: cobre retentativa em falha de
# infraestrutura, parada imediata em falha real de SQL/guarda e esgotamento de tentativas.
set -uo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WRAPPER="$AQUI/psql-com-retry.sh"
FALHAS=0

# cenario <nome> <n falhas> <msg do psql falso> <exit do psql falso> <exit esperado do wrapper> <tentativas> <saida>
cenario() {
  nome="$1"; falhas="$2"; msg="$3"; exit_falha="$4"; exit_esperado="$5"; tent_esperadas="$6"; saida_esperada="$7"
  tmp="$(mktemp -d)"
  cat > "$tmp/psql" <<FIM
#!/usr/bin/env bash
n=\$(cat "$tmp/contador" 2>/dev/null || echo 0)
n=\$((n+1)); echo "\$n" > "$tmp/contador"
if [ "\$n" -le $falhas ]; then echo "$msg" >&2; exit $exit_falha; fi
echo "banco-ok"
FIM
  chmod +x "$tmp/psql"
  saida="$(PATH="$tmp:$PATH" PSQL_RETRY_ESPERA=0 bash "$WRAPPER" -c 'select 1' 2>/dev/null)"
  codigo=$?
  tentativas="$(cat "$tmp/contador" 2>/dev/null || echo 0)"
  rm -rf "$tmp"
  if [ "$saida" != "$saida_esperada" ] || [ "$codigo" != "$exit_esperado" ] || [ "$tentativas" != "$tent_esperadas" ]; then
    echo "FALHOU [$nome]: saida='$saida' exit=$codigo tentativas=$tentativas"
    echo "               esperado: saida='$saida_esperada' exit=$exit_esperado tentativas=$tent_esperadas"
    FALHAS=$((FALHAS+1)); return
  fi
  echo "ok [$nome]: $tentativas tentativa(s), exit $codigo"
}

cenario "infra-instavel-depois-passa" 2 \
  "psql: error: FATAL:  (ECHECKOUTTIMEOUT) unable to check out connection from the pool after 15000ms in Session mode" 2 0 3 "banco-ok"
cenario "erro-de-guarda-nao-repete" 9 "ERRO: indice invalido em public.pedidos" 2 2 1 ""
cenario "erro-de-sql-nao-repete" 9 'psql: error: relation "nao_existe" does not exist' 1 1 1 ""
cenario "infra-fora-esgota-tentativas" 99 "psql: error: FATAL:  (ECHECKOUTTIMEOUT) unable to check out connection from the pool" 2 2 5 ""

if [ "$FALHAS" -ne 0 ]; then echo "$FALHAS cenario(s) falharam"; exit 1; fi
echo "todos os cenarios passaram"