CREATE OR REPLACE FUNCTION public.cnpj_repetido_pares()
 RETURNS TABLE(cnpj text, fica_id uuid, arquiva_id uuid, classe text, motivo_codigo text, detalhe jsonb)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH dec AS MATERIALIZED (
    SELECT least(x.a, x.b) AS a, greatest(x.a, x.b) AS b,
           CASE min(x.ordem) WHEN 1 THEN 'juncao_desfeita' WHEN 2 THEN 'recusado_na_fila' ELSE 'aguardando_na_fila' END AS codigo
      FROM (SELECT f.empresa_fica_id AS a, f.empresa_arquivada_id AS b, 1 AS ordem FROM public.empresa_fusoes f WHERE f.desfeita_em IS NOT NULL
            UNION ALL
            SELECT (q.payload->'referencias'->>'company_id')::uuid, (q.payload->'referencias'->>'arquiva_id')::uuid, CASE q.status WHEN 'recusada' THEN 2 ELSE 3 END
              FROM public.fila_revisao q
             WHERE q.tipo IN ('cnpj_repetido', 'empresa_sem_cnpj_repetida') AND q.status IN ('recusada', 'pendente')) x
     GROUP BY 1, 2
  ), rep AS MATERIALIZED (
    SELECT public.fn_cnpj_chave(c.cnpj) AS chave FROM public.companies c
     WHERE c.deleted_at IS NULL AND length(public.fn_cnpj_chave(c.cnpj)) = 14
     GROUP BY 1 HAVING count(*) > 1
  ), emp AS MATERIALIZED (
    SELECT rep.chave, c.id, c.nome_crm, c.razao_social, c.tipo_cooperativa, c.ic_reprovada_em, c.bitrix_company_id, c.created_at,
           public.fn_nome_chave(c.nome_crm) AS n1,
           cu.vendedor_id, cu.vendedor_nome,
           (SELECT count(*) FROM public.contacts x WHERE x.company_id = c.id AND x.deleted_at IS NULL) AS contatos,
           (SELECT count(*) FROM public.interactions x WHERE x.company_id = c.id) AS conversas
      FROM rep JOIN public.companies c ON public.fn_cnpj_chave(c.cnpj) = rep.chave AND c.deleted_at IS NULL
      LEFT JOIN public.customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  ), ord AS (
    SELECT emp.*, row_number() OVER w AS pos, count(*) OVER (PARTITION BY chave) AS total
      FROM emp WINDOW w AS (PARTITION BY chave ORDER BY (vendedor_id IS NOT NULL) DESC, contatos + conversas DESC,
                                                       (bitrix_company_id IS NOT NULL) DESC, created_at, id)
  ), par AS (
    SELECT f.chave, f.id AS f_id, a.id AS a_id, f.total,
           (f.vendedor_id IS NOT NULL AND a.vendedor_id IS NOT NULL AND f.vendedor_id <> a.vendedor_id) AS vendedores_diferentes,
           (f.tipo_cooperativa IS DISTINCT FROM a.tipo_cooperativa) AS tipos_diferentes,
           (f.ic_reprovada_em IS NOT NULL OR a.ic_reprovada_em IS NOT NULL) AS reprovada,
           coalesce(f.n1 = a.n1 OR (
             f.tipo_cooperativa IS NULL AND f.nome_crm !~ '/ *[A-Za-z]{2} *$' AND a.nome_crm !~ '/ *[A-Za-z]{2} *$'
             AND least(length(f.n1), length(a.n1)) >= 5
             AND (position(f.n1 IN a.n1) > 0 OR position(a.n1 IN f.n1) > 0)), false) AS nomes_batem,
           jsonb_build_object(
             'fica', jsonb_build_object('nome', f.nome_crm, 'razao_social', f.razao_social, 'tipo', f.tipo_cooperativa,
               'vendedor', f.vendedor_nome, 'contatos', f.contatos, 'conversas', f.conversas),
             'arquiva', jsonb_build_object('nome', a.nome_crm, 'razao_social', a.razao_social, 'tipo', a.tipo_cooperativa,
               'vendedor', a.vendedor_nome, 'contatos', a.contatos, 'conversas', a.conversas)) AS det
      FROM ord f JOIN ord a ON a.chave = f.chave AND a.pos > 1 WHERE f.pos = 1
  )
  SELECT chave, f_id, a_id, CASE WHEN dec.codigo IS NOT NULL THEN 'decidido' WHEN m.codigo = 'nomes_batem' THEN 'claro' ELSE 'duvidoso' END, m.codigo, det
    FROM par LEFT JOIN dec ON dec.a = least(par.f_id, par.a_id) AND dec.b = greatest(par.f_id, par.a_id)
   CROSS JOIN LATERAL (SELECT CASE
      WHEN dec.codigo IS NOT NULL THEN dec.codigo
      WHEN total > 2 THEN 'tres_ou_mais'
      WHEN vendedores_diferentes THEN 'vendedores_diferentes'
      WHEN reprovada THEN 'reprovada_ic'
      WHEN tipos_diferentes THEN 'tipos_diferentes'
      WHEN NOT nomes_batem THEN 'nomes_diferentes'
      ELSE 'nomes_batem' END AS codigo) m
$function$
