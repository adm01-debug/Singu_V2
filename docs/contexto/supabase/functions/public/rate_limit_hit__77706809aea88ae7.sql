CREATE OR REPLACE FUNCTION public.rate_limit_hit(p_bucket text, p_window_seconds integer, p_max integer)
 RETURNS TABLE(hits integer, allowed boolean, retry_after_seconds integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_now         timestamptz := clock_timestamp();
  v_window_start timestamptz;
  v_hits        integer;
  v_expires     timestamptz;
BEGIN
  IF p_bucket IS NULL OR length(p_bucket) = 0 THEN
    RAISE EXCEPTION 'rate_limit_hit: bucket obrigatorio';
  END IF;
  IF p_window_seconds IS NULL OR p_window_seconds <= 0 THEN
    RAISE EXCEPTION 'rate_limit_hit: window_seconds deve ser > 0';
  END IF;
  IF p_max IS NULL OR p_max <= 0 THEN
    RAISE EXCEPTION 'rate_limit_hit: max deve ser > 0';
  END IF;

  -- Janela fixa alinhada ao relogio: todos os isolates caem no mesmo balde.
  v_window_start := to_timestamp(
    floor(extract(epoch FROM v_now) / p_window_seconds) * p_window_seconds
  );
  v_expires := v_window_start + make_interval(secs => p_window_seconds);

  INSERT INTO public.rate_limit_windows AS w (bucket, window_start, hits, expires_at)
  VALUES (p_bucket, v_window_start, 1, v_expires)
  ON CONFLICT (bucket, window_start)
    DO UPDATE SET hits = w.hits + 1
  RETURNING w.hits INTO v_hits;

  -- Limpeza oportunista e barata: expira o que ja passou deste bucket.
  DELETE FROM public.rate_limit_windows
   WHERE bucket = p_bucket AND expires_at < v_now;

  RETURN QUERY SELECT
    v_hits,
    v_hits <= p_max,
    CASE
      WHEN v_hits <= p_max THEN 0
      ELSE GREATEST(1, ceil(extract(epoch FROM (v_expires - v_now)))::integer)
    END;
END;
$function$
