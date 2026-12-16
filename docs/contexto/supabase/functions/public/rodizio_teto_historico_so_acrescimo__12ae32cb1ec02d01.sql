CREATE OR REPLACE FUNCTION public.rodizio_teto_historico_so_acrescimo()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  RAISE EXCEPTION 'rodizio_teto_historico e append-only: % nao permitido', TG_OP
    USING ERRCODE = 'restrict_violation';
END;
$function$
