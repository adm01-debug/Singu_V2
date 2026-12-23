CREATE OR REPLACE FUNCTION public.trg_rfm_analysis_consolida()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  PERFORM public.recalcular_rfm_metrics(NEW.user_id, 'monthly');
  RETURN NEW;
END;
$function$
