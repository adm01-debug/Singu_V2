# Reconciliação de PRs fechadas sem merge e branches locais

Data: 2026-12-12. Objetivo: provar, arquivo por arquivo, que nenhum trabalho de agente de IA foi
perdido antes de qualquer exclusão de branch ou PR.

## Método

A comparação é por **conteúdo**, nunca por histórico (squash e rebase enganam).

1. `base = git merge-base origin/main <ref>`; lista de arquivos = `git diff --name-only base ref`.
2. Para cada arquivo: `sha256` do conteúdo na branch versus `sha256` do conteúdo em `origin/main`.
3. Conteúdo igual → absorvido. Diferente com arquivo na main → data do último commit da main no
   arquivo versus data na branch: main mais nova = **superado** (a main já evoluiu além); branch mais
   nova = **revisar**.
4. Arquivo inexistente na main → procurado por conteúdo em todos os arquivos com nome parecido
   (migration renomeada = mesmo corpo, carimbo diferente).

## Resultado — 102 PRs fechadas sem merge

| Classe | Quantidade | Significado |
|---|---|---|
| Absorvida (byte a byte igual) | 27 | todo o conteúdo já está na main |
| Absorvida com migration renomeada | 11 | mesmo corpo, carimbo diferente na main |
| Superada | 59 | a main já tem versão mais nova de todos os arquivos divergentes |
| Superada por PR aberta | 3 | #660→#694, #661→#697, #696→#662 |
| Revisada manualmente, absorvida | 2 | #468, #576 — main é superconjunto do PR |
| **Não incorporada** | **0** | — |

Nenhuma PR fechada sem merge contém trabalho que não exista na main. Todas podem ser consideradas
encerradas.

### Casos verificados um por um

- **#612** `claude/fix-askcrm-overload-261209-0410`: corpo idêntico (`sha 856dd937…` /
  `2d21251c…`) às migrations `20261209170000_unifica_execute_readonly_query.sql` e
  `20261209170100_remove_duplicate_index_health_snapshots.sql` da main.
- **#617** `claude/fix-indice-health-snapshots-261209-0800`: idem, mesma migration com outro carimbo.
- **#508** `claude/chore-merge-pendencias-261205-1000`: 58 arquivos superados; as 2 migrations
  exclusivas existem na main renomeadas — `20261206220001_personas_qa_sem_papel.sql` e
  `20261206220002_territorios_escrita_gestao_ou_responsavel.sql`.
- **#523, #524, #529, #533, #534, #541, #542, #547**: cada uma traz 1 migration exclusiva; todas
  existem na main com carimbo diferente (funções recuperadas em
  `20261207200000_recupera_funcoes_prs_fechadas.sql` e
  `20261207261000_recupera_funcoes_somente_producao.sql`).
- **#576** `fix: fecha escrita aberta em zz_rt_pol, trigger_templates e _stg_pac_nums`: a main tem
  `20261207100000_rls_hardening_zz_rt_pol_trigger_templates_stg.sql` com **3 linhas a mais** — a main
  é superconjunto do PR.
- **#610** `claude/integra-resgate-singu-261209-0117`: 15 arquivos superados; os 3 divergentes
  existem na main com o mesmo nome e versão posterior.
- **#468** `conversation-analyzer`: contrato e teste existem na main com o mesmo nome, versão de
  2026-12-08.
- **#635** `.github/workflows/ci.yml`: superado pelas PRs de CI posteriores.
- **#379** (única sem ref local até esta auditoria): superada por
  `20261208220000_analytics_rpcs_security_definer*` (main 2026-12-08 × PR 2026-11-26).

## Branches

- 48 branches locais sem espelho no remoto (trabalho que existia só no disco) foram arquivadas como
  tags `arquivo/20261212/<worktree>` e **enviadas ao GitHub**. Total no remoto hoje: 273 tags
  `arquivo/*`, 97 delas de 2026-12-12.
- A worktree `soft-del` tinha 8 arquivos **staged e nunca commitados**. Esse índice foi congelado em
  um commit e enviado como `refs/heads/arquivo/20261212/soft-del-wip-index`
  (`781a6157f055efd284b76d36926eea9d7a6a0097`).

Nada foi apagado: as worktrees continuam no disco e cada uma tem espelho no GitHub.

## Branches sem PR aberta — auditoria de conteudo

98 branches no remoto em 12/12/2026, 64 com PR aberta, 34 sem PR. Dessas, 5 nomes nao sao codigo
(`origin`, `contexto`, `ef10-8`, `f497`, `f503`) e **29 foram auditadas uma a uma**.

