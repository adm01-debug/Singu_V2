CREATE OR REPLACE FUNCTION public.form_submissions_link_contact()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _name TEXT := COALESCE(NEW.data->>'name', NEW.data->>'nome', NEW.data->>'full_name');
  _email TEXT := COALESCE(NEW.data->>'email', NEW.data->>'e-mail');
  _phone TEXT := COALESCE(NEW.data->>'phone', NEW.data->>'telefone', NEW.data->>'whatsapp');
  _contact_id UUID;
BEGIN
  IF NEW.contact_id IS NULL THEN
    _contact_id := public.upsert_contact_from_capture(NEW.user_id, _name, _email, _phone, 'formulario', NEW.data);
    IF _contact_id IS NOT NULL THEN
      NEW.contact_id := _contact_id;
    END IF;
  END IF;
  RETURN NEW;
END;
$function$
