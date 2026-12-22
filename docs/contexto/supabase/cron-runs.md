# Cron — execuções recentes

Últimas 3 por job (7 dias). Definições em `cron.md`.


## 1 · zapp-generate-daily-summaries

_nenhum_


## 2 · zapp-process-pending-media

_nenhum_


## 3 · zapp-embed-pending-messages

_nenhum_


## 4 · zapp-curate-training-dataset

_nenhum_


## 5 · zapp-cleanup-expired-media

_nenhum_


## 12 · singu-rodizio-segmentar

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 01:00:00 | succeeded | 10.64 | 1 row |
| 2026-12-21 01:00:00 | succeeded | 11.70 | 1 row |
| 2026-12-20 01:00:00 | succeeded | 11.25 | 1 row |


## 13 · singu-rodizio-closer

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-21 06:00:00 | succeeded | 0.10 | 1 row |


## 14 · singu-rodizio-sdr

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-21 06:10:00 | succeeded | 0.06 | 1 row |


## 15 · singu-rodizio-bloqueios

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 07:10:00 | succeeded | 1.95 | 1 row |
| 2026-12-21 07:10:00 | succeeded | 0.98 | 1 row |
| 2026-12-20 07:10:00 | succeeded | 1.77 | 1 row |


## 288 · ai-gateway-alerts-eval

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:21:00 | succeeded | 76.91 | 1 row |
| 2026-12-22 10:16:05 | failed | 141.49 | ERROR:  canceling statement due to statement timeout CONTEXT:  SQL statement "SELECT COUNT(*), COUNT(*) FILTER (WHERE status <> 'success'),          percentile_cont(0.95) WITHIN GROUP (ORDER BY duration_ms)                                       FROM public.ai_gateway_metrics    WHERE created_at >= n |
| 2026-12-22 10:11:00 | succeeded | 0.09 | 1 row |


## 289 · auto_resolve_ai_gateway_alerts

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:24:00 | succeeded | 0.21 | 1 row |
| 2026-12-22 10:19:00 | failed | 10.02 | job startup timeout |
| 2026-12-22 09:59:00 | succeeded | 37.09 | 1 row |


## 290 · ai-gateway-metrics-ensure-partition

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 03:15:01 | succeeded | 0.04 | 1 row |
| 2026-12-21 03:15:00 | succeeded | 0.04 | 1 row |
| 2026-12-20 03:15:00 | succeeded | 0.08 | 1 row |


## 291 · ai-gateway-metrics-drop-old

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-20 04:00:00 | succeeded | 0.05 | 1 row |


## 292 · cleanup_rpc_perf_samples_daily

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 03:30:00 | succeeded | 0.02 | 1 row |
| 2026-12-21 03:30:00 | succeeded | 0.10 | 1 row |
| 2026-12-20 03:30:00 | succeeded | 0.03 | 1 row |


## 293 · capture-degraded-rpc-plans

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:21:00 | succeeded | 77.02 | 1 row |
| 2026-12-22 10:06:00 | succeeded | 0.13 | 1 row |
| 2026-12-22 09:51:00 | failed | 21.33 | job startup timeout |


## 858 · cleanup_cron_job_run_details_daily

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 04:37:00 | succeeded | 0.62 | 1 row |
| 2026-12-21 04:37:00 | succeeded | 2.47 | 1 row |
| 2026-12-20 04:37:00 | succeeded | 2.18 | 1 row |


## 2444 · singu-edge-validation-queue-worker

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:24:00 | succeeded | 0.04 | 1 row |
| 2026-12-22 10:19:00 | failed | 10.01 | job startup timeout |
| 2026-12-22 10:14:00 | failed | 10.13 | job startup timeout |


## 2445 · singu-edge-process-webhook-dlq

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 09:59:00 | succeeded | 0.05 | 1 row |
| 2026-12-22 09:54:00 | failed | 10.02 | job startup timeout |
| 2026-12-22 09:49:05 | succeeded | 5.39 | 1 row |


