\timing on
\pset pager off
\echo '==== 1) get_overdue_tasks: plano ===='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM public.get_overdue_tasks(NULL, 50);
\echo '==== 2) health_alerts por contato (contato 360: pending_health_alerts) ===='
EXPLAIN (ANALYZE, BUFFERS) SELECT ha.* FROM public.health_alerts ha WHERE ha.contact_id = md5('ct1')::uuid AND ha.user_id = md5('us0')::uuid AND ha.dismissed = false;
\echo '==== 2b) contato 360 inteiro ===='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM public.vw_singu_contact_360 WHERE contact_id = md5('ct1')::uuid;
\echo '==== 3) lista de companies como usuario autenticado (carteira do us0) ===='
BEGIN;
SELECT set_config('request.jwt.claim.sub', md5('us0')::uuid::text, true) \g /dev/null
SELECT set_config('request.jwt.claims', json_build_object('sub', md5('us0')::uuid::text, 'role', 'authenticated')::text, true) \g /dev/null
SET LOCAL ROLE authenticated;
EXPLAIN (ANALYZE, BUFFERS) SELECT c.id, c.nome_fantasia, c.status, c.created_at FROM public.companies c ORDER BY c.created_at DESC LIMIT 50;
ROLLBACK;
\echo '==== repeticoes: tempo em ms ===='
DO $$
DECLARE t timestamp; v_ms numeric[]; i int;
BEGIN
  FOR i IN 1..5 LOOP t := clock_timestamp(); PERFORM * FROM public.get_overdue_tasks(NULL, 50); v_ms := array_append(v_ms, round(extract(milliseconds from clock_timestamp() - t), 1)); END LOOP;
  RAISE NOTICE 'get_overdue_tasks ms: %', v_ms;
  v_ms := '{}';
  FOR i IN 1..5 LOOP t := clock_timestamp(); PERFORM ha.description, ha.factors, ha.title FROM public.health_alerts ha WHERE ha.contact_id = md5('ct1')::uuid AND ha.user_id = md5('us0')::uuid AND ha.dismissed = false; v_ms := array_append(v_ms, round(extract(milliseconds from clock_timestamp() - t), 1)); END LOOP;
  RAISE NOTICE 'health_alerts por contato ms: %', v_ms;
  v_ms := '{}';
  FOR i IN 1..5 LOOP t := clock_timestamp(); PERFORM * FROM public.vw_singu_contact_360 WHERE contact_id = md5('ct1')::uuid; v_ms := array_append(v_ms, round(extract(milliseconds from clock_timestamp() - t), 1)); END LOOP;
  RAISE NOTICE 'vw_singu_contact_360 ms: %', v_ms;
END $$;
SELECT 'md5 get_overdue_tasks(NULL,50)' k, md5(string_agg(t::text, '|' ORDER BY t.task_type, t.task_id)) v FROM public.get_overdue_tasks(NULL, 50) t;
