-- EF-10 (complemento): itens que atingiram o limite de tentativas saem da fila de
-- forma observavel. O motivo so e gravado quando ainda nao havia erro registrado,
-- para nao sobrescrever a causa real da ultima falha.
-- (20261012194307 ja fazia esse encerramento; reforcado aqui junto do reclaim.)

CREATE OR REPLACE FUNCTION public.claim_validation_batch(
  p_batch_size integer DEFAULT 50,
  p_max_attempts integer DEFAULT 3
)
RETURNS SETOF public.validation_queue
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO public, pg_temp
AS $$
BEGIN
  IF p_batch_size IS NULL OR p_max_attempts IS NULL
    OR p_batch_size NOT BETWEEN 1 AND 100 OR p_max_attempts NOT BETWEEN 1 AND 10 THEN
    RAISE EXCEPTION 'Limites invalidos para a fila de validacao' USING ERRCODE = '22023';
  END IF;

  UPDATE public.validation_queue
  SET status = 'error',
      processed_at = now(),
      last_error = COALESCE(last_error, 'Prazo da validacao excedido'),
      claim_token = NULL,
      lease_expires_at = NULL
  WHERE attempts >= p_max_attempts
    AND (
      status = 'pending'
      OR (status = 'processing' AND (lease_expires_at IS NULL OR lease_expires_at <= now()))
    );

  RETURN QUERY
    UPDATE public.validation_queue AS q
    SET status = 'processing',
        attempts = q.attempts + 1,
        lease_expires_at = now() + interval '15 minutes',
        claim_token = gen_random_uuid(),
        processed_at = NULL
    WHERE q.id IN (
      SELECT pending.id
      FROM public.validation_queue AS pending
      WHERE pending.attempts < p_max_attempts
        AND (
          pending.status = 'pending'
          OR (
            pending.status = 'processing'
            AND (pending.lease_expires_at IS NULL OR pending.lease_expires_at <= now())
          )
        )
      ORDER BY pending.created_at, pending.id
      FOR UPDATE SKIP LOCKED
      LIMIT p_batch_size
    )
    RETURNING q.*;
END;
$$;

REVOKE ALL ON FUNCTION public.claim_validation_batch(integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_validation_batch(integer, integer) TO service_role;
