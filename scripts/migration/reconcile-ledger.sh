#!/usr/bin/env bash
# Reconcilia o ledger supabase_migrations.schema_migrations com o repositorio.
#
# Problema (achado em 24/12/2026): 12 migrations estavam na main e NUNCA foram
# registradas no ledger da producao. O efeito nao e cosmetico: "supabase db push"
# e o Preview tentam reaplicar DDL/DML que a producao ja tem (ou nao tem), e a
# guarda scripts/migration/verify/ledger-sync.mjs falha em toda execucao.
#
# Causa raiz: tres arquivos dividiam a mesma versao 20261222120000 — o ledger so
# tem uma linha por versao, entao duas nunca seriam registradas. Corrigido
# renomeando as duas nao aplicadas (banc083 -> 121000, fila_dlq -> 122000).
#
# O que este script faz, por versao, em UMA transacao:
#   1. aplica o SQL do arquivo com BEGIN/COMMIT removidos do proprio texto
#      (todos os arquivos sao idempotentes — conferido em dry-run contra a producao);
#   2. insere a versao no ledger.
# Falhou o passo 1 -> nada e registrado (ROLLBACK). Seguro para rodar duas vezes.
#
# Uso: PGHOST/... definidos;  bash scripts/migration/reconcile-ledger.sh [--dry-run]
set -euo pipefail

RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
DRY="${1:-}"
PSQL=(psql -X -q -v ON_ERROR_STOP=1 -At)

VERSOES=$(comm -23 \
  <(ls "$RAIZ/supabase/migrations"/*.sql | sed 's|.*/||; s|\.sql$||' | cut -d_ -f1 | sort -u) \
  <("${PSQL[@]}" -c 'SELECT version FROM supabase_migrations.schema_migrations' | sort -u))

if [ -z "$VERSOES" ]; then
  echo "Ledger em sincronia com o repositorio."
  exit 0
fi

echo "Versoes no repositorio fora do ledger:"
echo "$VERSOES" | sed 's/^/  • /'

if [ "$DRY" = "--dry-run" ]; then
  echo "(dry-run: nada foi aplicado)"
  exit 0
fi

falhas=0
for v in $VERSOES; do
  arquivo=$(ls "$RAIZ/supabase/migrations/${v}"_*.sql | head -1)
  if { echo "BEGIN;"; sed 's/BEGIN;//g; s/COMMIT;//g' "$arquivo";
       echo "INSERT INTO supabase_migrations.schema_migrations (version, name) VALUES ('$v', '$(basename "$arquivo" .sql | cut -d_ -f2-)') ON CONFLICT (version) DO NOTHING;";
       echo "COMMIT;"; } | "${PSQL[@]}" >/dev/null 2>&1; then
    echo "  OK   $v $(basename "$arquivo")"
  else
    echo "  FALHA $v $(basename "$arquivo")"
    falhas=$((falhas + 1))
  fi
done

[ "$falhas" -eq 0 ] || { echo "$falhas versao(oes) falharam — nada foi registrado nelas."; exit 1; }
echo "Ledger reconciliado."
