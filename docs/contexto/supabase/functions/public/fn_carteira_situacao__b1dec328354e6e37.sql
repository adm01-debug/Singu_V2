CREATE OR REPLACE FUNCTION public.fn_carteira_situacao(p_customer_ids uuid[])
 RETURNS TABLE(customer_id uuid, company_id uuid, vendedor_id integer, situacao text, ultima_compra date, dias_sem_compra integer, na_carteira_desde date, dias_na_carteira integer, protegida boolean, protecao_expira_em date, saida_em date, dias_para_sair integer, saida_tipo text, rodizio_trava text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_tem_compras boolean := EXISTS (SELECT 1 FROM public.customer_purchases);
  v_trava text := public.fn_rodizio_trava_motivo(true);
  v_dias_ativo int;
  v_meses_nova int;
BEGIN
  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO'), '')::int, 180),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MESES_EMPRESA_NOVA'), '')::int, 6)
    INTO v_dias_ativo, v_meses_nova
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_DIAS_PROTECAO_POS_PEDIDO', 'RODIZIO_MESES_EMPRESA_NOVA');
  v_dias_ativo := COALESCE(v_dias_ativo, 180);
  v_meses_nova := COALESCE(v_meses_nova, 6);

  RETURN QUERY
  WITH base AS (
    SELECT c.id, c.company_id, c.vendedor_id, c.origem_cadastro, c.cadastro_vendedor_em, c.data_entrada_carteira,
           (SELECT max(cp.data_pedido) FROM public.customer_purchases cp WHERE cp.customer_id = c.id) AS ultima,
           (SELECT max(h.data_inicio) FROM public.customer_ownership_history h
             WHERE h.customer_id = c.id AND h.data_fim IS NULL AND h.vendedor_id = c.vendedor_id) AS posse_desde,
           p.expira_em AS prot_expira,
           s.proxima_rotacao_closer, s.segmento,
           co.ic_reprovada_em,
           EXISTS (SELECT 1 FROM public.validacoes_ic v WHERE v.customer_id = c.id AND v.status = 'APROVADA') AS ic_aprovada
    FROM public.customers c
    LEFT JOIN public.carteira_protecoes p ON p.customer_id = c.id AND p.encerrada_em IS NULL
    LEFT JOIN public.customer_rotation_state s ON s.customer_id = c.id
    LEFT JOIN public.companies co ON co.id = c.company_id
    WHERE c.id = ANY (p_customer_ids) AND c.deleted_at IS NULL
  ), sit AS (
    SELECT b.*,
      CASE
        WHEN NOT v_tem_compras THEN 'SEM_DADOS_COMPRA'
        WHEN b.ultima IS NULL THEN 'PROSPECT'
        WHEN CURRENT_DATE - b.ultima < v_dias_ativo THEN 'ATIVO'
        ELSE 'EX_CLIENTE'
      END AS sit,
      COALESCE(b.posse_desde, b.data_entrada_carteira) AS desde
    FROM base b
  ), saida AS (
    SELECT x.*,
      CASE
        WHEN x.vendedor_id IS NULL OR x.prot_expira IS NOT NULL OR x.ic_reprovada_em IS NOT NULL
          OR x.sit = 'ATIVO' THEN NULL
        WHEN x.origem_cadastro = 'CADASTRO_VENDEDOR' AND x.ultima IS NULL AND NOT x.ic_aprovada
          THEN 'VALIDACAO_IC'
        WHEN x.proxima_rotacao_closer IS NOT NULL
          AND COALESCE(x.segmento, 'NAO_ATIVADO') IN ('NAO_ATIVADO', 'INATIVO') THEN 'RODIZIO'
        ELSE NULL
      END AS tipo_saida
    FROM sit x
  )
  SELECT z.id, z.company_id, z.vendedor_id, z.sit, z.ultima,
         CASE WHEN z.ultima IS NULL THEN NULL ELSE CURRENT_DATE - z.ultima END,
         z.desde,
         CASE WHEN z.desde IS NULL THEN NULL ELSE CURRENT_DATE - z.desde END,
         z.prot_expira IS NOT NULL, z.prot_expira,
         CASE z.tipo_saida
           WHEN 'VALIDACAO_IC' THEN (z.cadastro_vendedor_em + make_interval(months => v_meses_nova))::date
           WHEN 'RODIZIO' THEN z.proxima_rotacao_closer
         END,
         CASE z.tipo_saida
           WHEN 'VALIDACAO_IC' THEN (z.cadastro_vendedor_em + make_interval(months => v_meses_nova))::date - CURRENT_DATE
           WHEN 'RODIZIO' THEN z.proxima_rotacao_closer - CURRENT_DATE
         END,
         z.tipo_saida,
         CASE WHEN z.tipo_saida = 'RODIZIO' THEN v_trava END
  FROM saida z;
END;
$function$
