CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar_carimbo()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  NEW.decidido_por := auth.uid();
  NEW.decidido_em := now();
  RETURN NEW;
END;
$function$
