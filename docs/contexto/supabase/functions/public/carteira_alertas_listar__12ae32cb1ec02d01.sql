CREATE OR REPLACE FUNCTION public.carteira_alertas_listar()
 RETURNS TABLE(tipo text, customer_id uuid, company_id uuid, empresa text, vendedor_id integer, vendedor_nome text, dias integer, marco integer, data_referencia date, rodizio_trava text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_gestor boolean := public.fn_eh_gestor_ou_admin();
  v_ids uuid[];
  v_aviso_dias int;
  v_desde date;
  v_trava text := public.fn_rodizio_trava_motivo(true);
BEGIN
  IF auth.uid() IS NULL OR (v_vendedor IS NULL AND NOT v_gestor) THEN
    RETURN;
  END IF;

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS'), '')::int, 7),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE'), '')::date, CURRENT_DATE)
    INTO v_aviso_dias, v_desde
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS', 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE');
  v_aviso_dias := COALESCE(v_aviso_dias, 7);
  v_desde := COALESCE(v_desde, CURRENT_DATE);

  SELECT array_agg(s.customer_id) INTO v_ids
  FROM public.customer_rotation_state s
  JOIN public.customers c ON c.id = s.customer_id
  WHERE c.vendedor_id IS NOT NULL AND c.deleted_at IS NULL
    AND (v_gestor OR c.vendedor_id = v_vendedor)
    AND s.proxima_rotacao_closer <= CURRENT_DATE + 90;

  RETURN QUERY
  (SELECT 'SAIDA'::text, x.customer_id, x.company_id, coalesce(co.nome_fantasia, co.nome_crm), x.vendedor_id, u.name, x.dias_para_sair,
          CASE WHEN x.dias_para_sair <= 15 THEN 15 WHEN x.dias_para_sair <= 30 THEN 30
               WHEN x.dias_para_sair <= 60 THEN 60 ELSE 90 END,
          x.saida_em, x.rodizio_trava
   FROM public.fn_carteira_situacao(COALESCE(v_ids, '{}'::uuid[])) x
   LEFT JOIN public.companies co ON co.id = x.company_id
   LEFT JOIN public.users u ON u.id = x.vendedor_id
   WHERE x.saida_tipo = 'RODIZIO' AND x.dias_para_sair <= 90
   ORDER BY x.dias_para_sair, coalesce(co.nome_fantasia, co.nome_crm)
   LIMIT 500)
  UNION ALL
  (SELECT 'PRIMEIRO_CONTATO'::text, c.id, c.company_id, coalesce(co.nome_fantasia, co.nome_crm), c.vendedor_id, u.name,
          CURRENT_DATE - h.data_inicio, v_aviso_dias, h.data_inicio, v_trava
   FROM public.customer_ownership_history h
   JOIN public.customers c ON c.id = h.customer_id AND c.vendedor_id = h.vendedor_id
   LEFT JOIN public.companies co ON co.id = c.company_id
   LEFT JOIN public.users u ON u.id = c.vendedor_id
   WHERE h.data_fim IS NULL AND c.deleted_at IS NULL
     AND (v_gestor OR c.vendedor_id = v_vendedor)
     AND (h.motivo_entrada = 'RODIZIO' OR h.execucao_id IS NOT NULL)
     AND h.data_inicio >= v_desde
     AND CURRENT_DATE - h.data_inicio >= v_aviso_dias
     AND NOT public.fn_carteira_teve_contato(c.company_id, c.vendedor_id, h.data_inicio)
   ORDER BY h.data_inicio
   LIMIT 500);
END;
$function$