## 2446 · singu-edge-sequence-processor

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:24:00 | succeeded | 0.09 | 1 row |
| 2026-12-22 09:59:00 | succeeded | 0.06 | 1 row |
| 2026-12-22 09:54:09 | succeeded | 17.09 | 1 row |


## 2447 · singu-edge-nurturing-runner

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:16:05 | succeeded | 0.53 | 1 row |
| 2026-12-22 09:46:04 | succeeded | 0.42 | 1 row |
| 2026-12-22 09:31:00 | failed | 10.01 | job startup timeout |


## 2448 · singu-edge-check-notifications

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:07:00 | succeeded | 0.06 | 1 row |
| 2026-12-22 09:07:00 | succeeded | 0.03 | 1 row |
| 2026-12-22 08:07:00 | succeeded | 0.04 | 1 row |


## 2449 · singu-edge-check-health-alerts

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:17:06 | succeeded | 0.22 | 1 row |
| 2026-12-22 09:17:00 | succeeded | 0.03 | 1 row |
| 2026-12-22 08:17:00 | succeeded | 0.05 | 1 row |


## 2450 · singu-edge-mql-evaluator

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 09:27:00 | succeeded | 0.06 | 1 row |
| 2026-12-22 08:27:00 | succeeded | 0.05 | 1 row |
| 2026-12-22 07:27:00 | succeeded | 0.06 | 1 row |


## 2451 · singu-edge-revops-snapshot-builder

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 04:00:00 | succeeded | 0.04 | 1 row |
| 2026-12-21 04:00:00 | succeeded | 0.05 | 1 row |
| 2026-12-20 04:00:00 | succeeded | 0.01 | 1 row |


## 2452 · singu-edge-lead-score-cron

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 05:20:00 | succeeded | 0.06 | 1 row |
| 2026-12-21 05:20:00 | succeeded | 0.01 | 1 row |
| 2026-12-20 05:20:00 | succeeded | 0.01 | 1 row |


## 2453 · singu-edge-cs-health-recalc

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 05:40:00 | succeeded | 0.01 | 1 row |
| 2026-12-21 05:40:00 | succeeded | 0.01 | 1 row |
| 2026-12-20 05:40:00 | succeeded | 0.01 | 1 row |


## 2454 · singu-edge-forecast-snapshot-cron

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 06:10:00 | succeeded | 0.06 | 1 row |
| 2026-12-21 06:10:00 | succeeded | 0.01 | 1 row |
| 2026-12-20 06:10:00 | succeeded | 0.05 | 1 row |


## 2455 · singu-edge-client-notifications

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-21 11:03:00 | succeeded | 0.03 | 1 row |
| 2026-12-20 11:03:00 | succeeded | 0.03 | 1 row |
| 2026-12-19 11:03:00 | succeeded | 0.04 | 1 row |


## 2456 · singu-edge-template-success-notifications

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-21 12:13:00 | succeeded | 0.03 | 1 row |
| 2026-12-20 12:13:00 | succeeded | 0.01 | 1 row |
| 2026-12-19 12:13:00 | succeeded | 0.01 | 1 row |


## 2457 · singu-edge-weekly-digest

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:23:00 | succeeded | 0.08 | 1 row |
| 2026-12-22 09:23:00 | succeeded | 0.03 | 1 row |
| 2026-12-22 08:23:00 | succeeded | 0.03 | 1 row |


## 2458 · check-contact-health-daily

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 00:00:00 | succeeded | 3.49 | 1 row |
| 2026-12-21 00:00:00 | succeeded | 4.08 | 1 row |
| 2026-12-20 00:00:00 | succeeded | 4.49 | 1 row |


## 2459 · mtta-sla-breach-auto-ack-hourly

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:07:00 | succeeded | 0.04 | 1 row |
| 2026-12-22 09:07:00 | succeeded | 0.09 | 1 row |
| 2026-12-22 08:07:00 | succeeded | 0.06 | 1 row |


