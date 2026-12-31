CREATE OR REPLACE FUNCTION public.fn_lead_avisar(p_lead_id uuid, p_para uuid[], p_titulo text, p_texto text)
 RETURNS void
 LANGUAGE sql
 SET search_path TO 'public', 'pg_temp'
AS $function$
  INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id, action_url)
  SELECT DISTINCT u, p_titulo, p_texto, 'action_required', 'lead', p_lead_id,
         '/leads' || CASE WHEN e.na_fila_desde IS NOT NULL THEN '?fila=1' ELSE '' END
    FROM unnest(p_para) u, public.lead_entradas e WHERE u IS NOT NULL AND e.lead_id = p_lead_id
$function$
