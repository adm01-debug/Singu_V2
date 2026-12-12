#!/usr/bin/env bash
# O pooler de producao (porta 5432, session mode) recusa checkout quando muitos
# jobs batem nele ao mesmo tempo e o psql morre com ECHECKOUTTIMEOUT. Isso e
# transitorio e nao e defeito do SQL verificador: aqui a conexao instavel e
# retentada, enquanto erro de SQL falha imediatamente.
set -uo pipefail

attempts="${PSQL_RETRY_ATTEMPTS:-4}"
delay="${PSQL_RETRY_DELAY:-15}"
transient='ECHECKOUTTIMEOUT|could not connect|connection to server .* failed|Connection refused|server closed the connection unexpectedly|timeout expired'

out=""
code=0
for i in $(seq 1 "$attempts"); do
  out="$(psql "$@" 2>&1)"
  code=$?
  printf '%s\n' "$out"
  if [ "$code" -eq 0 ]; then
    exit 0
  fi
  if printf '%s' "$out" | grep -qiE "$transient" && [ "$i" -lt "$attempts" ]; then
    echo "::warning::psql falhou por conexao instavel (tentativa $i/$attempts); nova tentativa em ${delay}s"
    sleep "$delay"
    continue
  fi
  exit "$code"
done
exit "$code"
