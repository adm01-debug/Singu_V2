CREATE OR REPLACE FUNCTION public.landing_page_submissions_link_contact()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _contact_id UUID;
BEGIN
  IF NEW.contact_id IS NULL THEN
    _contact_id := public.upsert_contact_from_capture(
      NEW.user_id,
      COALESCE(NEW.name, NEW.data->>'name', NEW.data->>'nome'),
      COALESCE(NEW.email, NEW.data->>'email'),
      COALESCE(NEW.phone, NEW.data->>'phone', NEW.data->>'telefone', NEW.data->>'whatsapp'),
      'landing_page',
      NEW.data
    );
    IF _contact_id IS NOT NULL THEN
      NEW.contact_id := _contact_id;
    END IF;
  END IF;

  UPDATE public.landing_pages
     SET submission_count = submission_count + 1
   WHERE id = NEW.landing_page_id;

  RETURN NEW;
END;
$function$
