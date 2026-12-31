CREATE OR REPLACE FUNCTION public.landing_page_submissions_touchpoint()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  INSERT INTO public.attribution_touchpoints (
    user_id, contact_id, touchpoint_type, source, medium, campaign, page_url, metadata
  ) VALUES (
    NEW.user_id,
    COALESCE(NEW.contact_id, (
      SELECT s.contact_id FROM public.landing_page_submissions s WHERE s.id = NEW.id
    )),
    'referral',
    COALESCE(NULLIF(btrim(NEW.utm_source), ''), 'landing_page'),
    NEW.utm_medium,
    NEW.utm_campaign,
    'landing_page:' || NEW.landing_page_id::text,
    jsonb_build_object(
      'landing_page_id', NEW.landing_page_id,
      'submission_id', NEW.id,
      'email', NEW.email,
      'phone', NEW.phone
    )
  );
  RETURN NULL;
END;
$function$
