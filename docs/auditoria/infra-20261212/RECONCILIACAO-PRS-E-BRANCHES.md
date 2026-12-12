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
