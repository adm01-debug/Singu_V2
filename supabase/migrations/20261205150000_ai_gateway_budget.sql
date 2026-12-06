-- Orcamento de chamadas ao AI Gateway (MEM-M05).
--
-- Antes deste objeto, ai_gateway_metrics era so telemetria best-effort: nada barrava
-- o consumo quando o provedor estourava custo. Aqui a conta passa a ter um teto
-- explicito por funcao e por janela deslizante, verificado ANTES da chamada.
--
-- Regras:
--   * sem linha em ai_gateway_budget => sem limite (comportamento anterior preservado);
--   * a contagem usa ai_gateway_metrics (status success + error contam como consumo);
--   * RPC security definer, EXECUTE so para service_role.

CREATE TABLE IF NOT EXISTS public.ai_gateway_budget (
  function_name text        PRIMARY KEY,
  window_minutes integer    NOT NULL DEFAULT 60 CHECK (window_minutes BETWEEN 1 AND 10080),
  max_calls     integer     NOT NULL CHECK (max_calls > 0),
  enabled       boolean     NOT NULL DEFAULT true,
  note          text,
  updated_at    timestamptz NOT NULL DEFAULT now()
);

REVOKE ALL ON public.ai_gateway_budget FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.ai_gateway_budget TO service_role;
ALTER TABLE public.ai_gateway_budget ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Service role manages ai_gateway_budget" ON public.ai_gateway_budget;
CREATE POLICY "Service role manages ai_gateway_budget"
  ON public.ai_gateway_budget FOR ALL TO service_role
  USING (true) WITH CHECK (true);

CREATE OR REPLACE FUNCTION public.check_ai_gateway_budget(_function_name text)
RETURNS TABLE (allowed boolean, used integer, max_calls integer, window_minutes integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $fn$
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
$fn$;

REVOKE ALL ON FUNCTION public.check_ai_gateway_budget(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.check_ai_gateway_budget(text) TO service_role;

COMMENT ON FUNCTION public.check_ai_gateway_budget(text) IS
  'Informa se a funcao ainda pode chamar o AI Gateway na janela configurada (MEM-M05).';