-- FLX-03: motor de gatilhos do nurturing.
--
-- nurturing_workflows aceitava trigger_type tag_added / stage_changed /
-- score_below / score_above, mas nada avaliava esses gatilhos: so a inscricao
-- manual funcionava. Agora um trigger em contacts inscreve o contato nos
-- workflows ativos do dono cujo gatilho casar.
--
-- Regras:
-- - manual nunca e avaliado (so inscricao manual).
-- - tag_added: trigger_config.tags (lista) ou .tag (texto); compara com as tags
--   que o contato passou a ter. Sem config, casa com qualquer tag nova.
-- - stage_changed: trigger_config.to_stage (ou .stage) opcional; sem config
--   casa com qualquer mudanca de estagio.
-- - score_below / score_above: trigger_config.threshold (ou .score). Sem
--   threshold o gatilho nao dispara, para nao inscrever a base inteira.
-- - Contato ja inscrito nao duplica: o ON CONFLICT da insercao e a guarda.

CREATE OR REPLACE FUNCTION public.enroll_contact_in_workflow_for(
  _user_id UUID,
  _workflow_id UUID,
  _contact_id UUID
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _id UUID;
  _inserted BOOLEAN := false;
BEGIN
  IF _user_id IS NULL OR _workflow_id IS NULL OR _contact_id IS NULL THEN
    RETURN NULL;
  END IF;

  INSERT INTO public.nurturing_executions (user_id, workflow_id, contact_id, status, next_action_at)
  VALUES (_user_id, _workflow_id, _contact_id, 'active', now())
  ON CONFLICT (workflow_id, contact_id) DO NOTHING
  RETURNING id INTO _id;

  IF _id IS NOT NULL THEN
    _inserted := true;
    UPDATE public.nurturing_workflows
       SET enrolled_count = enrolled_count + 1
     WHERE id = _workflow_id;
    RETURN _id;
  END IF;

  -- Ja existia: so reativa se estava parado (cancelado/falho). Ativo ou
  -- concluido nao recomeca para nao mandar o mesmo conteudo de novo.
  UPDATE public.nurturing_executions
     SET status = 'active', next_action_at = COALESCE(next_action_at, now())
   WHERE workflow_id = _workflow_id
     AND contact_id = _contact_id
     AND status IN ('cancelled', 'failed')
  RETURNING id INTO _id;

  RETURN _id;
END;
$$;

REVOKE ALL ON FUNCTION public.enroll_contact_in_workflow_for(UUID, UUID, UUID) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.enroll_contact_in_workflow_for(UUID, UUID, UUID) TO service_role;


CREATE OR REPLACE FUNCTION public.contacts_evaluate_nurturing_triggers()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _wf RECORD;
  _cfg JSONB;
  _tags TEXT[];
  _wanted TEXT[];
  _threshold NUMERIC;
  _wanted_stage TEXT;
  _tags_changed BOOLEAN;
  _stage_changed BOOLEAN;
  _score_changed BOOLEAN;
BEGIN
  IF TG_OP = 'INSERT' THEN
    _tags_changed := COALESCE(array_length(NEW.tags, 1), 0) > 0;
    _stage_changed := COALESCE(NEW.relationship_stage, 'unknown') <> 'unknown';
    _score_changed := COALESCE(NEW.relationship_score, 0) > 0;
  ELSE
    _tags_changed := COALESCE(NEW.tags, '{}'::text[]) <> COALESCE(OLD.tags, '{}'::text[]);
    _stage_changed := COALESCE(NEW.relationship_stage, '') <> COALESCE(OLD.relationship_stage, '');
    _score_changed := COALESCE(NEW.relationship_score, 0) <> COALESCE(OLD.relationship_score, 0);
  END IF;

  IF NOT _tags_changed AND NOT _stage_changed AND NOT _score_changed THEN
    RETURN NEW;
  END IF;

  _tags := COALESCE(NEW.tags, '{}'::text[]);

  FOR _wf IN
    SELECT id, trigger_type, COALESCE(trigger_config, '{}'::jsonb) AS cfg
      FROM public.nurturing_workflows
     WHERE user_id = NEW.user_id
       AND is_active = true
       AND trigger_type <> 'manual'
  LOOP
    _cfg := _wf.cfg;
    CONTINUE WHEN NOT (
      (_wf.trigger_type = 'tag_added' AND _tags_changed)
      OR (_wf.trigger_type = 'stage_changed' AND _stage_changed)
      OR (_wf.trigger_type IN ('score_below', 'score_above') AND _score_changed)
    );

    IF _wf.trigger_type = 'tag_added' THEN
      SELECT array_agg(btrim(lower(t))) INTO _wanted
        FROM jsonb_array_elements_text(
          CASE jsonb_typeof(_cfg->'tags')
            WHEN 'array' THEN _cfg->'tags'
            ELSE to_jsonb(ARRAY[COALESCE(_cfg->>'tag', _cfg->>'value')])
          END
        ) AS t
       WHERE btrim(t) <> '';
      IF _wanted IS NOT NULL AND array_length(_wanted, 1) > 0 THEN
        CONTINUE WHEN NOT EXISTS (
          SELECT 1 FROM unnest(_tags) AS t WHERE btrim(lower(t)) = ANY(_wanted)
        );
      END IF;

    ELSIF _wf.trigger_type = 'stage_changed' AND _stage_changed THEN
      _wanted_stage := COALESCE(_cfg->>'to_stage', _cfg->>'stage');
      IF _wanted_stage IS NOT NULL THEN
        CONTINUE WHEN COALESCE(NEW.relationship_stage, '') <> _wanted_stage;
      END IF;

    ELSE
      _threshold := NULLIF(COALESCE(_cfg->>'threshold', _cfg->>'score'), '')::numeric;
      CONTINUE WHEN _threshold IS NULL;
      IF _wf.trigger_type = 'score_below' THEN
        CONTINUE WHEN COALESCE(NEW.relationship_score, 0) >= _threshold;
      ELSE
        CONTINUE WHEN COALESCE(NEW.relationship_score, 0) <= _threshold;
      END IF;
    END IF;

    PERFORM public.enroll_contact_in_workflow_for(NEW.user_id, _wf.id, NEW.id);
  END LOOP;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_contacts_nurturing_triggers ON public.contacts;
CREATE TRIGGER trg_contacts_nurturing_triggers
  AFTER INSERT OR UPDATE OF tags, relationship_stage, relationship_score ON public.contacts
  FOR EACH ROW EXECUTE FUNCTION public.contacts_evaluate_nurturing_triggers();
