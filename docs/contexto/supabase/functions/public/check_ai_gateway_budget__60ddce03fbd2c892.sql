CREATE OR REPLACE FUNCTION public.check_ai_gateway_budget(_function_name text)
 RETURNS TABLE(allowed boolean, used integer, max_calls integer, window_minutes integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  cfg   public.ai_gateway_budget%ROWTYPE;
  usado integer;
BEGIN
  IF _function_name IS NULL OR btrim(_function_name) = '' THEN
    RAISE EXCEPTION 'check_ai_gateway_budget: function_name obrigatorio';
  END IF;

  SELECT * INTO cfg FROM public.ai_gateway_budget b WHERE b.function_name = _function_name;

  -- Sem configuracao = sem teto; devolve allowed para nao bloquear quem nunca configurou.
  IF NOT FOUND OR NOT cfg.enabled THEN
    RETURN QUERY SELECT true, 0, NULL::integer, NULL::integer;
    RETURN;
  END IF;

  SELECT count(*)::integer INTO usado
    FROM public.ai_gateway_metrics m
   WHERE m.function_name = _function_name
     AND m.status IN ('success', 'error', 'rate_limited', 'timeout')
     AND m.created_at >= now() - make_interval(mins => cfg.window_minutes);

  RETURN QUERY SELECT usado < cfg.max_calls, usado, cfg.max_calls, cfg.window_minutes;
END;
$function$
