CREATE OR REPLACE FUNCTION public.form_submissions_touchpoint_contact()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NEW.contact_id IS NOT NULL THEN
    UPDATE public.attribution_touchpoints
       SET contact_id = NEW.contact_id
     WHERE source = 'form_submission'
       AND contact_id IS NULL
       AND user_id = NEW.user_id
       AND metadata->>'submission_id' = NEW.id::text;
  END IF;
  RETURN NULL;
END;
$function$