Metrica usada (o que de fato responde "este trabalho esta na main?"): para cada arquivo `A`/`M` desde o
`merge-base` com a main, contar as linhas que a branch acrescenta e que **nao existem, linha a linha, no
arquivo da main** (`grep -vx -F`). Zero = nada exclusivo. Os numeros abaixo sao dessa metrica.

`git cherry` nao serve nesses casos: quase toda branch contem merges da propria main, e o `git diff`
direto contra a main infla o resultado porque a branch esta **atras** (mostra a main "removendo" coisas
que na verdade ela adicionou depois).

| Branch | Arquivos desde o merge-base | Linhas exclusivas | Veredito |
|---|---:|---:|---|
| `arquivo/20261212/soft-del-wip-index` | 0 | 0 | Tree identico a main: arquivo do soft-delete ja mergeado, so com o indice congelado |
| `claude/chore-merge-pendencias-261205-1000` | 473 | 211 | Agregador antigo. Exclusivas = versao pre-reescrita da `20261206031500` (direto, sem `DO`/`EXECUTE`), lock/baselines velhos e o stub de `trigger_templates` — este ultimo recuperado na #732 |
| `chore/absorve-pendencias-588` | 631 | 78 | Idem. `useFavoriteEntities` da branch e o toggle manual antigo; a main usa mutacao + nomes resolvidos + regras de notificacao. Lock e `security_definer_hardening` atras |
| `claude/conserta-gate-rls-261209-1030` | 76 | 52 | `ia_conversas.py` versao anterior (118 linhas) — a main tem 163, com `gasto.json`, `TetoExcedido` e `INSTRUCAO`/`ESQUEMA` parametricos. Comentario da `20261207260000` redigido de outro jeito na main |
| `claude/feat-absorve-festive-cannon-261209-0230` | 102 | 43 | Main mais nova: `TIPOS_GRUPO`, `validarGrupoNovo(nome, tipo)`, schema da carteira |
| `claude/feat-extrator-conversas-261208-1435` | 13 | 42 | Mesmo caso do `ia_conversas.py`: a main e superconjunto |
| `claude/feat-rodizio-regras-dono-261206-1707` | 13 | 18 | Baseline DEFINER 132 na branch, 167 na main |
| `claude/chore-resgata-branches-dr-lgpd-261207-2350` | 8 | 16 | Stub de `trigger_templates` (13 linhas) — **unico trabalho real fora da main**; recuperado na #732 com o DDL alinhado a `20261207245000`. O `replay-from-empty.sh` da branch e anterior ao `pg_isready -h 127.0.0.1` |
| `claude/fix-replay-zzrtpol-261206-2340` | 5 | 16 | Traz o mesmo stub; mesma recuperacao na #732 |
| `claude/fix-gestor-ve-tudo-261206-1907` | 2 | 15 | Main reescreveu como `DO $$` com `FOREACH` + `to_regclass`; branch tinha `CREATE POLICY` direto (quebra em banco sem a tabela) |
| `claude/feat-bitrix-atividades-261208-1236` | 6 | 10 | Main mais nova: `vincular(atv, leads, negocios, contato, empresa, lead_vinc)` e `montar(..., lead_singu_id)` |
| `claude/feat-chave-pix-fornecedor-261206-2010` | 19 | 9 | A UI da chave PIX na main saiu para `SupplierPixDialogs.tsx`; a branch so importava o icone na pagina |
| `claude/feat-retencao-lgpd-261202-1347` | 4 | 7 | Baseline DEFINER 122, antigo |
| `claude/feat-ficha-campos-pessoais-261208-0938` | 4 | 7 | A main importa religiao com `religiao_origem='bitrix_sem_consentimento'` e a migration `20261208170000`; a branch descartava o campo |
| `claude/feat-carteira-pesquisa-ic-selos-261206-1857` | 38 | 7 | Baseline 140; lista de icones da sidebar evoluiu |
| `claude/fix-contatos-reprovada-ic-261206-1907` | 6 | 6 | Baseline 134, antigo |
| `dependabot/npm_and_yarn/minimatch-11.0.10` | 1 | 6 | **Regressiva**: o lock dela faz downgrade (`@elevenlabs/react` 1.25.1 -> 1.24.0, varios `@radix-ui` para versoes anteriores). Nao mergear; regenerar o lock |
| `claude/feat-nome-pa-uf-261206-1948` | 4 | 4 | Main tem o `como_dict` tratando lista e o `revertido_em` |
| `claude/fix-contratos-rls-definer-261209-0812` | 5 | 3 | Comentarios do baseline 167; a main tem versao propria |
| `claude/feat-resgata-catalogo-rpc-e-gates-261208-0130` | 20 | 2 | Gate de modulos orfaos: a main roda `check-orphan-modules.mjs` no `ci.yml:67` e lista o teste no `estado-real.yml:76` |
| `claude/fix-alertas-saude-dedupe-261206-2040` | 5 | 1 | Lista de `deno test` da CI; a main dividiu em mais steps |
| `claude/fix-paridade-schema-producao-261208-1454` | 28 | 1 | A unica linha exclusiva e `set_config('search_path', '', false)` — removida de proposito na main, porque zerava o `search_path` da sessao do gate e matava a migration seguinte |
| `claude/feat-auth-interna-e-dlq-261206-2115` | 1 | 1 | `let asserts = 0` num teste reescrito |
| `claude/docs-regra-bitrix-desatualizado-261208-1843` | 1 | 1 | A regra esta na main em `regras.md:114` |
| `claude/fix-aniversario-interesses-canonicos-261206-2105` | 8 | 0 | Nada exclusivo |
| `claude/feat-receita-bigquery-preencher-261206-1946` | 3 | 0 | Nada exclusivo |
| `claude/feat-conversas-criar-empresas-261209-1047` | 25 | 0 | Nada exclusivo |
| `claude/feat-bitrix-ligar-leads-261209-1342` | 22 | 0 | Nada exclusivo |
| `claude/fix-ci-merge-ref-261207-1530` | 2 | 0 | Nada exclusivo |

