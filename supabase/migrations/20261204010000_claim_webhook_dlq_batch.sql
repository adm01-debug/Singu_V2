-- EF-6: o processador da DLQ lia as linhas pendentes e so depois marcava status.
-- Dois workers simultaneos (cron + disparo manual) reivindicavam o mesmo lote.
-- Mesmo padrao do claim_validation_batch: lease, reclaim de 'processing' expirado
-- e marcacao de 'error' quando as tentativas acabam.

ALTER TABLE public.incoming_webhook_dlq
  ADD COLUMN IF NOT EXISTS lease_expires_at timestamp with time zone,
  ADD COLUMN IF NOT EXISTS claim_token uuid;

CREATE OR REPLACE FUNCTION public.claim_webhook_dlq_batch(
  p_batch_size integer DEFAULT 20,
  p_lease_minutes integer DEFAULT 5
)
RETURNS SETOF public.incoming_webhook_dlq
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_batch_size IS NULL OR p_lease_minutes IS NULL
    OR p_batch_size NOT BETWEEN 1 AND 100 OR p_lease_minutes NOT BETWEEN 1 AND 60 THEN
    RAISE EXCEPTION 'Limites invalidos para a fila de webhooks' USING ERRCODE = '22023';
  END IF;

  UPDATE public.incoming_webhook_dlq
  SET status = 'error', updated_at = now(),
      last_error = COALESCE(last_error, 'Prazo do reprocessamento excedido')
  WHERE status = 'processing'
    AND attempts >= max_attempts
    AND (lease_expires_at IS NULL OR lease_expires_at <= now());

  RETURN QUERY
    UPDATE public.incoming_webhook_dlq AS d
    SET status = 'processing',
        attempts = d.attempts + 1,
        lease_expires_at = now() + make_interval(mins => p_lease_minutes),
        claim_token = gen_random_uuid(),
        updated_at = now()
    WHERE d.id IN (
      SELECT pending.id FROM public.incoming_webhook_dlq AS pending
      WHERE pending.attempts < pending.max_attempts
        AND (
          (pending.status = 'pending' AND pending.next_retry_at <= now())
          OR (pending.status = 'processing'
              AND (pending.lease_expires_at IS NULL OR pending.lease_expires_at <= now()))
        )
      ORDER BY pending.next_retry_at, pending.created_at, pending.id
      FOR UPDATE SKIP LOCKED
      LIMIT p_batch_size
    )
    RETURNING d.*;
END;
$function$;

-- A funcao nasce com EXECUTE para PUBLIC/anon pelo grant padrao do schema:
-- so o worker (service_role) pode reivindicar a fila.
REVOKE ALL ON FUNCTION public.claim_webhook_dlq_batch(integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_webhook_dlq_batch(integer, integer) TO service_role;

COMMENT ON FUNCTION public.claim_webhook_dlq_batch(integer, integer) IS
  'EF-6: reivindica lote da DLQ com lease. Duas chamadas simultaneas recebem linhas disjuntas.';
