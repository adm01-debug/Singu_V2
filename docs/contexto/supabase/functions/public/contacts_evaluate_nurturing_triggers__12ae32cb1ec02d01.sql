CREATE OR REPLACE FUNCTION public.contacts_evaluate_nurturing_triggers()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
$function$
