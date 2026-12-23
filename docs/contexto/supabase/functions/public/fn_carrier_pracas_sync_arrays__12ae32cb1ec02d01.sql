CREATE OR REPLACE FUNCTION public.fn_carrier_pracas_sync_arrays()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_carrier_id uuid := COALESCE(NEW.carrier_id, OLD.carrier_id);
BEGIN
  UPDATE public.carriers ca
     SET cidades_atendidas = COALESCE((
           SELECT array_agg((btrim(p.cidade) || '/' || p.uf) ORDER BY btrim(p.cidade), p.uf)
             FROM public.carrier_pracas p
            WHERE p.carrier_id = v_carrier_id
              AND p.atendida
         ), '{}'::text[]),
         estados_atendidos = COALESCE((
           SELECT array_agg(DISTINCT p.uf ORDER BY p.uf)
             FROM public.carrier_pracas p
            WHERE p.carrier_id = v_carrier_id
              AND p.atendida
         ), '{}'::text[])
   WHERE ca.id = v_carrier_id;
  RETURN NULL;
END;
$function$
