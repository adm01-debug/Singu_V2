-- Medicoes do ensaio singu-carga (como rodar: psql -U postgres -d postgres -f scripts/perf/carga_medicao.sql)
\timing on
-- 1) tempo da funcao entregue (vistas de 50 linhas), com a sessao autenticada do vendedor us0
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', md5('us0')::uuid::text, true) IS NOT NULL;
SELECT count(*) AS tarefas_us0 FROM public.get_overdue_tasks(md5('us0')::uuid, 50);
ROLLBACK;
-- 2) plano externo (Function Scan) nao mostra o plano interno do plpgsql; a prova do indice e
--    EXPLAIN (ANALYZE, BUFFERS) das duas pernas com o mesmo WHERE:
EXPLAIN (ANALYZE, BUFFERS)
SELECT i.id FROM public.interactions i
WHERE COALESCE(i.follow_up_date, (i.data_followup AT TIME ZONE 'UTC'::text)::date) < CURRENT_DATE
  AND COALESCE(i.followup_concluido, false) = false
  AND (COALESCE(i.follow_up_required, false) OR COALESCE(i.requer_followup, false));
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.id FROM public.reminders r
WHERE (r.reminder_date AT TIME ZONE 'UTC'::text)::date < CURRENT_DATE
  AND COALESCE(r.is_completed, false) = false;
-- 3) bytes dos indices novos
SELECT indexname, pg_size_pretty(pg_relation_size(indexname::regclass)) AS tamanho
FROM pg_indexes
WHERE indexname IN ('ux_interactions_followup_atraso','ux_reminders_atrasados',
                    'idx_health_alerts_aberto_por_contato','idx_companies_ic_reprovada');
