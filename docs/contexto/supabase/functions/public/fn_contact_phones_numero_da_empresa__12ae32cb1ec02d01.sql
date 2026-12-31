CREATE OR REPLACE FUNCTION public.fn_contact_phones_numero_da_empresa()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_antes boolean := TG_OP = 'UPDATE' AND OLD.numero_da_empresa;
BEGIN
  IF NEW.phone_type::text IN ('celular_pessoal', 'invalido')
     OR (v_antes AND NEW.numero_normalizado IS DISTINCT FROM OLD.numero_normalizado)
     OR (NOT v_antes AND auth.uid() IS NULL) THEN
    NEW.numero_da_empresa := false;
  END IF;
  IF NOT coalesce(NEW.numero_da_empresa, false) THEN
    NEW.numero_da_empresa := false; NEW.numero_da_empresa_em := NULL; NEW.numero_da_empresa_por := NULL;
  ELSIF v_antes THEN
    NEW.numero_da_empresa_em := OLD.numero_da_empresa_em; NEW.numero_da_empresa_por := OLD.numero_da_empresa_por;
  ELSE
    NEW.numero_da_empresa_em := now(); NEW.numero_da_empresa_por := auth.uid();
  END IF;
  RETURN NEW;
END;
$function$
