-- CS-6 / PR3-2: limitador de rate persistente.
--
-- O helper `supabase/functions/_shared/rate-limit.ts` mantinha o contador na
-- memoria do isolate: cada cold start (e cada novo isolate paralelo) zerava a
-- janela, entao um atacante conseguia N x max requisicoes por minuto em vez de
-- max. Esta migration cria o armazenamento compartilhado e a RPC atomica que o
-- helper passa a usar como fonte primaria, com fallback para memoria quando o
-- banco estiver indisponivel.

CREATE TABLE IF NOT EXISTS public.rate_limit_windows (
  bucket       text        NOT NULL,
  window_start timestamptz NOT NULL,
  hits         integer     NOT NULL DEFAULT 0,
  expires_at   timestamptz NOT NULL,
  CONSTRAINT rate_limit_windows_pkey PRIMARY KEY (bucket, window_start)
);

CREATE INDEX IF NOT EXISTS idx_rate_limit_windows_expires
  ON public.rate_limit_windows (expires_at);

ALTER TABLE public.rate_limit_windows ENABLE ROW LEVEL SECURITY;

-- Sem policy: apenas service_role (que ignora RLS) e a RPC SECURITY DEFINER
-- tocam esta tabela. Nenhum usuario autenticado precisa ler nem escrever aqui.
REVOKE ALL ON public.rate_limit_windows FROM anon, authenticated;
GRANT ALL ON public.rate_limit_windows TO service_role;

-- Incrementa e devolve o estado da janela corrente num unico round-trip.
-- p_bucket: identificador livre (ex.: "disc-analyzer:1.2.3.4")
-- p_window_seconds: tamanho da janela
-- p_max: teto de requisicoes na janela
-- Retorno: hits (contagem ja incrementada), allowed (hits <= max),
--          retry_after_seconds (0 quando permitido)
CREATE OR REPLACE FUNCTION public.rate_limit_hit(
  p_bucket         text,
  p_window_seconds integer,
  p_max            integer
)
RETURNS TABLE (hits integer, allowed boolean, retry_after_seconds integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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
$$;

COMMENT ON FUNCTION public.rate_limit_hit(text, integer, integer) IS
  'CS-6: contador de rate limit compartilhado entre isolates. Chamado pelo helper _shared/rate-limit.ts via service_role.';

REVOKE ALL ON FUNCTION public.rate_limit_hit(text, integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.rate_limit_hit(text, integer, integer) TO service_role;

-- Rede de seguranca para a limpeza: o DELETE oportunista da RPC pode nao rodar
-- se um bucket deixar de ser usado. Este job remove janelas expiradas.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.unschedule('rate-limit-windows-gc')
      WHERE EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'rate-limit-windows-gc');
    PERFORM cron.schedule(
      'rate-limit-windows-gc',
      '*/15 * * * *',
      $cron$DELETE FROM public.rate_limit_windows WHERE expires_at < now()$cron$
    );
  END IF;
END;
$$;
