#!/usr/bin/env bash
# Cobertura de RLS (scripts/migration/verify/rls-coverage.sql) no banco descartável do CI.
#
# O banco descartável é montado só com as migrations do repositório. Em 25/12/2026 ele tinha
# 16 tabelas de public com RLS ligada e SEM policy, e a produção não: 8 têm policy criada na
# produção fora das migrations (docs/contexto/supabase/tables/public/<tabela>.md, branch
# contexto) e 8 nem existem em public na produção. Isso é desvio repositório x produção, não
# regressão de PR, e é deny-all para anon/authenticated (nada fica exposto).
#
# Regra deste gate:
#   - tabela sem RLS/policy que NÃO está na lista abaixo -> FALHA (é o que o gate existe para pegar:
#     PR criando tabela sem policy);
#   - tabela da lista -> aviso (::warning) com o motivo, nunca verde silencioso;
#   - tabela da lista que deixou de ter lacuna -> aviso para tirá-la da lista;
#   - psql que falhou sem listar lacuna (banco fora, SQL quebrado) -> FALHA.
# A lista só pode diminuir: resolver o desvio = migration trazendo a policy ao repositório.
#
# Uso: PGHOST=banco-descartavel PATH="scripts/ci/psql-descartavel:$PATH" scripts/ci/cobertura-rls-descartavel.sh
set -uo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# tabela|lacuna|motivo
DESVIO_CONHECIDO="$(cat <<'LISTA'
automation_executions|NO_POLICY|policy SELECT só na produção (fora das migrations)
config_regras_negocio|NO_POLICY|2 policies só na produção (fora das migrations)
inactivity_alerts|NO_POLICY|policy ALL só na produção (fora das migrations)
integrations|NO_POLICY|policy ALL só na produção (fora das migrations)
message_templates|NO_POLICY|policy SELECT só na produção (fora das migrations)
oauth_tokens|NO_POLICY|policy service_role só na produção (fora das migrations)
sales_forecasts|NO_POLICY|policy ALL só na produção (fora das migrations)
staging_portal_sicoob|NO_POLICY|policy service_role só na produção (fora das migrations)
lalamove_dead_letter|NO_POLICY|tabela não existe em public na produção
lalamove_drivers|NO_POLICY|tabela não existe em public na produção
lalamove_position_log|NO_POLICY|tabela não existe em public na produção
staging_bitrix_companies|NO_POLICY|tabela não existe em public na produção
stg_bcb_sicoob|NO_POLICY|tabela não existe em public na produção
stg_pesquisa_singulares|NO_POLICY|tabela não existe em public na produção
stg_portal_sicoob|NO_POLICY|tabela não existe em public na produção
stg_site_sicoob_pacs|NO_POLICY|tabela não existe em public na produção
LISTA
)"

saida="$(mktemp)"
trap 'rm -f "$saida"' EXIT

# -At: cada lacuna sai como "tabela|t|0|NO_POLICY". O próprio arquivo liga ON_ERROR_STOP e
# termina com exit 3 quando há lacuna.
psql -X -At -f "$RAIZ/scripts/migration/verify/rls-coverage.sql" > "$saida" 2>&1
rc=$?
lacunas="$(grep -E '^[a-z0-9_]+\|[tf]\|[0-9]+\|(RLS_DISABLED|NO_POLICY)$' "$saida" | awk -F'|' '{print $1 "|" $4}' | sort -u)"

if [ "$rc" -eq 0 ] && [ -z "$lacunas" ]; then
  echo "OK: cobertura de RLS 100% em public.* (nenhuma lacuna, nem do desvio conhecido)"
  for t in $(cut -d'|' -f1 <<< "$DESVIO_CONHECIDO"); do
    echo "::warning::cobertura RLS: $t não tem mais lacuna — tire da lista de desvio conhecido em scripts/ci/cobertura-rls-descartavel.sh"
  done
  exit 0
fi

if [ -z "$lacunas" ]; then
  echo "::error::cobertura RLS: psql terminou com código $rc sem listar lacuna (banco fora ou SQL quebrado)"
  tail -20 "$saida"
  exit 1
fi

novas=0; conhecidas=0
while IFS='|' read -r tabela lacuna; do
  [ -n "$tabela" ] || continue
  motivo="$(awk -F'|' -v t="$tabela" -v g="$lacuna" '$1 == t && $2 == g {print $3; exit}' <<< "$DESVIO_CONHECIDO")"
  if [ -n "$motivo" ]; then
    conhecidas=$((conhecidas + 1))
    echo "::warning::cobertura RLS (desvio conhecido repositório x produção): public.$tabela $lacuna — $motivo"
  else
    novas=$((novas + 1))
    echo "::error::cobertura RLS: public.$tabela $lacuna — toda tabela de public precisa de RLS ligada e de policy na mesma migration"
  fi
done <<< "$lacunas"

while IFS='|' read -r tabela lacuna _; do
  [ -n "$tabela" ] || continue
  grep -qxF "$tabela|$lacuna" <<< "$lacunas" \
    || echo "::warning::cobertura RLS: public.$tabela não tem mais $lacuna — tire da lista de desvio conhecido em scripts/ci/cobertura-rls-descartavel.sh"
done <<< "$DESVIO_CONHECIDO"

echo "Resumo cobertura RLS: ${novas} lacuna(s) nova(s), ${conhecidas} do desvio conhecido"
[ "$novas" -eq 0 ]
