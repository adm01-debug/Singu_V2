Carga do banco (mural 10975/10976/10993, prioridade 2). Medido em produção pelo pg_stat_statements: `get_overdue_tasks` leu 925 GB em 26.542 chamadas (contador parado; o peso volta com 95 pessoas usando); `health_alerts` por `contact_id` 550 GB em 4.084; `companies` 195 GB em 48.768.

## O que muda

- **4 índices parciais** (`supabase/migrations/20261231241000_carga_do_banco.sql`): fila de follow-up aberto em `interactions` (mesma expressão do filtro), lembretes não concluídos, `health_alerts` aberto por contato, `companies` não reprovadas.
- **`get_overdue_tasks`**: só as duas linhas de `WHERE` passam a usar a expressão imutável do índice `((… AT TIME ZONE 'UTC')::date)`, igual a `::date` com o banco em UTC (conferido: 0 divergências em 139.000 linhas). Mesmo retorno, mesma ordem; a função não é reescrita.
- **`health_alerts` (164 MB em 4.017 linhas)** não é índice: `description`/`factors` são grandes em todas as linhas, inclusive as já `dismissed` (17 de 4.017 no ensaio). Apagar/arquivar `dismissed` é decisão de produto — fora desta entrega.
- **Desfazer**: `supabase/volta/20261231241000_carga_do_banco.volta.sql` (aplicada, reaplicada e reversível no ensaio).

## Verificado de verdade (banco descartável `singu-carga`, volume parecido: 95.000 empresas, 139.000 interações, 8.000 lembretes, 4.017 alertas)

`tests/perf/carga_do_banco.sql`, antes × depois na mesma sessão:

| Prova | Antes | Depois | Só antes | Só depois |
|---|---|---|---|---|
| Todas as tarefas (multiconjunto `EXCEPT ALL`) | 15.518 | 15.518 | **0** | **0** |
| Todas do vendedor us0 | 705 | 705 | **0** | **0** |
| `LIMIT 50` | 50 | 50 | topo do atraso | topo do atraso |

- `LIMIT 50`: ~300 tarefas empatadas no mesmo `days_overdue` no topo; a escolha de quais 50 varia por execução (hash do paralelo) — não é perda de tarefa, todas continuam na lista na visita seguinte. O corte cai sempre no empate do topo (0 fora do topo dos dois lados).
- Perna de follow-ups: **Bitmap Index Scan** no `ux_interactions_followup_atraso`, 0,7 ms, 12.858 linhas; lembretes: 0,9 ms (2.660 linhas).
- `get_overdue_tasks(NULL,50)`: ~30–45 ms (antes 44–68 ms). O resto do tempo é o JOIN/ORDER BY com `companies` (14.600 blocos lidos nas duas versões) — próximo passo, fora desta entrega.
- Índices: 112 kB + 48 kB + 216 kB + 656 kB.

## Pendências / decisão do dono

É **DDL em produção** (migration + troca de expressão em função): pelo Fluxo Git o merge fica com o dono. Nada foi aplicado em produção; o ensaio `singu-carga` foi apagado.

Arquivos: `supabase/migrations/20261231241000_carga_do_banco.sql`, `supabase/volta/20261231241000_carga_do_banco.volta.sql`, `tests/perf/carga_do_banco.sql`, `scripts/perf/carga_do_banco.sql`, `scripts/perf/carga_limpa.sql`, `scripts/perf/carga_medicao.sql`, `scripts/perf/get_overdue_tasks_md5.sql`.
