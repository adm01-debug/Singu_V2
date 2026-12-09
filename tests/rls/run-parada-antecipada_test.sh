#!/usr/bin/env bash
# Prova o controle de fluxo de tests/rls/run.sh sem banco nenhum: monta uma arvore
# temporaria com psql, node e sleep falsos no PATH e roda o run.sh de verdade.
#
# O que esta sendo provado, e por que importa:
#   1. banco fora        → para no PRIMEIRO arquivo depois de 3 tentativas, em vez de
#                          gastar 3 tentativas em cada um dos arquivos restantes sobre
#                          um pool ja esgotado (foi assim que o gate virou a causa).
#   2. falha de RLS      → NAO retenta e NAO para antes: todos os arquivos rodam, e a
#                          falha nunca e mascarada como indisponibilidade.
#   3. infra que recupera→ volta ao normal e o gate passa.
#   4. espera crescente  → 5s e depois 15s, nao 5s fixo.
set -uo pipefail

ORIGEM="$(cd "$(dirname "$0")" && pwd)"
FALHAS=0

monta() {
  RAIZ="$(mktemp -d)"
  mkdir -p "$RAIZ/tests/rls" "$RAIZ/supabase/migrations" "$RAIZ/bin"
  cp "$ORIGEM/run.sh" "$RAIZ/tests/rls/run.sh"
  : > "$RAIZ/tests/rls/prepare-sql.mjs"
  : > "$RAIZ/tests/rls/prepare-sql.node-test.mjs"
  printf 'select 1;\n' > "$RAIZ/supabase/migrations/20260101000000_pendente.sql"
  printf 'select 1;\n' > "$RAIZ/supabase/migrations/20261011125900_align_report_schema.sql"
  for n in a b c d; do printf -- '-- fixture %s\n' "$n" > "$RAIZ/tests/rls/$n.sql"; done
  printf -- '-- schema\n' > "$RAIZ/tests/rls/schema.sql"

  # node falso: o run.sh usa `node --test` (verificacao) e `node prepare-sql.mjs`
  # (normalizacao, cuja saida vai para arquivo). Nenhum dos dois precisa ser real aqui.
  cat > "$RAIZ/bin/node" <<'EOF'
#!/usr/bin/env bash
[ "${1:-}" = '--test' ] && exit 0
printf -- '-- normalizado\n'
EOF

  # sleep falso: registra quanto esperaria e devolve na hora, para o teste nao demorar.
  cat > "$RAIZ/bin/sleep" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$1" >> "$RAIZ/esperas"
EOF

  # psql falso: responde as duas consultas de ledger e delega o resto ao cenario.
  cat > "$RAIZ/bin/psql" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  case "\$a" in
    *'max(version)'*)                 echo '20250101000000'; exit 0 ;;
    *'SELECT version FROM'*)          echo '20261011125900'; exit 0 ;;
  esac
done
echo x >> "$RAIZ/execucoes"
exec bash "$RAIZ/cenario"
EOF
  chmod +x "$RAIZ/bin/node" "$RAIZ/bin/sleep" "$RAIZ/bin/psql"
  : > "$RAIZ/execucoes"; : > "$RAIZ/esperas"
}

# PGHOST tem de estar definido: sem ele o run.sh pula o gate inteiro e sai 0 (por desenho,
# para nao reprovar quem roda sem secret). O valor nao e usado — o psql aqui e falso.
roda() { ( cd "$RAIZ" && PATH="$RAIZ/bin:$PATH" PGHOST=banco-falso bash tests/rls/run.sh ) > "$RAIZ/saida" 2>&1; echo $?; }
execucoes() { wc -l < "$RAIZ/execucoes" | tr -d ' '; }

verifica() { # <rotulo> <esperado> <obtido>
  if [ "$2" = "$3" ]; then echo "✅ $1"; else echo "❌ $1: esperado [$2], obtido [$3]"; FALHAS=$((FALHAS + 1)); fi
}
contem() { # <rotulo> <padrao>
  if grep -qF -- "$2" "$RAIZ/saida"; then echo "✅ $1"; else echo "❌ $1: nao achei [$2] na saida"; FALHAS=$((FALHAS + 1)); fi
}
nao_contem() { # <rotulo> <padrao>
  if grep -qF -- "$2" "$RAIZ/saida"; then echo "❌ $1: nao devia conter [$2]"; FALHAS=$((FALHAS + 1)); else echo "✅ $1"; fi
}

echo '— 1. banco fora: para no primeiro arquivo, nao percorre os quatro'
monta
cat > "$RAIZ/cenario" <<'EOF'
echo 'FATAL: (ECHECKOUTTIMEOUT) unable to check out connection from the pool' >&2
exit 2
EOF
verifica 'sai com 1'                         1   "$(roda)"
verifica '3 execucoes de psql, nao 12'       3   "$(execucoes)"
contem   'diz que e indisponibilidade'       '::error::Banco indisponivel'
contem   'diz quantos ficaram sem rodar'     '3 arquivo(s) sem rodar'
nao_contem 'nao fala de falha de RLS'        'Falhas:'
verifica 'espera crescente 5 e 15'           "5
15" "$(cat "$RAIZ/esperas")"

echo '— 2. falha de RLS: sem retentativa e sem parada antecipada'
monta
cat > "$RAIZ/cenario" <<'EOF'
echo 'ERROR:  permission denied for table contacts' >&2
exit 1
EOF
verifica 'sai com 1'                         1   "$(roda)"
verifica 'uma execucao por arquivo'          4   "$(execucoes)"
verifica 'nao esperou nada'                  ''  "$(cat "$RAIZ/esperas")"
contem   'reporta as falhas de RLS'          'Falhas:'
nao_contem 'nao chama de indisponibilidade'  '::error::Banco indisponivel'

echo '— 3. infra que recupera na segunda tentativa: gate passa'
monta
cat > "$RAIZ/cenario" <<EOF
n=\$(cat "$RAIZ/n" 2>/dev/null || echo 0); n=\$((n + 1)); echo "\$n" > "$RAIZ/n"
if [ "\$n" = 1 ]; then echo 'FATAL: (ECHECKOUTTIMEOUT) unable to check out connection from the pool' >&2; exit 2; fi
exit 0
EOF
verifica 'sai com 0'                         0   "$(roda)"
verifica '1 falha + 4 sucessos = 5'          5   "$(execucoes)"
contem   'resumo com os quatro OK'           'Resumo: 4 OK'
nao_contem 'sem parada antecipada'           '::error::Banco indisponivel'

echo
if [ "$FALHAS" -eq 0 ]; then echo 'Todos os cenarios passaram.'; else echo "$FALHAS verificacao(oes) falharam."; fi
exit $(( FALHAS == 0 ? 0 : 1 ))
