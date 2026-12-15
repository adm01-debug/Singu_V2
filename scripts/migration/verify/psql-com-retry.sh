#!/usr/bin/env bash
# psql-com-retry.sh — roda o psql com retentativa em falha de INFRAESTRUTURA.
#
# Contexto: o CI valida o banco de PRODUCAO (pooler Supavisor, max_connections=60) e uma
# falha momentanea do pooler derrubava o job inteiro. So a falha de conexao/checkout do
# pooler e retentada; erro de SQL e erro de guarda (exit != 0 por resultado) interrompem
# na hora, para nunca mascarar problema real de schema, indice ou RLS.
#
# Uso: psql-com-retry.sh [-f <arquivo.sql> | -c <SQL>] [args extras do psql...]
# Variavel: PSQL_RETRY_TENTATIVAS (default 5), PSQL_RETRY_ESPERA (segundos, default 15).
# Codigos de saida: 0 = psql terminou bem; outro = o codigo do psql na ultima tentativa.
# Somente leitura: nao altera nada, so repete a chamada.
set -uo pipefail

TENTATIVAS="${PSQL_RETRY_TENTATIVAS:-5}"
ESPERA="${PSQL_RETRY_ESPERA:-15}"

# Falhas do Supavisor/PostgREST que nao tem relacao com o SQL executado.
PADRAO_INFRA='ECHECKOUTTIMEOUT|unable to check out connection from the pool|PGRST002|could not connect to server|Connection refused|connection to server .* failed|server closed the connection unexpectedly|terminating connection due to administrator command|SSL SYSCALL error|timeout expired'

for tentativa in $(seq 1 "$TENTATIVAS"); do
  erros="$(mktemp)"
  psql "$@" 2> "$erros"
  codigo=$?
  cat "$erros" >&2
  if [[ $codigo -eq 0 ]]; then
    rm -f "$erros"; exit 0
  fi
  if ! grep -Eq "$PADRAO_INFRA" "$erros"; then
    echo "psql-com-retry: falha do proprio SQL/guarda (exit $codigo) — sem retentativa." >&2
    rm -f "$erros"; exit "$codigo"
  fi
  rm -f "$erros"
  if [[ $tentativa -lt $TENTATIVAS ]]; then
    echo "psql-com-retry: infraestrutura instavel (exit $codigo). Tentativa $tentativa/$TENTATIVAS — aguardando ${ESPERA}s." >&2
    sleep "$ESPERA"
  else
    echo "psql-com-retry: esgotadas $TENTATIVAS tentativas — infraestrutura do banco fora." >&2
    exit "$codigo"
  fi
done