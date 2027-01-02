-- Teto de IA por usuario/dia e cobertura de todas as funcoes de IA (IA_I-107).
--
-- Antes: ai_gateway_budget so tinha teto por funcao numa janela deslizante, nenhuma
-- linha configurada, e a telemetria gravava function_name '_shared' (IA_I-002).
-- Agora:
--   * max_calls vira opcional: uma configuracao pode definir so o teto por usuario/dia;
--   * max_calls_per_user_day limita quantas chamadas de IA um usuario autenticado faz
--     por dia civil (America/Sao_Paulo), somando todas as funcoes;
--   * a linha com function_name = '*' e o teto global (fallback) para funcoes sem linha
--     propria; se a linha da funcao tiver max_calls_per_user_day, ela vence o global;
--   * a contagem por usuario usa ai_gateway_metrics.user_id (uuid do JWT repassado por
--     fetchAI); chamadas sem usuario (cron/service_role) contam so no teto da funcao.

ALTER TABLE public.ai_gateway_budget
  ALTER COLUMN max_calls DROP NOT NULL;

ALTER TABLE public.ai_gateway_budget
  ADD COLUMN IF NOT EXISTS max_calls_per_user_day integer
  CHECK (max_calls_per_user_day IS NULL OR max_calls_per_user_day > 0);

CREATE INDEX IF NOT EXISTS idx_ai_gateway_metrics_user_created
  ON public.ai_gateway_metrics (user_id, created_at DESC)
  WHERE user_id IS NOT NULL;

-- A versao anterior da funcao tem assinatura diferente: `text` virou
-- `text, uuid`. O DROP so da primeira deixa a nova colidindo com a antiga
-- (`already exists with same argument types`) quando o historico e reaplicado,
-- por isso as duas assinaturas sao removidas antes do CREATE.
DROP FUNCTION IF EXISTS public.check_ai_gateway_budget(text);
DROP FUNCTION IF EXISTS public.check_ai_gateway_budget(text, uuid);

-- OR REPLACE: a 20261205150000 ja cria check_ai_gateway_budget(text) e o banco
-- que roda todas as migrations do zero (container descartavel da CI) pode ter a
-- assinatura (text, uuid) criada antes por outra ordem de aplicacao. Sem o
-- OR REPLACE o CREATE aborta com "already exists with same argument types" e
-- derruba a matriz RLS inteira. O DROP abaixo continua necessario: remove a
-- assinatura antiga de 1 argumento quando ela existir.
CREATE OR REPLACE FUNCTION public.check_ai_gateway_budget(_function_name text, _user_id uuid DEFAULT NULL)
RETURNS TABLE (
  allowed boolean,
  used integer,
  max_calls integer,
  window_minutes integer,
  user_used integer,
  max_calls_per_user_day integer,
  blocked_by text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $fn$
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
$fn$;

REVOKE ALL ON FUNCTION public.check_ai_gateway_budget(text, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.check_ai_gateway_budget(text, uuid) TO service_role;

COMMENT ON FUNCTION public.check_ai_gateway_budget(text, uuid) IS
  'Informa se a funcao/usuario ainda pode chamar o AI Gateway: teto por funcao na janela e teto diario por usuario (MEM-M05, IA_I-107).';

INSERT INTO public.ai_gateway_budget (function_name, window_minutes, max_calls, max_calls_per_user_day, enabled, note)
VALUES ('*', 1440, NULL, 500, true, 'Teto global: 500 chamadas de IA por usuario autenticado por dia (America/Sao_Paulo). Linha por funcao pode sobrescrever max_calls_per_user_day.')
ON CONFLICT (function_name) DO NOTHING;
