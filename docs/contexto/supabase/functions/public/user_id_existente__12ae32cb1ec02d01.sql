CREATE OR REPLACE FUNCTION public.user_id_existente()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_id uuid := NEW.user_id;
BEGIN
  IF v_id IS NULL THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND v_id IS NOT DISTINCT FROM OLD.user_id THEN
    RETURN NEW;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = v_id) THEN
    RAISE EXCEPTION 'user_id % nao corresponde a uma conta existente', v_id
      USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END $function$
