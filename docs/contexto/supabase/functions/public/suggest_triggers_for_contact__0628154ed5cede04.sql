CREATE OR REPLACE FUNCTION public.suggest_triggers_for_contact(p_contact_id uuid, p_context character varying DEFAULT NULL::character varying)
 RETURNS TABLE(trigger_type_id uuid, trigger_name character varying, trigger_description text, effectiveness_score numeric, times_used integer, last_used timestamp with time zone, recommendation_reason text, example_application text, suggested_template_id uuid)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_disc text;
BEGIN
  PERFORM public.assert_contact_access(p_contact_id);

  SELECT da.primary_profile INTO v_disc
  FROM disc_assessments da
  WHERE da.contact_id = p_contact_id
    AND (da.is_current = true OR da.is_current IS NULL)
  ORDER BY da.created_at DESC
  LIMIT 1;

  RETURN QUERY
  WITH uso AS (
    SELECT tul.trigger_code AS codigo,
           COUNT(*)::integer AS vezes,
           MAX(tul.created_at) AS ultima,
           AVG(CASE
                 WHEN tul.led_to_conversion THEN 100
                 WHEN tul.response_received THEN 60
                 ELSE 0
               END) AS efetividade
    FROM trigger_usage_log tul
    WHERE tul.contact_id = p_contact_id
    GROUP BY tul.trigger_code
  ),
  pref AS (
    SELECT ctp.effective_triggers, ctp.avoid_triggers
    FROM contact_trigger_preferences ctp
    WHERE ctp.contact_id = p_contact_id
    LIMIT 1
  )
  SELECT
    tt.id,
    COALESCE(tt.name_pt, tt.name)::character varying,
    COALESCE(tt.description_pt, tt.description),
    ROUND(
      COALESCE(
        uso.efetividade,
        CASE
          WHEN tt.code = ANY (COALESCE(pref.effective_triggers, '{}'::text[])) THEN 75
          WHEN tt.code = ANY (COALESCE(pref.avoid_triggers, '{}'::text[])) THEN 10
          ELSE 50
        END
      )::numeric, 2),
    COALESCE(uso.vezes, 0),
    uso.ultima,
    CASE
      WHEN uso.efetividade > 70 THEN 'Alta efetividade com este contato'
      WHEN tt.code = ANY (COALESCE(pref.effective_triggers, '{}'::text[]))
        THEN 'Preferência registrada para este contato'
      WHEN tt.code = ANY (COALESCE(pref.avoid_triggers, '{}'::text[]))
        THEN 'Marcado para evitar com este contato'
      WHEN v_disc IS NOT NULL AND v_disc = ANY (COALESCE(tt.effective_for_disc, '{}'::text[]))
        THEN 'Recomendado para o perfil ' || v_disc
      WHEN v_disc IS NOT NULL AND v_disc = ANY (COALESCE(tt.avoid_for_disc, '{}'::text[]))
        THEN 'Evitar com o perfil ' || v_disc
      ELSE 'Gatilho universal'
    END,
    (COALESCE(tt.examples_pt, tt.examples, '{}'::text[]))[1],
    (SELECT trt.id
       FROM trigger_templates trt
      WHERE trt.trigger_type_id = tt.id AND trt.is_active = true
      ORDER BY trt.success_rate DESC NULLS LAST
      LIMIT 1)
  FROM trigger_types tt
  LEFT JOIN uso ON uso.codigo = tt.code
  LEFT JOIN pref ON true
  WHERE tt.is_active = true
  ORDER BY 4 DESC, 2;
END;
$function$
