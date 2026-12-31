SELECT count(*) AS linhas, md5(string_agg(t::text, '|' ORDER BY t.task_type, t.task_id)) AS resultado
FROM public.get_overdue_tasks(NULL, 50) t;
SELECT count(*) AS linhas, md5(string_agg(t::text, '|' ORDER BY t.task_type, t.task_id)) AS resultado
FROM public.get_overdue_tasks(md5('us0')::uuid, 50) t;
