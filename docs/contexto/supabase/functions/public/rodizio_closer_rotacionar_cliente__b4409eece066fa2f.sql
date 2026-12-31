CREATE OR REPLACE FUNCTION public.rodizio_closer_rotacionar_cliente(p_customer_id uuid, p_execucao_id uuid DEFAULT NULL::uuid, p_motivo_entrada text DEFAULT 'RODIZIO'::text)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT public.rodizio_closer_rotacionar_cliente(p_customer_id, p_execucao_id, p_motivo_entrada, '{}'::integer[]);
$function$
