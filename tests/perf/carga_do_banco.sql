-- Prova de que a migration 20261231241000 nao muda o resultado de get_overdue_tasks e que as
-- leituras passam a usar indices (rodar no banco de ensaio com volume, depois da ida):
--   psql -U postgres -d postgres -v ON_ERROR_STOP=1 -f tests/perf/carga_do_banco.sql
--
-- Metodo: na MESMA sessao (CURRENT_DATE e now() fixos) a funcao entregue e comparada com a
-- versao ORIGINAL, reconstruida aqui a partir do corpo da funcao entregue desfazendo a troca da
-- expressao SO no texto SQL (volta a data_followup::date e reminder_date::date, que era o corpo
-- original).
--
-- ATENCAO ao LIMIT: ORDER BY days_overdue DESC LIMIT p_limit, com centenas de tarefas empatadas
-- no mesmo dias de atraso; quem sai entre os empatados depende do plano fisico. Por isso a prova
-- compara (a) sem corte (p_limit = 2147483647 - todas as linhas, em multiconjunto EXCEPT ALL nos
-- dois sentidos) e (b) o LIMIT 50: qualquer linha que uma devolve e a outra nao tem que ter
-- days_overdue empatado com a menor nota do corte e mesma prioridade (mesma tarefa, escolha
-- diferente entre empatados). Nada pode divergir em due_date, company_name ou priority da mesma
-- chave.
SET client_min_messages TO WARNING;
BEGIN;
DO $t$
DECLARE v_def text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_overdue_tasks' AND strpos(prosrc,'AT TIME ZONE') > 0) THEN
    RAISE EXCEPTION 'funcao entregue nao esta aplicada (rode a migration primeiro)';
  END IF;
  v_def := pg_get_functiondef('public.get_overdue_tasks(uuid,integer)'::regprocedure);
  v_def := replace(v_def, 'public.get_overdue_tasks(', 'public.edb_test_old(');
  v_def := replace(v_def, 'COALESCE(i.follow_up_date, (i.data_followup AT TIME ZONE ''UTC''::text)::date)', 'COALESCE(i.follow_up_date::date, i.data_followup::date)');
  v_def := replace(v_def, '(r.reminder_date AT TIME ZONE ''UTC''::text)::date', 'r.reminder_date::date');
  IF v_def LIKE '%AT TIME ZONE%' THEN RAISE EXCEPTION 'reconstrucao da versao antiga incompleta'; END IF;
  EXECUTE v_def;
END $t$;

CREATE TEMP TABLE r_old_tudo AS SELECT * FROM public.edb_test_old(NULL, 2147483647);
CREATE TEMP TABLE r_new_tudo AS SELECT * FROM public.get_overdue_tasks(NULL, 2147483647);
CREATE TEMP TABLE r_old_50 AS SELECT * FROM public.edb_test_old(NULL, 50);
CREATE TEMP TABLE r_new_50 AS SELECT * FROM public.get_overdue_tasks(NULL, 50);

SELECT 'todas as tarefas: antes x depois' AS prova,
       (SELECT count(*) FROM r_old_tudo) AS antes,
       (SELECT count(*) FROM r_new_tudo) AS depois,
       (SELECT count(*) FROM (SELECT * FROM r_old_tudo EXCEPT ALL SELECT * FROM r_new_tudo) x) AS so_antes,
       (SELECT count(*) FROM (SELECT * FROM r_new_tudo EXCEPT ALL SELECT * FROM r_old_tudo) x) AS so_depois
UNION ALL
SELECT 'todas as tarefas do vendedor us0: antes x depois',
       (SELECT count(*) FROM (SELECT * FROM public.edb_test_old(md5('us0')::uuid, 2147483647)) x),
       (SELECT count(*) FROM (SELECT * FROM public.get_overdue_tasks(md5('us0')::uuid, 2147483647)) y),
       (SELECT count(*) FROM (SELECT * FROM public.edb_test_old(md5('us0')::uuid, 2147483647) EXCEPT ALL SELECT * FROM public.get_overdue_tasks(md5('us0')::uuid, 2147483647)) x),
       (SELECT count(*) FROM (SELECT * FROM public.get_overdue_tasks(md5('us0')::uuid, 2147483647) EXCEPT ALL SELECT * FROM public.edb_test_old(md5('us0')::uuid, 2147483647)) y);
-- esperado: so_antes = 0 e so_depois = 0 nas duas linhas.

-- LIMIT 50: com ORDER BY days_overdue DESC LIMIT 50 e ~300 tarefas empatadas no topo (348 no dia),
-- a escolha de QUAIS 50 sai muda a cada execucao (hash/node do paralelo). Por isso a prova do corte
-- acima e: as duas devolvem 50, todas com days_overdue = maior atraso (o corte cai no empate do topo,
-- nao ha perda de nota) e a quantidade de linhas so de um lado e igual dos dois lados.
WITH div AS (
  SELECT 'so_antes' AS lado, d.* FROM (TABLE r_old_50 EXCEPT ALL TABLE r_new_50) d
  UNION ALL
  SELECT 'so_depois', d.* FROM (TABLE r_new_50 EXCEPT ALL TABLE r_old_50) d
), topo AS (
  SELECT max(days_overdue) AS m FROM (TABLE r_old_50 UNION ALL TABLE r_new_50) x
)
SELECT 'LIMIT 50: todas no topo do atraso' AS prova,
  (SELECT count(*) FROM r_old_50) AS antes, (SELECT count(*) FROM r_new_50) AS depois,
  (SELECT count(*) FROM r_old_50, topo WHERE days_overdue <> topo.m) AS antes_fora_do_topo,
  (SELECT count(*) FROM r_new_50, topo WHERE days_overdue <> topo.m) AS depois_fora_do_topo,
  (SELECT count(*) FROM div WHERE lado='so_antes') AS so_antes,
  (SELECT count(*) FROM div WHERE lado='so_depois') AS so_depois;
-- esperado: antes = depois = 50, antes_fora_do_topo = depois_fora_do_topo = 0,
-- so_antes = so_depois (trocas entre as tarefas empatadas no topo; cada perdedora sai na visita seguinte).
ROLLBACK;

-- De onde sai o tempo (medido em singu-carga, 2026-12-31, volume em producao +-):
--   * a perna de follow-ups com indice: Bitmap Index Scan on ux_interactions_followup_atraso 0,7 ms
--     (12.858 linhas) + Bitmap Heap Scan 10,6 ms; a perna de reminders: 0,9 ms (2.660 linhas).
--   * o resto (~30-45 ms) e o JOIN/ORDER BY com companies (95.000 linhas) que o plpgsql faz por inteiro
--     para devolver so 50 linhas: 14.600 blocos lidos em TODAS as versoes (antiga 14.636, nova 14.595).
--   * por isso get_overdue_tasks(NULL,50) fica em ~30-45 ms (antiga 44-68 ms) - abaixo de 50 ms mas
--     sem folga grande: o ganho de verdade vem do proximo passo (cortar companies cedo), fora desta entrega.
--   * conferido que a mesma consulta com a policy/role authenticated acessa o indice e devolve as mesmas 50.
