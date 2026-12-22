# Prova de branches — 22/12/2026

Conferência byte a byte antes de encerrar qualquer branch. Método: comparar o
**conteúdo de cada arquivo** alterado pela branch com o `main` atual
(`git diff --quiet <branch> origin/main -- <arquivo>`), e não o histórico — o
squash-merge reescreve os commits e faz `git rev-list` mentir.

Referência: `main` = `92f7e432c`.

## Branches com o conteúdo já incorporado (nada exclusivo — só falta podar)

| Branch | Prova |
| --- | --- |
| `claude/feat-ia-deepseek-261221-1250` | Incorporada pela #920. Dos 13 arquivos do commit `235d1deeb`, 5 estão idênticos e 8 diferem apenas por conterem também as mudanças posteriores das PRs #939/#943 sobre os mesmos arquivos; o centro da mudança (`_shared/fetch-utils.ts` com `aiModel()`/DeepSeek) está idêntico. |
| `claude/feat-ligacao-hello-historico-261221-1715` | `20261221171500_ligacao_hello_no_historico.sql` e `tests/rls/ligacao_hello_historico.sql` idênticos ao `main`. |
| `claude/fix-drift-colunas-261216-1344` | `20261216235500_alinha_colunas_e_checks_com_a_producao.sql` idêntico. |
| `claude/fix-drift-corpos-261216-1327` | `20261216233000_alinha_corpo_de_funcoes_com_a_producao.sql` idêntico. |
| `claude/fix-drift-estrutura-261216-1430` | Os 5 arquivos idênticos (inclui `20261216240000_alinha_estrutura_com_a_producao.sql`, absorvida pela #885). |
| `claude/fix-drift-permissoes-261216-1340` | `20261216235000_alinha_permissoes_com_a_producao.sql` idêntico. |
| `claude/fix-drift-policies-261216-1330` | `20261216234000_alinha_policies_com_a_producao.sql` idêntico. |
| `claude/fix-teste-espera-crescente-261216-1540` | `tests/rls/run-parada-antecipada_test.sh` idêntico. |
| `claude/fix-guia-atalhos-unico-261217-0933` | Mergeada na #909; `git diff` branch×main nos 3 caminhos tocados = 0 linhas (os 2 arquivos removidos também não existem mais no `main`). |
| `chore/resgate-bd-docker-20261221` | Os 4 arquivos de `docs/resgate-bd-docker/` idênticos. |
| `copilot/chore-bitrix-remove-rpcs-legadas-261221-1000` | Mergeada na #917; `20261221100000_remove_rpcs_legadas_bitrix.sql` já está no `main` (nunca chegou a ser aplicada em produção). |
| `copilot/chore-ledger-mergeadas-221222-0730` (#954), `copilot/chore-resgata-unico-171216` (#889), `copilot/docs-infr081-restore-drill-221222-0635` (#953), `copilot/docs-ledger-prs-261221-1700` (#926), `copilot/docs-runbook-vercel-261222-0100` (#941), `copilot/fix-a4-016-orfaos-261221-1830` (#929), `copilot/fix-infra-034-askcrm-allowlist-261222-0005` (#939), `copilot/fix-rls-descartavel-221222-0530` (#957), `copilot/fix-vend-202-rodizio-261221-2240` (#932), `copilot/merge-drift-d3-161216-1900` (#885), `copilot/chore-fix-jwt-proxies-lista-211221-211226-1114` (#919) | PR mergeada; os commits só aparecem como exclusivos porque o squash trocou o SHA. |
| `automation/inventario-estado` | `git diff` nos 5 arquivos de `inventario/estado` contra o `main` = 0 linhas (o job `contexto` regerou e a #912 publicou o mesmo conteúdo). |
| `dependabot/npm_and_yarn/minor-and-patch-c99a8bfb3d` | Único delta é `jsdom ^20.0.3`; o `main` já está em `^29.1.1` (#933). Todo o resto do lock já está no `main`. |

## O que continua existindo fora do `main` e por quê

| Branch | Situação |
| --- | --- |
| `claude/fix-drift-*` (5 branches) | Conteúdo já na `main`; servem só como referência do lote D3 de drift. |
| `contexto` | Regerada a cada execução do job `contexto`; é ponteiro, não trabalho. |
| `claude/*` com milhares de commits "exclusivos" e **0 arquivos de diferença** | Histórico antigo anterior à reescrita/squash; nenhum conteúdo. |

## Regra para o futuro

Branch só pode ser apagada quando `git diff --quiet <branch> origin/main -- <cada arquivo alterado>`
passar. O arquivo `docs/auditoria/AUDITORIA_BRANCHES_PRS_20261216.md` traz o inventário anterior.
