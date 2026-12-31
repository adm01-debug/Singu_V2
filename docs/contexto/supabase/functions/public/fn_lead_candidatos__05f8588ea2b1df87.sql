CREATE OR REPLACE FUNCTION public.fn_lead_candidatos(p_email text, p_tel text, p_pendentes boolean)
 RETURNS TABLE(contato uuid, por_email boolean, por_tel boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH achados AS (
    SELECT m.contact_id, true AS e, false AS t, false AS exato FROM public.contact_emails m WHERE lower(m.email::text) = p_email
    UNION ALL
    SELECT t.contact_id, false, true, t.numero_normalizado IN (p_tel, '55' || p_tel) FROM public.contact_phones t
     WHERE t.numero_normalizado IN (p_tel, '55' || p_tel)
        OR public.whatsapp_phone_key(t.numero_normalizado::text) = public.whatsapp_phone_key(p_tel)
  ), vivos AS (
    SELECT v.id, a.e, a.t, a.exato FROM achados a JOIN public.contacts c ON c.id = a.contact_id
      LEFT JOIN public.contacts f ON c.deleted_at IS NOT NULL AND f.id = c.duplicate_of AND f.deleted_at IS NULL
      JOIN public.contacts v ON v.id = CASE WHEN c.deleted_at IS NULL THEN c.id ELSE f.id END
     WHERE ('cadastro_pendente' = ANY (coalesce(v.tags, '{}'))) = p_pendentes
  )
  -- número igual vence; sem ele, vale o mesmo número com ou sem o nono dígito
  SELECT v.id, bool_or(v.e), bool_or(v.t) FROM vivos v
   WHERE v.e OR v.exato OR NOT EXISTS (SELECT 1 FROM vivos x WHERE x.exato)
   GROUP BY v.id
$function$
