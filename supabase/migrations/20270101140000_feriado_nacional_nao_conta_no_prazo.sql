-- Prazo de lead em hora útil: feriado nacional não conta (decisão do dono, 27/12/2026). Expediente: seg a sex, 8h às 18h.
-- A lista é a mesma do site (shared/holidays.ts). Estadual, municipal e da empresa entram com o calendário do Departamento Pessoal.

CREATE OR REPLACE FUNCTION public.fn_feriado_nacional(p_dia date)
RETURNS boolean
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'pg_catalog'
AS $fn$
DECLARE
  y integer := extract(year FROM p_dia);
  a integer := y % 19; b integer := y / 100; c integer := y % 100;
  h integer; l integer; m integer; v_pascoa date;
BEGIN
  IF to_char(p_dia, 'MM-DD') IN ('01-01', '04-21', '05-01', '09-07', '10-12', '11-02', '11-15', '11-20', '12-25') THEN
    RETURN true;
  END IF;
  -- domingo de Páscoa (Meeus/Jones/Butcher)
  h := (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30;
  l := (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7;
  m := (a + 11 * h + 22 * l) / 451;
  v_pascoa := make_date(y, (h + l - 7 * m + 114) / 31, (h + l - 7 * m + 114) % 31 + 1);
  -- carnaval (segunda e terça), Sexta-feira Santa, Páscoa e Corpus Christi
  RETURN p_dia - v_pascoa IN (-48, -47, -2, 0, 60);
END;
$fn$;

CREATE OR REPLACE FUNCTION public.fn_prazo_horas_uteis(p_inicio timestamptz, p_horas numeric)
RETURNS timestamptz
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'pg_catalog'
AS $fn$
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
    IF extract(isodow FROM v) > 5 OR v >= v_fecha OR public.fn_feriado_nacional(v::date) THEN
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
$fn$;
COMMENT ON FUNCTION public.fn_prazo_horas_uteis(timestamptz, numeric) IS
  'Soma horas úteis: seg a sex, 8h às 18h de São Paulo, sem feriado nacional.';

REVOKE ALL ON FUNCTION public.fn_feriado_nacional(date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_feriado_nacional(date) TO service_role;

-- DOWN MIGRATION (manual): recriar fn_prazo_horas_uteis a partir de 20261231220000 e
-- DROP FUNCTION IF EXISTS public.fn_feriado_nacional(date);
