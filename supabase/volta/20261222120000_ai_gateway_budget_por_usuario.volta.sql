-- Volta de 20261222120000_ai_gateway_budget_por_usuario.
-- Sai a coluna por usuario e os indices novos; max_calls volta a ser obrigatorio e a funcao
-- fica so com a assinatura antiga (text), com o corpo que existe hoje no banco.
DROP INDEX IF EXISTS public.idx_ai_gateway_metrics_user_created;

DROP FUNCTION IF EXISTS public.check_ai_gateway_budget(text, uuid);

DO $v$
BEGIN
  IF EXISTS (SELECT 1 FROM public.ai_gateway_budget WHERE max_calls_per_user_day IS NOT NULL) THEN
    RAISE EXCEPTION 'desfazer recusado: ai_gateway_budget.max_calls_per_user_day tem valor em uso';
  END IF;
  IF EXISTS (SELECT 1 FROM public.ai_gateway_budget WHERE max_calls IS NULL AND max_calls_per_user_day IS NULL AND enabled) THEN
    RAISE EXCEPTION 'desfazer recusado: ai_gateway_budget tem teto so por usuario/dia ligado; voltar deixaria a funcao sem limite';
  END IF;
  IF EXISTS (SELECT 1 FROM public.ai_gateway_budget WHERE max_calls IS NULL) THEN
    RAISE WARNING 'volta: linha sem max_calls tinha teto por usuario/dia; ela fica com max_calls nulo e a funcao antiga a ignora';
  END IF;
  ALTER TABLE public.ai_gateway_budget DROP COLUMN IF EXISTS max_calls_per_user_day;
  ALTER TABLE public.ai_gateway_budget ALTER COLUMN max_calls SET NOT NULL;
END $v$;
