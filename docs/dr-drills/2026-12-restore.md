# Restore Drill — 2026-12

Evidência da execução real do workflow **Teste de restauração lógica** (`restore-drill.yml`) em 22/12/2026. Fecha a falta de evidência do item **INFR-081**.

## Identificação

- **Workflow**: [Teste de restauração lógica — run 50956704942](https://github.com/adm01-debug/Singu_V2/actions/runs/50956704942) (`workflow_dispatch`)
- **Commit de origem**: `2d0d184bc8a937281c5bd7d9417173cf1ee51220` (`main`)
- **Início**: 2026-12-22T02:44:24Z (dispatch) · **Fim**: 2026-12-22T04:19:24Z (~1h35 de fila + execução)
- **Artifact**: `restore-drill-report` do run (relatório `restore-drill-20261222T041734Z-cPkDGJ.md`)
- **Tipo**: restauração lógica de dump com `REPEATABLE READ READ ONLY` para PostgreSQL efêmero. **Não é PITR** — o PITR do projeto canônico depende de ativação paga (item INFR-099, decisão do dono) e continua não comprovado.

## Resultado: ✅ sucesso

| Job | Início (UTC) | Fim (UTC) | Resultado |
|---|---|---|---|
| `integration` | 03:00:30 | 03:01:26 | success |
| `replay-empty` | 03:20:43 | 03:23:05 | success |
| `verify-suite` | 03:59:28 | 04:01:14 | success |
| `restore` | 04:00:37 | 04:19:23 | success |

## Tempo medido

- **Job `restore` (fim a fim)**: 18min46s (04:00:37 → 04:19:23 UTC)
- **Restore do dump no PostgreSQL efêmero**: 97s (fase 2 do relatório)
- **Preflight**: 4s (binários e conectividade OK)
- **Smoke queries**: OK
- **Paridade**: OK — drift 0,0000% em todas as tabelas críticas

## Contagens validadas (snapshot × drill)

| Tabela | Snapshot | Drill | Drift |
|---|---|---|---|
| `contacts` | 25.163 | 25.163 | 0,0000% |
| `deals` | 3 | 3 | 0,0000% |
| `interactions` | 66.869 | 66.869 | 0,0000% |
| `companies` | 59.842 | 59.842 | 0,0000% |
| `whatsapp_messages` | 80.441 | 80.441 | 0,0000% |
| `user_roles` | 13 | 13 | 0,0000% |
| `profiles` | 23 | 23 | 0,0000% |

## Observações

- A instância efêmera é destruída no teardown; nenhuma credencial entra no relatório.
- O drill valida o dump lógico do momento da execução; a recuperação dos snapshots diários do provedor e o PITR seguem **NÃO COMPROVADOS** até ativação do PITR (INFR-099) e um exercício com ponto histórico.
- Próxima execução: 1ª terça-feira de cada mês (calendário em [`README.md`](./README.md)).
