-- MARK-063: pontos de contato de landing page nunca eram gravados.
-- form_submissions e lead_magnet_downloads ja geram touchpoint; a submissao de
-- landing page so criava o contato. Este trigger fecha a lacuna seguindo o molde
-- de form_submissions_touchpoint_contact (FLX-04): grava o touchpoint e, quando o
-- contato resolve na mesma transacao, ja aponta para ele. O contato vem de
-- NEW.contact_id ou, quando gravado por outro trigger BEFORE INSERT, da propria
-- linha ja persistida.

CREATE OR REPLACE FUNCTION public.landing_page_submissions_touchpoint()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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
$$;

REVOKE ALL ON FUNCTION public.landing_page_submissions_touchpoint() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_landing_page_submissions_touchpoint ON public.landing_page_submissions;
CREATE TRIGGER trg_landing_page_submissions_touchpoint
  AFTER INSERT ON public.landing_page_submissions
  FOR EACH ROW EXECUTE FUNCTION public.landing_page_submissions_touchpoint();
