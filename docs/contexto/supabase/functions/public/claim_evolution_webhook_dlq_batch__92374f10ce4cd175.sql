CREATE OR REPLACE FUNCTION public.claim_evolution_webhook_dlq_batch(p_batch_size integer DEFAULT 20, p_lease_minutes integer DEFAULT 5)
 RETURNS SETOF evolution_webhook_dlq
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_batch_size IS NULL OR p_lease_minutes IS NULL
    OR p_batch_size NOT BETWEEN 1 AND 100 OR p_lease_minutes NOT BETWEEN 1 AND 60 THEN
    RAISE EXCEPTION 'Limites invalidos para a fila da Evolution' USING ERRCODE = '22023';
  END IF;

  -- Lease vencido de linha que ja esgotou as tentativas nao pode ficar preso em
  -- 'processing' para sempre.
  UPDATE public.evolution_webhook_dlq
  SET status = 'failed', resolved_at = now(), lease_expires_at = NULL, claimed_by = NULL,
      last_error = COALESCE(last_error, 'Prazo do reprocessamento excedido')
  WHERE status = 'processing'
    AND attempts >= max_attempts
    AND (lease_expires_at IS NULL OR lease_expires_at <= now());

  RETURN QUERY
    UPDATE public.evolution_webhook_dlq AS d
    SET status = 'processing',
        attempts = d.attempts + 1,
        lease_expires_at = now() + make_interval(mins => p_lease_minutes),
        claimed_by = gen_random_uuid(),
        updated_at = now()
    WHERE d.id IN (
      SELECT pending.id FROM public.evolution_webhook_dlq AS pending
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
$function$
