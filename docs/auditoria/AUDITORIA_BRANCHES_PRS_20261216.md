# Auditoria byte a byte de branches e PRs — 2026-12-16

Escopo: as 159 PRs fechadas sem merge, as 55 branches remotas cujo HEAD não está contido em
`main`, e as tags `arquivo/*`. Base: `main` em `9ff4ba142`.

Método: para cada PR/branch, `git merge-base` com `origin/main` e, arquivo por arquivo,
`git log origin/main --find-object=<blob>`. Um blob encontrado na main prova que aquele
conteúdo exato foi preservado, independentemente do nome do arquivo (migrations são
renumeradas). Blob não encontrado → comparação textual com o equivalente na main.

## Resultado

| Situação | Quantidade | Conclusão |
|---|---|---|
| PRs fechadas sem merge auditadas | 159 | nenhuma com trabalho inédito pendente |
| Branches reais (`claude/`, `copilot/`, `arquivo/`) não contidas na main | 55 | sem conteúdo exclusivo; migrations já na main |
| Branches sem PR registrada | 2 (`arquivo/860-gates-banco`, `arquivo/868-admin-telemetria`) | conteúdo na main (ver abaixo) |
| Caminhos de `pr/`, `prs/`, `tmppr/` (lixo de fetch de `refs/pull/*`) | 2.555 | ignorados: não são branches de trabalho |
| Branches que não existem no remoto (refs locais obsoletas) | 8 | `git fetch --prune` já as removeu |

### Por categoria

1. **Migrations dos PRs #508, #523, #524, #529, #533, #534, #541, #542, #547.** Fechadas em
   2026-12-06, antes da regra de merge. O conteúdo foi recuperado em
   `20261207200000_recupera_funcoes_prs_fechadas.sql` e
   `20261207183000_empresa_contato_endereco_canonico.sql`, que citam os PRs de origem no
   cabeçalho. Verificado no banco: `calculate_lead_score_full` e `get_pending_callbacks` não
   contêm mais `v_company.email`/`s.nome`/`tipo_interacao` — as funções rodam com o código
   recuperado.
2. **Migrations renumeradas** (`20261212141000`, `20261212142000`, `20261212143000`,
   `20261212130000`, `20261213211500`, `20261214020000`, `20261214020100`,
   `20261211120000`). Todas existem na main como `20261214000001`…`20261214000007` e
   `20261214000002`. Diff textual: a versão da main só **acrescenta**
   (`REVOKE EXECUTE … FROM anon`, guarda `auth.uid()`, `REVOKE ALL … FROM PUBLIC, anon`).
   A única linha removida é `GRANT EXECUTE … TO authenticated`, que é justamente o que a
   versão da main reconcede com a guarda de segurança.
3. **#827 — módulo de consulta de auditoria (306 linhas, arquivo que a PR propunha e que não existe no repositório).** Descartado **de propósito** pelo
   commit `8a460ec5f`, em favor de `src/lib/admin-audit-trail.ts` (#856), importado em
   `src/pages/AdminAuditTrail.tsx:2`. A migration da #827 está na main como
   `20261214021000_admin_ve_auditoria_cadencia_interacoes.sql`, **byte a byte idêntica**.
4. **#737 — análise de PNL no servidor.** Substituída por `supabase/functions/nlp-analyzer`
   + `supabase/functions/_shared/nlp/perfil-nlp.ts`, com os mesmos limiares
   (`TAMANHO_MINIMO_TEXTO = 100`, `TIPOS_ANALISAVEIS`) e disparo a partir de
   `supabase/functions/whatsapp-import/index.ts:197` no lugar da importação de WhatsApp.
   A versão da main é a sucessora; a #737 não tem contrato de arquivo melhor.
5. **`arquivo/868-admin-telemetria`.** A migration da policy `Admins can view any telemetry`
   está na main como `20261215030000_telemetria_admin_le_todos.sql` e a policy **existe em
   produção**. Os demais diffs são arquivos gerados (`ci.yml`,
   `scripts/automation.config.json`, `docs/qa/*`) ou reversões que a main não deve ter.
6. **`arquivo/860-gates-banco`.** Merged pela #873.
7. **`_stg_pac_nums`, `trigger_templates`.** RLS ligada e policies presentes em produção.
   `zz_rt_pol` (objeto do #576) foi **removida de propósito** por
   `20261206120000_zz_rt_pol_drop.sql`: era resquício de teste, sem consumidor.

## O que continua pendente (não é perda — é divergência conhecida)

Verificado em 16/12/2026: a migration `20261208200000_nota_fornecedor_dd137.sql` está
aplicada **por inteiro** em produção — as colunas `supplier_evaluations.nota_rapidez_resposta`
e `nota_flexibilidade` existem e as chaves de peso estão gravadas
(`PESO_SCORE_PRAZO=30`, `QUALIDADE=25`, `PRECO=20`, `RAPIDEZ=15`, `FLEXIBILIDADE=10`,
`ENTREGA=0`, `FORNECEDOR_NOTA_BLOQUEIO_ABAIXO=50`).

A tabela `public.notas_fornecedor` **não existe** e isso não é pendência dessa migration: o
próprio cabeçalho dela diz "nao cria tabela nem policy — as colunas herdam a RLS de
`supplier_evaluations`". A nota do fornecedor é calculada por `fn_recalcular_supplier_score` a
partir das avaliações, não de uma tabela própria. Nenhum arquivo do repositório referencia
`notas_fornecedor`, então não há trabalho interrompido a terminar aqui.

**Correção de registro:** a auditoria anterior desta mesma rodada (passos 2 e 3 do plano de
16/12) afirmou que a DD-137 "está registrada mas a tabela nunca foi criada". A tabela nunca foi
o objetivo; a migration está completa em produção.

## Como reverter

O conteúdo das branches sem PR está preservado em tags `arquivo/2026-12-16/<nome>` no
remoto. Qualquer branch apagada pode ser restaurada com
`git push origin refs/tags/arquivo/2026-12-16/<nome>:refs/heads/<nome>`.