## 2460 · mtta-auto-ack-heartbeat-watchdog

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:00:00 | succeeded | 0.02 | 1 row |
| 2026-12-22 09:30:00 | failed | 20.50 | job startup timeout |
| 2026-12-22 09:00:00 | succeeded | 0.20 | 1 row |


## 2461 · cleanup-simulated-alerts-weekly

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-20 03:00:00 | succeeded | 0.05 | 1 row |


## 2462 · revalidate-stale-emails

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 04:00:00 | succeeded | 0.34 | INSERT 0 1 |
| 2026-12-21 04:00:00 | succeeded | 0.18 | INSERT 0 1 |
| 2026-12-20 04:00:00 | succeeded | 0.10 | INSERT 0 0 |


## 2463 · singu-social-enqueue-daily

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 05:00:00 | succeeded | 3.04 | 1 row |
| 2026-12-21 05:00:00 | succeeded | 15.59 | 1 row |
| 2026-12-20 05:00:00 | succeeded | 15.09 | 1 row |


## 2464 · singu-social-dispatch

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:24:00 | succeeded | 0.13 | 1 row |
| 2026-12-22 10:19:00 | failed | 10.01 | job startup timeout |
| 2026-12-22 10:14:09 | succeeded | 32.40 | 1 row |


## 2465 · singu-social-requeue-stuck

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:25:00 | succeeded | 0.07 | 1 row |
| 2026-12-22 09:25:00 | succeeded | 0.09 | 1 row |
| 2026-12-22 08:25:00 | succeeded | 0.03 | 1 row |


## 3697 · singu-carteira-protecoes

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 07:20:00 | succeeded | 0.05 | 1 row |
| 2026-12-21 07:20:00 | succeeded | 0.06 | 1 row |
| 2026-12-20 07:20:00 | succeeded | 0.04 | 1 row |


## 3698 · singu-carteira-validacao-ic

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 07:30:00 | succeeded | 3.52 | 1 row |
| 2026-12-21 07:30:00 | succeeded | 4.03 | 1 row |
| 2026-12-20 07:30:00 | succeeded | 3.94 | 1 row |


## 3705 · apply-data-retention-daily

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 03:15:01 | succeeded | 2.17 | 23 rows |
| 2026-12-21 03:15:00 | succeeded | 6.28 | 23 rows |
| 2026-12-20 03:15:00 | succeeded | 2.07 | 23 rows |


## 3706 · singu-edge-smart-notify

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 08:00:00 | succeeded | 0.04 | 1 row |
| 2026-12-22 04:00:00 | succeeded | 0.16 | 1 row |
| 2026-12-22 00:00:00 | succeeded | 0.02 | 1 row |


## 3707 · singu-edge-automation-runner

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:07:00 | succeeded | 0.05 | 1 row |
| 2026-12-22 09:37:00 | succeeded | 0.04 | 1 row |
| 2026-12-22 09:07:00 | succeeded | 0.02 | 1 row |


## 3708 · rate-limit-windows-gc

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:11:00 | succeeded | 0.01 | DELETE 2 |
| 2026-12-22 09:56:04 | succeeded | 0.10 | DELETE 2 |
| 2026-12-22 09:41:09 | succeeded | 0.30 | DELETE 1 |


## 3709 · singu-carteira-alertas

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 07:40:00 | succeeded | 0.21 | 1 row |
| 2026-12-21 07:40:00 | succeeded | 0.33 | 1 row |
| 2026-12-20 07:40:00 | succeeded | 0.37 | 1 row |


## 3710 · singu-edge-zapp-messages-sync

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:24:00 | succeeded | 0.04 | 1 row |
| 2026-12-22 10:21:00 | succeeded | 0.06 | 1 row |
| 2026-12-22 10:18:00 | failed | 27.57 | job startup timeout |


## 3711 · singu-edge-process-behavioral-regen-queue

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:24:00 | succeeded | 0.08 | 1 row |
| 2026-12-22 10:19:00 | failed | 10.02 | job startup timeout |
| 2026-12-22 10:14:09 | succeeded | 35.18 | 1 row |


