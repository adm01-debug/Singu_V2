CREATE OR REPLACE FUNCTION public.fn_lead_ultima_acao(p_lead_id uuid)
 RETURNS timestamp with time zone
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT greatest(e.distribuido_em, e.ultima_acao_em, (
    SELECT max(i.data_interacao) FROM public.interactions i
     WHERE i.contact_id = l.contact_id AND i.data_interacao BETWEEN e.distribuido_em AND now()
       AND i.type <> 'system' AND coalesce(i.source_system, '') !~ '(_derived$|^crm_events$|^email_system$)'
       AND (i.direction = 'outbound' OR (i.type IN ('call', 'meeting') AND coalesce(i.metadata->>'desfecho', 'completed') = 'completed'))))
    FROM public.lead_entradas e JOIN public.leads l ON l.id = e.lead_id WHERE e.lead_id = p_lead_id
$function$
