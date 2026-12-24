CREATE OR REPLACE FUNCTION public.singu_sync_contact_phone()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_contact_id uuid;
  v_primary_phone text;
  v_primary_whatsapp text;
  v_carga_antes text;
BEGIN
  v_contact_id := COALESCE(NEW.contact_id, OLD.contact_id);
  v_carga_antes := current_setting('app.bulk_import_mode', true);

  SELECT numero INTO v_primary_phone
  FROM public.contact_phones
  WHERE contact_id = v_contact_id AND numero IS NOT NULL
  ORDER BY is_primary DESC, is_verified DESC, created_at DESC
  LIMIT 1;

  SELECT numero INTO v_primary_whatsapp
  FROM public.contact_phones
  WHERE contact_id = v_contact_id AND numero IS NOT NULL AND is_whatsapp = true
  ORDER BY is_primary DESC, created_at DESC
  LIMIT 1;

  -- Espelhamento interno: cala o produtor do barramento (ver cabecalho).
  PERFORM set_config('app.bulk_import_mode', 'true', true);

  UPDATE public.contacts
  SET
    phone = v_primary_phone,
    whatsapp = v_primary_whatsapp
  WHERE id = v_contact_id
    AND (COALESCE(phone,'') IS DISTINCT FROM COALESCE(v_primary_phone,'')
         OR COALESCE(whatsapp,'') IS DISTINCT FROM COALESCE(v_primary_whatsapp,''));

  PERFORM set_config('app.bulk_import_mode', COALESCE(v_carga_antes, 'false'), true);

  RETURN COALESCE(NEW, OLD);
END;
$function$
