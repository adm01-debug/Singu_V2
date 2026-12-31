CREATE OR REPLACE FUNCTION public.fn_prazo_horas_uteis(p_inicio timestamp with time zone, p_horas numeric)
 RETURNS timestamp with time zone
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  c_fuso constant text := 'America/Sao_Paulo';
  v timestamp := p_inicio AT TIME ZONE c_fuso;
  v_resta interval := p_horas * interval '1 hour';
  v_fecha timestamp;
BEGIN
  IF p_inicio IS NULL OR p_horas IS NULL OR p_horas < 0 OR p_horas > 1000 THEN
    RETURN NULL;
  END IF;
  LOOP
    v_fecha := v::date + time '18:00';
    IF extract(isodow FROM v) > 5 OR v >= v_fecha THEN
      v := (v::date + 1) + time '08:00';
      CONTINUE;
    END IF;
    v := greatest(v, v::date + time '08:00');
    IF v + v_resta <= v_fecha THEN
      RETURN (v + v_resta) AT TIME ZONE c_fuso;
    END IF;
    v_resta := v_resta - (v_fecha - v);
    v := (v::date + 1) + time '08:00';
  END LOOP;
END;
$function$
