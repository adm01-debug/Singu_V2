#!/usr/bin/env bash
# scan-hardcoded-secrets.sh - procura segredo literal no codigo versionado.
#
# Cobre exporter, edge functions, scripts e monitoring (MEM-M07): antes o check
# olhava apenas scripts/migration/verify/exporter/, entao um segredo em
# supabase/functions/ passava batido.
#
# Segredo literal = chave password/secret/token ou URL postgres:// com valor
# alfanumerico de 16+ caracteres entre aspas direto no codigo. Leitura via
# process.env/Deno.env, interpolacao de variavel e fixtures de teste ficam fora.
#
# Uso: scripts/monitoring/scan-hardcoded-secrets.sh [raiz]
#   saida 0 = limpo; 1 = achou candidato (lista no stdout).
set -uo pipefail

ROOT="${1:-.}"
cd "$ROOT" || exit 2

if [[ ! -d supabase/functions ]]; then
  echo "raiz inesperada: $ROOT" >&2
  exit 2
fi

ALVOS=(scripts/migration/verify/exporter supabase/functions scripts monitoring)

achados=$(grep -REnI -i \
  --exclude-dir=node_modules \
  --exclude-dir=tests \
  --exclude=*_test.ts \
  --exclude=*.test.* \
  --exclude=test_*.py \
  -e "(password|secret|token|postgres://)[[:space:]]*=[[:space:]]*"[A-Za-z0-9_+:/.-]{16,}"" \
  -e "(password|secret|token|postgres://)[[:space:]]*=[[:space:]]*'[A-Za-z0-9_+:/.-]{16,}'" \
  "${ALVOS[@]}" 2>/dev/null || true)

falhas=0
while IFS= read -r linha; do
  [ -z "$linha" ] && continue
  case "$linha" in
    *"\${"*) continue ;;
  esac
  echo "$linha"
  falhas=1
done <<< "$achados"

if [ "$falhas" -ne 0 ]; then
  echo "Potencial secret hardcoded detectado" >&2
  exit 1
fi
exit 0