CREATE OR REPLACE FUNCTION public.get_company_notes(p_company_id uuid, p_limit integer DEFAULT 20)
 RETURNS TABLE(id uuid, nota text, vendedor_nome text, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT
    qn.id,
    qn.content::text AS nota,
    COALESCE(pr.full_name, pr.email)::text AS vendedor_nome,
    qn.created_at
  FROM quick_notes qn
  LEFT JOIN profiles pr ON pr.id = qn.user_id
  WHERE qn.company_id = p_company_id
    AND COALESCE(qn.is_archived, false) = false
  ORDER BY COALESCE(qn.is_pinned, false) DESC, qn.created_at DESC
  LIMIT p_limit;
$function$
