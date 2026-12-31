CREATE OR REPLACE FUNCTION public.empresas_sem_cnpj_enfileirar()
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_n integer;
BEGIN
  WITH emp AS MATERIALIZED (
    SELECT c.id, c.nome_crm, c.razao_social, c.tipo_cooperativa, public.fn_cnpj_chave(c.cnpj) AS chave,
           public.fn_nome_chave(c.nome_crm) AS nome,
           (SELECT public.fn_nome_chave(a.cidade || a.estado) FROM public.company_addresses a
             WHERE a.company_id = c.id AND nullif(btrim(a.cidade), '') IS NOT NULL AND nullif(btrim(a.estado), '') IS NOT NULL
             ORDER BY a.is_primary DESC NULLS LAST, a.created_at, a.id LIMIT 1) AS cidade
      FROM public.companies c WHERE c.deleted_at IS NULL
  ), par AS (
    SELECT s.id AS arquiva_id, min(k.id::text)::uuid AS fica_id, s.cidade
      FROM emp s JOIN emp k ON k.nome = s.nome AND k.cidade = s.cidade AND length(k.chave) = 14
     WHERE s.chave IS NULL AND s.nome IS NOT NULL AND s.nome !~ '^company[0-9]*$'
       AND NOT EXISTS (SELECT 1 FROM public.empresa_fusoes x WHERE x.desfeita_em IS NOT NULL
                        AND s.id IN (x.empresa_arquivada_id, x.empresa_fica_id) AND k.id IN (x.empresa_arquivada_id, x.empresa_fica_id))
     GROUP BY s.id, s.cidade HAVING count(*) = 1
  )
  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload)
  SELECT 'empresa_sem_cnpj_repetida', 'sem_cnpj:' || p.arquiva_id, 'cadastro de empresas',
         public.fn_revisao_payload_juncao('Sem CNPJ, parece repetida: ' || a.nome_crm, 'mesmo_nome_e_cidade',
           'Sem CNPJ, com o mesmo nome e a mesma cidade de uma empresa que tem CNPJ', f.chave, p.fica_id, p.arquiva_id,
           jsonb_build_object('cidade', p.cidade,
             'fica', jsonb_build_object('nome', f.nome_crm, 'razao_social', f.razao_social, 'tipo', f.tipo_cooperativa),
             'arquiva', jsonb_build_object('nome', a.nome_crm, 'razao_social', a.razao_social, 'tipo', a.tipo_cooperativa)))
    FROM par p JOIN emp f ON f.id = p.fica_id JOIN emp a ON a.id = p.arquiva_id
  ON CONFLICT (tipo, chave_origem) DO NOTHING;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END;
$function$
