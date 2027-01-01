CREATE OR REPLACE FUNCTION public.contato_pendente_parecidos(p_contact_id uuid)
 RETURNS TABLE(contact_id uuid, nome text, empresa text, vendedor text, por text[])
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  RETURN QUERY
  WITH p AS (
    SELECT c.id, public.fn_nome_chave(concat_ws(' ', c.first_name, c.last_name)) AS chave, c.last_name FROM public.contacts c
     WHERE c.id = p_contact_id AND c.deleted_at IS NULL AND 'cadastro_pendente' = ANY (coalesce(c.tags, '{}'))
  ), achados AS (
    SELECT x.contato AS id, 'e-mail'::text AS motivo
      FROM p JOIN public.contact_emails m ON m.contact_id = p.id CROSS JOIN LATERAL public.fn_lead_candidatos(lower(m.email::text), NULL, false) x
    UNION
    SELECT x.contato, 'telefone'
      FROM p JOIN public.contact_phones t ON t.contact_id = p.id CROSS JOIN LATERAL public.fn_lead_candidatos(NULL, regexp_replace(t.numero_normalizado, '^55(\d{10,11})$', '\1'), false) x
    UNION
    -- só o primeiro nome não diz quem é
    SELECT c.id, 'nome' FROM p JOIN public.contacts c ON public.fn_nome_chave(concat_ws(' ', c.first_name, c.last_name)) = p.chave
     WHERE nullif(btrim(p.last_name), '') IS NOT NULL AND c.deleted_at IS NULL AND NOT 'cadastro_pendente' = ANY (coalesce(c.tags, '{}'))
  )
  SELECT c.id, coalesce(nullif(btrim(concat_ws(' ', c.first_name, c.last_name)), ''), 'Contato sem nome'), coalesce(e.nome_crm, e.nome_fantasia)::text,
         (SELECT u.name FROM public.customers cu JOIN public.users u ON u.id = cu.vendedor_id WHERE cu.company_id = c.company_id AND cu.deleted_at IS NULL),
         array_agg(DISTINCT a.motivo ORDER BY a.motivo)
    FROM achados a JOIN public.contacts c ON c.id = a.id LEFT JOIN public.companies e ON e.id = c.company_id
   GROUP BY c.id, e.id ORDER BY count(DISTINCT a.motivo) DESC, bool_or(a.motivo <> 'nome') DESC, 2 LIMIT 10;
END;
$function$