Conclusao: **26 branches sem PR nao tem nenhum trabalho fora da main** (a main e superset ou posterior),
1 e arquivo do que ja foi mergeado, 1 (dependabot) e regressiva e precisa ser regenerada, e **1 tinha
trabalho real** — o stub de `trigger_templates`, recuperado na #732.

Nada foi apagado: todas continuam no remoto com esta prova registrada.

## PRs abertas — migrations com o mesmo corpo

Mesmo risco de dupla verdade, agora entre PRs **abertas**: se duas PRs trazem o mesmo nome de
migration com corpos diferentes, a que fizer merge primeiro grava o ledger e a segunda é ignorada
(ou acusa checksum divergente) — a correção da segunda se perde sem erro visível.

Varredura: lista de arquivos de todas as PRs abertas via API → 21 nomes de migration distintos → dois
nomes aparecem em duas PRs cada.

- **#694 × #701** — mesmo corpo byte a byte. Merge na #694; a #701 fecha.
- **#663 × #695** — mesmo arquivo `20261209183100_views_do_negocio_leem_a_tabela_viva.sql`, corpos
  diferentes: `sha256 7e309e00…` (#663) × `sha256 0433e631…` (#695); diff 4 inserções / 20 remoções,
  e a #695 é **redução estrita** da #663:
  - a #695 não tem o `REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER` nas três views
    (`vw_deals_full`, `vw_forecast_mensal`, `vw_pipeline_stats`) — sem ele as views continuam com
    escrita herdada, que é exatamente o que o gate `views_negocio_tabela_viva.sql` (em `tests/rls/`) e a edge
    `external-data` (`USER_RLS_READ_ONLY_TABLES`) reprovam;
  - a #695 limita o laço de `_dormant` a tabelas com RLS desligada e deixa de fora RLS ligada sem
    policy nenhuma (`_dormant.company_tags` em produção, 11/12/2026).

  Ou seja: **a #663 é superconjunto** (carrega também ask-crm + índice duplicado + painel do time).
  Ordem correta: merge na **#663** primeiro; a #695 fecha depois, com esta prova — nunca mergear as
  duas, nem nessa ordem inversa.

## Anexo — classificação por PR

| PR | Classe | arquivos divergentes | arquivos novos | superados | a revisar |
|---|---|---|---|---|---|
| #379 | SUPERADO | 1 | 0 | 1 | 0 |
| #390 | SUPERADO | 2 | 0 | 2 | 0 |
| #405 | SUPERADO | 1 | 0 | 1 | 0 |
| #406 | SUPERADO | 2 | 0 | 2 | 0 |
| #438 | SUPERADO | 2 | 0 | 2 | 0 |
| #439 | SUPERADO | 1 | 0 | 1 | 0 |
| #440 | SUPERADO | 2 | 0 | 2 | 0 |
| #442 | SUPERADO | 2 | 0 | 2 | 0 |
| #460 | SUPERADO | 2 | 0 | 2 | 0 |
| #461 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #467 | SUPERADO | 1 | 0 | 1 | 0 |
| #468 | SUPERADO (contrato na main em 2026-12-08) | 2 | 0 | 2 | 0 |
| #472 | SUPERADO | 1 | 0 | 1 | 0 |
| #473 | SUPERADO | 1 | 0 | 1 | 0 |
| #477 | SUPERADO | 2 | 0 | 2 | 0 |
| #480 | SUPERADO | 1 | 0 | 1 | 0 |
| #482 | SUPERADO | 3 | 0 | 3 | 0 |
| #483 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #484 | SUPERADO | 4 | 0 | 4 | 0 |
| #485 | SUPERADO | 8 | 0 | 8 | 0 |
| #490 | SUPERADO | 9 | 0 | 9 | 0 |
| #491 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #493 | SUPERADO | 3 | 0 | 3 | 0 |
| #495 | SUPERADO | 4 | 0 | 4 | 0 |
| #496 | SUPERADO | 4 | 0 | 4 | 0 |
| #497 | SUPERADO | 3 | 0 | 3 | 0 |
| #499 | SUPERADO | 1 | 0 | 1 | 0 |
| #502 | SUPERADO | 8 | 0 | 8 | 0 |
| #503 | SUPERADO | 4 | 0 | 4 | 0 |
| #505 | SUPERADO | 6 | 0 | 6 | 0 |
| #508 | ABSORVIDO_RENOMEADO | 58 | 5 | 58 | 0 |
| #509 | SUPERADO | 1 | 0 | 1 | 0 |
| #511 | SUPERADO | 1 | 0 | 1 | 0 |
| #518 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #522 | SUPERADO | 4 | 0 | 4 | 0 |
| #523 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #524 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #529 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #533 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #534 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #536 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #537 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #538 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #539 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #541 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #542 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #543 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #544 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #545 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #546 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #547 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #548 | SUPERADO | 1 | 0 | 1 | 0 |
| #549 | SUPERADO | 2 | 0 | 2 | 0 |
| #551 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #552 | SUPERADO | 1 | 0 | 1 | 0 |
| #553 | SUPERADO | 1 | 0 | 1 | 0 |
| #554 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #558 | SUPERADO | 1 | 0 | 1 | 0 |
| #559 | SUPERADO | 4 | 0 | 4 | 0 |
| #562 | SUPERADO | 9 | 0 | 9 | 0 |
| #567 | SUPERADO | 3 | 0 | 3 | 0 |
| #569 | SUPERADO | 6 | 0 | 6 | 0 |
| #570 | SUPERADO | 1 | 0 | 1 | 0 |
| #571 | SUPERADO | 1 | 0 | 1 | 0 |
| #572 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #576 | ABSORVIDO (main superconjunto) | 1 | 0 | 0 | 0 |
| #578 | SUPERADO | 17 | 0 | 17 | 0 |
| #579 | SUPERADO | 1 | 0 | 1 | 0 |
| #580 | SUPERADO | 2 | 0 | 2 | 0 |
| #581 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #582 | SUPERADO | 1 | 0 | 1 | 0 |
| #583 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #585 | SUPERADO | 2 | 0 | 2 | 0 |
| #586 | SUPERADO | 6 | 0 | 6 | 0 |
| #588 | SUPERADO | 4 | 0 | 4 | 0 |
| #589 | SUPERADO | 9 | 0 | 9 | 0 |
| #590 | SUPERADO | 23 | 0 | 23 | 0 |
| #592 | SUPERADO | 2 | 0 | 2 | 0 |
| #594 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #597 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #600 | SUPERADO | 1 | 0 | 1 | 0 |
| #603 | SUPERADO | 4 | 0 | 4 | 0 |
| #607 | SUPERADO | 1 | 0 | 1 | 0 |
| #608 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #610 | SUPERADO (3 arquivos com versao posterior na main) | 18 | 0 | 18 | 0 |
| #612 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #617 | ABSORVIDO_RENOMEADO | 0 | 1 | 0 | 0 |
| #619 | SUPERADO | 2 | 0 | 2 | 0 |
| #623 | SUPERADO | 1 | 0 | 1 | 0 |
| #625 | SUPERADO | 1 | 0 | 1 | 0 |
| #629 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #630 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #631 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #632 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #633 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #635 | SUPERADO (ci.yml posterior) | 1 | 0 | 1 | 0 |
| #636 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #637 | SUPERADO | 1 | 0 | 1 | 0 |
| #639 | ABSORVIDO | 0 | 0 | 0 | 0 |
| #660 | SUPERADO POR PR ABERTA | 10 | 54 | 0 | 10 |
| #661 | SUPERADO POR PR ABERTA | 3 | 8 | 0 | 3 |
| #696 | SUPERADO POR PR ABERTA | 7 | 19 | 0 | 7 |
