CREATE OR REPLACE FUNCTION public.seed_playbook_defaults_on_profile()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  BEGIN
    PERFORM public.seed_playbook_defaults(NEW.id);
  EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'seed_playbook_defaults falhou para %: %', NEW.id, SQLERRM;
  END;
  RETURN NEW;
END;
$function$
