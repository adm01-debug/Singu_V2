CREATE OR REPLACE FUNCTION public.get_upsell_candidates(p_days integer DEFAULT 90)
 RETURNS TABLE(company_id uuid, name text, last_deal_value numeric, suggested_value numeric)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  WITH ultima_compra AS (
    SELECT d.company_id, MAX(d.closed_at) AS fechada_em
    FROM deals d
    WHERE d.status = 'ganho'
      AND d.closed_at IS NOT NULL
    GROUP BY d.company_id
  )
  SELECT
    c.id,
    COALESCE(c.nome_fantasia, c.nome_crm)::text,
    (SELECT d.valor FROM deals d
      WHERE d.company_id = c.id AND d.status = 'ganho'
      ORDER BY d.closed_at DESC LIMIT 1),
    ROUND(
      (SELECT d.valor FROM deals d
        WHERE d.company_id = c.id AND d.status = 'ganho'
        ORDER BY d.closed_at DESC LIMIT 1) * 1.3, 2)
  FROM companies c
  JOIN ultima_compra u ON u.company_id = c.id
  WHERE c.is_customer = true
    AND c.deleted_at IS NULL
    AND u.fechada_em <= now() - make_interval(days => GREATEST(COALESCE(p_days, 90), 0))
  ORDER BY 3 DESC NULLS LAST
  LIMIT 50;
$function$
