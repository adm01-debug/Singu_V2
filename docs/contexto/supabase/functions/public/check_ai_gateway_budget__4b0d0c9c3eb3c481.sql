CREATE OR REPLACE FUNCTION public.check_ai_gateway_budget(_function_name text, _user_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(allowed boolean, used integer, max_calls integer, window_minutes integer, user_used integer, max_calls_per_user_day integer, blocked_by text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  cfg        public.ai_gateway_budget%ROWTYPE;
  global_cfg public.ai_gateway_budget%ROWTYPE;
  tem_cfg    boolean;
  tem_global boolean;
  v_usado    integer := 0;
  v_usado_u  integer := 0;
  v_lim_u    integer;
  v_ok       boolean := true;
  v_bloqueio text;
  v_inicio   timestamptz;
BEGIN
  IF _function_name IS NULL OR btrim(_function_name) = '' THEN
    RAISE EXCEPTION 'check_ai_gateway_budget: function_name obrigatorio';
  END IF;

  SELECT * INTO cfg FROM public.ai_gateway_budget b WHERE b.function_name = _function_name;
  tem_cfg := FOUND AND cfg.enabled;

  SELECT * INTO global_cfg FROM public.ai_gateway_budget b WHERE b.function_name = '*';
  tem_global := FOUND AND global_cfg.enabled;

  -- Sem configuracao = sem teto; devolve allowed para nao bloquear quem nunca configurou.
  IF NOT tem_cfg AND NOT tem_global THEN
    RETURN QUERY SELECT true, 0, NULL::integer, NULL::integer, 0, NULL::integer, NULL::text;
    RETURN;
  END IF;

  IF tem_cfg AND cfg.max_calls IS NOT NULL THEN
    SELECT count(*)::integer INTO v_usado
      FROM public.ai_gateway_metrics m
     WHERE m.function_name = _function_name
       AND m.status IN ('success', 'error', 'rate_limited', 'timeout')
       AND m.created_at >= now() - make_interval(mins => cfg.window_minutes);
    IF v_usado >= cfg.max_calls THEN
      v_ok := false;
      v_bloqueio := 'function';
    END IF;
  END IF;

  IF tem_cfg AND cfg.max_calls_per_user_day IS NOT NULL THEN
    v_lim_u := cfg.max_calls_per_user_day;
  ELSIF tem_global THEN
    v_lim_u := global_cfg.max_calls_per_user_day;
  END IF;

  IF _user_id IS NOT NULL AND v_lim_u IS NOT NULL THEN
    v_inicio := date_trunc('day', now() AT TIME ZONE 'America/Sao_Paulo') AT TIME ZONE 'America/Sao_Paulo';
    SELECT count(*)::integer INTO v_usado_u
      FROM public.ai_gateway_metrics m
     WHERE m.user_id = _user_id
       AND m.status IN ('success', 'error', 'rate_limited', 'timeout')
       AND m.created_at >= v_inicio;
    IF v_usado_u >= v_lim_u THEN
      v_ok := false;
      v_bloqueio := COALESCE(v_bloqueio, 'user');
    END IF;
  END IF;

  RETURN QUERY SELECT
    v_ok,
    v_usado,
    CASE WHEN tem_cfg THEN cfg.max_calls ELSE NULL END,
    CASE WHEN tem_cfg AND cfg.max_calls IS NOT NULL THEN cfg.window_minutes ELSE NULL END,
    v_usado_u,
    v_lim_u,
    v_bloqueio;
END;
$function$
