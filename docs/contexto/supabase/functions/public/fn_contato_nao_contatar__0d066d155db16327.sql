CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar(p_contact_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.contato_nao_contatar n WHERE n.situacao IN ('valendo', 'a_confirmar') AND n.contact_id IN (
      SELECT p_contact_id
      UNION ALL SELECT o.contact_id FROM public.contact_phones m JOIN public.contact_phones o
        ON public.whatsapp_phone_key(o.numero_normalizado::text) = public.whatsapp_phone_key(m.numero_normalizado::text) WHERE m.contact_id = p_contact_id
      UNION ALL SELECT o.contact_id FROM public.contact_emails m JOIN public.contact_emails o ON lower(o.email::text) = lower(m.email::text) WHERE m.contact_id = p_contact_id))
$function$
