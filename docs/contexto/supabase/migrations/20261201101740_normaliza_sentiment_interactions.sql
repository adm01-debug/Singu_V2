CREATE OR REPLACE FUNCTION public.singu_interactions_compat_sync()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  -- Job único: NORMALIZAR type para vocabulário do CHECK constraint
  -- Valores válidos: whatsapp, call, email, meeting, note, social, system, commercial, sdr_alert
  -- O sync_interaction_fields do CRM fará type↔channel depois
  IF NEW.type IS NOT NULL THEN
    NEW.type := CASE
      WHEN NEW.type = ANY(ARRAY['whatsapp','call','email','meeting','note','social','system','commercial','sdr_alert']) THEN NEW.type
      WHEN NEW.type ILIKE '%whats%' OR NEW.type = 'wa' THEN 'whatsapp'
      WHEN NEW.type ILIKE '%email%' OR NEW.type ILIKE '%e-mail%' OR NEW.type = 'mail' THEN 'email'
      WHEN NEW.type ILIKE '%call%' OR NEW.type ILIKE '%liga%' OR NEW.type ILIKE '%phone%' OR NEW.type ILIKE '%telefone%' THEN 'call'
      WHEN NEW.type ILIKE '%meet%' OR NEW.type ILIKE '%reun%' THEN 'meeting'
      WHEN NEW.type ILIKE '%note%' OR NEW.type ILIKE '%nota%' OR NEW.type ILIKE '%obs%' THEN 'note'
      WHEN NEW.type ILIKE '%social%' OR NEW.type ILIKE '%insta%' OR NEW.type ILIKE '%linkedin%' OR NEW.type ILIKE '%facebook%' THEN 'social'
      WHEN NEW.type ILIKE '%sdr%' OR NEW.type ILIKE '%alert%' THEN 'sdr_alert'
      WHEN NEW.type ILIKE '%commerc%' OR NEW.type ILIKE '%comerc%' THEN 'commercial'
      WHEN NEW.type ILIKE '%system%' OR NEW.type ILIKE '%sistema%' THEN 'system'
      ELSE 'note'
    END;
  END IF;

  -- NORMALIZAR sentiment para o contrato do app: positive | neutral | negative.
  -- Valor irreconhecivel vira NULL em vez de um sentimento inventado; a UI ja trata
  -- NULL como neutro na exibicao (ex.: ContactInteractionsTab.tsx:259).
  IF NEW.sentiment IS NOT NULL THEN
    NEW.sentiment := CASE
      WHEN NEW.sentiment = ANY(ARRAY['positive','neutral','negative']) THEN NEW.sentiment
      WHEN NEW.sentiment ILIKE '%positiv%' THEN 'positive'
      WHEN NEW.sentiment ILIKE '%negativ%' THEN 'negative'
      WHEN NEW.sentiment ILIKE '%neutr%' THEN 'neutral'
      ELSE NULL
    END;
  END IF;

  -- direction default: se NULL, setar outbound
  -- (sync_interaction_fields vai popular initiated_by depois)
  IF NEW.direction IS NULL THEN
    NEW.direction := 'outbound';
  END IF;

  RETURN NEW;
END;
$$;

UPDATE public.interactions
   SET sentiment = CASE
         WHEN sentiment ILIKE '%positiv%' THEN 'positive'
         WHEN sentiment ILIKE '%negativ%' THEN 'negative'
         WHEN sentiment ILIKE '%neutr%' THEN 'neutral'
         ELSE NULL
       END
 WHERE sentiment IS NOT NULL
   AND sentiment <> ALL (ARRAY['positive','neutral','negative']);

UPDATE public.automation_rules
   SET trigger_config = jsonb_set(trigger_config, '{sentiment}', '"negative"')
 WHERE trigger_config->>'sentiment' IS NOT NULL
   AND trigger_config->>'sentiment' <> ALL (ARRAY['positive','neutral','negative'])
   AND trigger_config->>'sentiment' ILIKE '%negativ%';

UPDATE public.automation_rules
   SET trigger_config = jsonb_set(trigger_config, '{sentiment}', '"positive"')
 WHERE trigger_config->>'sentiment' IS NOT NULL
   AND trigger_config->>'sentiment' <> ALL (ARRAY['positive','neutral','negative'])
   AND trigger_config->>'sentiment' ILIKE '%positiv%';

UPDATE public.automation_rules
   SET trigger_config = jsonb_set(trigger_config, '{sentiment}', '"neutral"')
 WHERE trigger_config->>'sentiment' IS NOT NULL
   AND trigger_config->>'sentiment' <> ALL (ARRAY['positive','neutral','negative'])
   AND trigger_config->>'sentiment' ILIKE '%neutr%';
