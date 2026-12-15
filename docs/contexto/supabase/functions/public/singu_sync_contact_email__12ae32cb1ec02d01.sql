CREATE OR REPLACE FUNCTION public.singu_sync_contact_email()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_contact_id uuid;
  v_primary_email text;
  v_carga_antes text;
BEGIN
  v_contact_id := COALESCE(NEW.contact_id, OLD.contact_id);
  v_carga_antes := current_setting('app.bulk_import_mode', true);

  SELECT email INTO v_primary_email
  FROM public.contact_emails
  WHERE contact_id = v_contact_id AND email IS NOT NULL
  ORDER BY is_primary DESC, is_verified DESC, created_at DESC
  LIMIT 1;

  PERFORM set_config('app.bulk_import_mode', 'true', true);

  UPDATE public.contacts
  SET email = v_primary_email
  WHERE id = v_contact_id AND COALESCE(email,'') IS DISTINCT FROM COALESCE(v_primary_email,'');

  PERFORM set_config('app.bulk_import_mode', COALESCE(v_carga_antes, 'false'), true);

  RETURN COALESCE(NEW, OLD);
END;
$function$
