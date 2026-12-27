#!/usr/bin/env bash
# Prova o controle de fluxo de tests/rls/run.sh sem banco nenhum: monta uma arvore
# temporaria com psql, node e sleep falsos no PATH e roda o run.sh de verdade.
#
# O que esta sendo provado, e por que importa:
#   1. banco fora        -> esgota as 3 tentativas da matriz e para, dizendo que e
#                          indisponibilidade, em vez de gastar tentativas por arquivo
#                          sobre um pool ja esgotado (foi assim que o gate virou causa).
#   2. falha de RLS      -> NAO retenta e NAO e mascarada como indisponibilidade: cada
#                          fixture com erro entra em Falhas.
#   3. infra que recupera-> volta ao normal e o gate passa.
#   4. espera crescente  -> 5s e depois 15s, nao 5s fixo, e nada depois da ultima.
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
  # O passo de 1s e a espera pelo lock do gate (a sessao do lock roda em segundo plano e,
  # com a maquina carregada, chega depois da primeira checagem): nao e retentativa e nao
  # entra na conta, senao o teste falha ao acaso.
  cat > "$RAIZ/bin/sleep" <<EOF
#!/usr/bin/env bash
[ "\$1" = 1 ] && exit 0
printf '%s\n' "\$1" >> "$RAIZ/esperas"
EOF

  # psql falso, em tres papeis:
  #   -c <consulta>  -> leituras de ledger (responde o minimo que o run.sh espera)
  #   -f <arquivo>   -> execucao da matriz (conta a tentativa e chama o cenario)
  #   so -X -q -At   -> sessao que segura o advisory lock do gate (drena o stdin)
  cat > "$RAIZ/bin/psql" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  case "\$a" in
    *max\(version\)*) echo '20250101000000'; exit 0 ;;
    *'SELECT version FROM'*) echo '20261011125900'; exit 0 ;;
  esac
done
tem_arquivo=0
for a in "\$@"; do [ "\$a" = '-f' ] && tem_arquivo=1; done
if [ "\$tem_arquivo" = 0 ]; then
  echo 'GATE_LOCK_ACQUIRED'
  cat > /dev/null
  exit 0
fi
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

echo '— 1. banco fora: esgota as tentativas da matriz e para dizendo o que e'
monta
cat > "$RAIZ/cenario" <<'EOF'
echo 'FATAL: (ECHECKOUTTIMEOUT) unable to check out connection from the pool' >&2
exit 2
EOF
verifica 'sai com 1'                         1   "$(roda)"
verifica '3 tentativas da matriz'            3   "$(execucoes)"
contem   'diz que e indisponibilidade'       '::error::Banco indisponivel'
nao_contem 'nao fala de falha de RLS'        'Falhas:'
verifica 'espera crescente 5 e 15'           "5
15" "$(cat "$RAIZ/esperas")"

echo '— 2. falha de RLS: sem retentativa e sem mascara de indisponibilidade'
monta
cat > "$RAIZ/cenario" <<'EOF'
printf 'GATE_FIXTURE_INICIO a.sql\nbody_a.sql:5: ERROR:  permission denied for table contacts\n'
printf 'GATE_FIXTURE_INICIO b.sql\nGATE_FIXTURE_INICIO c.sql\nGATE_FIXTURE_INICIO d.sql\n'
echo GATE_FIM >&2
exit 0
EOF
verifica 'sai com 1'                         1   "$(roda)"
verifica 'uma tentativa so, sem retry'       1   "$(execucoes)"
verifica 'nao esperou nada'                  ''  "$(cat "$RAIZ/esperas")"
contem   'reporta a falha de RLS'            'Falhas: a.sql'
nao_contem 'nao chama de indisponibilidade'  '::error::Banco indisponivel'

echo '— 3. infra que recupera na segunda tentativa: gate passa'
monta
cat > "$RAIZ/cenario" <<'EOF'
n=$(cat execucoes_tentativa 2>/dev/null || echo 0); n=$((n + 1)); echo "$n" > execucoes_tentativa
if [ "$n" = 1 ]; then
  echo 'FATAL: (ECHECKOUTTIMEOUT) unable to check out connection from the pool' >&2
  exit 2
fi
printf 'GATE_FIXTURE_INICIO a.sql\nGATE_FIXTURE_INICIO b.sql\n'
printf 'GATE_FIXTURE_INICIO c.sql\nGATE_FIXTURE_INICIO d.sql\n'
echo GATE_FIM >&2
exit 0
EOF
verifica 'sai com 0'                         0   "$(roda)"
verifica 'duas tentativas da matriz'         2   "$(execucoes)"
contem   'resumo com os quatro OK'           'Resumo: 4 OK'
nao_contem 'sem parada antecipada'           '::error::Banco indisponivel'

echo '— 4. saida e erro fora de ordem: nenhum erro escapa e nenhum marcador some'
monta
cat > "$RAIZ/cenario" <<'EOF'
# o psql escreve o erro na hora e segura a saida: o erro do b chega antes do marcador dele, e o do c no meio de uma linha
printf 'GATE_FIXTURE_INICIO a.sql\n'
echo 'psql:body_b.sql:7: ERROR:  isolamento quebrado' >&2
printf 'GATE_FIXTURE_INICIO b.sql\n(1 row'
echo 'psql:body_c.sql:9: WARNING:  aviso qualquer' >&2
printf ')\nGATE_FIXTURE_INICIO c.sql\nGATE_FIXTURE_INICIO d.sql\n'
echo GATE_FIM >&2
exit 0
EOF
verifica 'sai com 1'                         1   "$(roda)"
contem   'acusa o b'                         'Falhas: b.sql'
contem   'os outros tres passam'             'Resumo: 3 OK'
nao_contem 'nenhum dado como nao executado'  'NÃO EXECUTOU'

echo '— 5. a conexao cai no ultimo teste sem escrever erro: nao passa por aprovado'
monta
cat > "$RAIZ/cenario" <<'EOF'
printf 'GATE_FIXTURE_INICIO a.sql\nGATE_FIXTURE_INICIO b.sql\nGATE_FIXTURE_INICIO c.sql\nGATE_FIXTURE_INICIO d.sql\n'
exit 2
EOF
verifica 'sai com 1'                         1   "$(roda)"
contem   'diz que a sessao caiu'             'caiu antes do fim'

echo
if [ "$FALHAS" -eq 0 ]; then echo 'Todos os cenarios passaram.'; else echo "$FALHAS verificacao(oes) falharam."; fi
exit $(( FALHAS == 0 ? 0 : 1 ))
