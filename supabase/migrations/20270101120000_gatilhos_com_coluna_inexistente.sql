-- Dois gatilhos ligados que citavam coluna inexistente (provado com inserção em banco igual ao de produção, 27/12/2026).
--
-- 1. sequence_event_to_intent_signal: abertura, clique e resposta de e-mail de sequência deviam virar sinal de interesse.
--    Gravava em intent_signals.source e metadata, que não existem, e o EXCEPTION engolia o erro: o evento entrava e o
--    sinal nunca aparecia. Passa a usar signal_source e signal_value. A regra de signal_type também não aceitava
--    email_reply nem sequence_completed, que a função e as regras de pontuação já usam.
-- 2. trg_sync_novelty_to_product: marcava products.is_new, coluna que o Singu não tem; por isso nenhuma novidade de
--    produto podia ser gravada. A tela Novidades lê a própria product_novelties, então o gatilho sai. A função fica.
--
-- Não corrige sync_nlp_to_contact: a verificação estática a acusa, mas ela funciona nas duas tabelas em que está ligada.

ALTER TABLE public.intent_signals DROP CONSTRAINT IF EXISTS intent_signals_signal_type_check;
ALTER TABLE public.intent_signals ADD CONSTRAINT intent_signals_signal_type_check CHECK (signal_type = ANY (ARRAY[
  'page_view', 'email_open', 'email_click', 'email_reply', 'sequence_completed', 'form_submit', 'content_download',
  'pricing_view', 'demo_request', 'social_engagement', 'search_query', 'competitor_mention']));

CREATE OR REPLACE FUNCTION public.sequence_event_to_intent_signal()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _signal_type TEXT;
  _weight integer := 1;
  _contact_id UUID;
  _user_id UUID;
BEGIN
  -- Map event_type to signal_type
  _signal_type := CASE NEW.event_type
    WHEN 'open' THEN 'email_open'
    WHEN 'opened' THEN 'email_open'
    WHEN 'click' THEN 'email_click'
    WHEN 'clicked' THEN 'email_click'
    WHEN 'reply' THEN 'email_reply'
    WHEN 'replied' THEN 'email_reply'
    WHEN 'completed' THEN 'sequence_completed'
    ELSE NULL
  END;

  IF _signal_type IS NULL THEN
    RETURN NEW;
  END IF;

  _weight := CASE _signal_type
    WHEN 'email_reply' THEN 3
    WHEN 'email_click' THEN 2
    WHEN 'sequence_completed' THEN 2
    ELSE 1
  END;

  -- Resolve contact + user via enrollment
  SELECT e.contact_id, e.user_id INTO _contact_id, _user_id
  FROM public.sequence_enrollments e
  WHERE e.id = NEW.enrollment_id
  LIMIT 1;

  IF _contact_id IS NULL OR _user_id IS NULL THEN
    RETURN NEW;
  END IF;

  INSERT INTO public.intent_signals (user_id, contact_id, signal_type, signal_source, weight, occurred_at, signal_value)
  VALUES (_user_id, _contact_id, _signal_type, 'sequence', _weight, COALESCE(NEW.created_at, now()),
          jsonb_build_object('enrollment_id', NEW.enrollment_id, 'event_type', NEW.event_type, 'sequence_event_id', NEW.id));

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  -- Nunca quebra a inserção do evento original, mas avisa: calado, este erro ficou meses sem ninguém ver.
  RAISE WARNING 'sequence_event_to_intent_signal: evento % sem sinal de interesse: % %', NEW.id, SQLSTATE, SQLERRM;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_sync_novelty_to_product ON public.product_novelties;
COMMENT ON FUNCTION public.fn_sync_novelty_to_product() IS
  'Sem uso desde 27/12/2026: products.is_new não existe no Singu. A novidade vale pela própria product_novelties.';

-- DOWN MIGRATION (os sinais email_reply e sequence_completed já gravados impedem a regra antiga: tratar antes)
-- ALTER TABLE public.intent_signals DROP CONSTRAINT IF EXISTS intent_signals_signal_type_check;
-- ALTER TABLE public.intent_signals ADD CONSTRAINT intent_signals_signal_type_check CHECK (signal_type = ANY (ARRAY[
--   'page_view', 'email_open', 'email_click', 'form_submit', 'content_download', 'pricing_view', 'demo_request', 'social_engagement', 'search_query', 'competitor_mention']));
-- CREATE TRIGGER trg_sync_novelty_to_product AFTER INSERT OR DELETE OR UPDATE ON public.product_novelties
--   FOR EACH ROW EXECUTE FUNCTION public.fn_sync_novelty_to_product();
-- COMMENT ON FUNCTION public.fn_sync_novelty_to_product() IS NULL;
-- CREATE OR REPLACE FUNCTION public.sequence_event_to_intent_signal()
--  RETURNS trigger
--  LANGUAGE plpgsql
--  SECURITY DEFINER
--  SET search_path TO 'public', 'pg_temp'
-- AS $function$
-- DECLARE
--   _signal_type TEXT;
--   _weight NUMERIC := 1;
--   _contact_id UUID;
--   _user_id UUID;
-- BEGIN
--   -- Map event_type to signal_type
--   _signal_type := CASE NEW.event_type
--     WHEN 'open' THEN 'email_open'
--     WHEN 'opened' THEN 'email_open'
--     WHEN 'click' THEN 'email_click'
--     WHEN 'clicked' THEN 'email_click'
--     WHEN 'reply' THEN 'email_reply'
--     WHEN 'replied' THEN 'email_reply'
--     WHEN 'completed' THEN 'sequence_completed'
--     ELSE NULL
--   END;
--
--   IF _signal_type IS NULL THEN
--     RETURN NEW;
--   END IF;
--
--   _weight := CASE _signal_type
--     WHEN 'email_reply' THEN 3
--     WHEN 'email_click' THEN 2
--     WHEN 'sequence_completed' THEN 2
--     ELSE 1
--   END;
--
--   -- Resolve contact + user via enrollment
--   SELECT e.contact_id, e.user_id INTO _contact_id, _user_id
--   FROM public.sequence_enrollments e
--   WHERE e.id = NEW.enrollment_id
--   LIMIT 1;
--
--   IF _contact_id IS NULL OR _user_id IS NULL THEN
--     RETURN NEW;
--   END IF;
--
--   INSERT INTO public.intent_signals (user_id, contact_id, signal_type, source, weight, occurred_at, metadata)
--   VALUES (_user_id, _contact_id, _signal_type, 'sequence', _weight, COALESCE(NEW.created_at, now()),
--           jsonb_build_object('enrollment_id', NEW.enrollment_id, 'event_type', NEW.event_type, 'sequence_event_id', NEW.id));
--
--   RETURN NEW;
-- EXCEPTION WHEN OTHERS THEN
--   -- Fail-safe: nunca quebrar a inserção do evento original
--   RETURN NEW;
-- END;
-- $function$;