## 3843 · revalidate-stale-phones

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 04:30:00 | succeeded | 0.14 | INSERT 0 0 |
| 2026-12-21 04:30:00 | succeeded | 0.10 | INSERT 0 0 |
| 2026-12-20 04:30:00 | succeeded | 0.12 | INSERT 0 0 |


## 4876 · vendas-metricas-categoria-diario

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 03:22:00 | succeeded | 0.05 | 1 row |
| 2026-12-21 03:22:00 | succeeded | 0.09 | 1 row |
| 2026-12-20 03:22:00 | succeeded | 0.08 | 1 row |


## 4877 · singu-relatorios-agendados-diario

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 06:17:00 | failed | 10.91 | job startup timeout |
| 2026-12-21 06:17:00 | succeeded | 0.04 | 0 rows |
| 2026-12-20 06:17:00 | succeeded | 0.03 | 0 rows |


## 4878 · singu-carrier-daily-check

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 04:45:00 | succeeded | 1.76 | 1 row |
| 2026-12-21 04:45:00 | succeeded | 3.07 | 1 row |
| 2026-12-20 04:45:00 | succeeded | 2.96 | 1 row |


## 4879 · singu-supplier-daily-check

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 04:50:00 | succeeded | 1.59 | 1 row |
| 2026-12-21 04:50:00 | succeeded | 3.13 | 1 row |
| 2026-12-20 04:50:00 | succeeded | 2.97 | 1 row |


## 4880 · singu-eventos-despachante-1min

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:25:00 | succeeded | 0.02 | 0 rows |
| 2026-12-22 10:24:00 | succeeded | 0.06 | 0 rows |
| 2026-12-22 10:23:00 | succeeded | 0.02 | 0 rows |


## 4881 · singu-generate-smart-alerts-daily

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 07:10:00 | succeeded | 2.49 | 1 row |
| 2026-12-21 07:10:00 | succeeded | 0.77 | 1 row |
| 2026-12-20 07:10:00 | succeeded | 6.84 | 1 row |


## 4882 · singu-generate-auto-alerts-daily

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 07:20:00 | succeeded | 0.09 | 1 row |
| 2026-12-21 07:20:00 | succeeded | 0.14 | 1 row |
| 2026-12-20 07:20:00 | succeeded | 0.16 | 1 row |


## 4883 · singu-generate-daily-alerts-crm

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 07:30:00 | succeeded | 0.17 | 1 row |
| 2026-12-21 07:30:00 | succeeded | 0.53 | 1 row |
| 2026-12-20 07:30:00 | succeeded | 0.40 | 1 row |


## 4884 · singu-edge-intent-aggregator

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 10:12:00 | succeeded | 0.07 | 1 row |
| 2026-12-22 09:12:00 | succeeded | 0.05 | 1 row |
| 2026-12-22 08:12:00 | succeeded | 0.03 | 1 row |


## 4885 · singu-edge-abm-account-scorer

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 09:42:00 | succeeded | 0.06 | 1 row |
| 2026-12-22 08:42:00 | succeeded | 0.00 | 1 row |
| 2026-12-22 07:42:00 | succeeded | 0.06 | 1 row |


## 4886 · singu-edge-connection-anomaly-detector

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 06:27:00 | succeeded | 0.08 | 1 row |
| 2026-12-22 00:27:00 | succeeded | 0.04 | 1 row |
| 2026-12-21 18:27:00 | succeeded | 0.06 | 1 row |


## 4956 · singu-reporting-kpis-diario

| início (UTC) | status | duração (s) | mensagem |
|---|---|---|---|
| 2026-12-22 03:50:00 | succeeded | 5.49 | 1 row |
| 2026-12-21 03:50:00 | succeeded | 4.30 | 1 row |
| 2026-12-20 03:50:00 | succeeded | 3.17 | 1 row |
