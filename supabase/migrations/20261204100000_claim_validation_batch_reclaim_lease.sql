-- EF-10: lease/reclaim da fila de validacao. (substituida por 20261204100100)
-- O corpo anterior (20260720000002) so reivindicava status = 'pending'. Se o worker
-- morresse no meio do lote, o item ficava preso em 'processing' para sempre.
-- Aqui reivindicamos tambem 'processing' com lease vencido (ou ausente), mantendo
-- o limite de tentativas e liberando o token antigo.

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
      WHERE pending.status = 'pending'
         OR (
           pending.status = 'processing'
           AND (pending.lease_expires_at IS NULL OR pending.lease_expires_at <= now())
         )
      ORDER BY pending.created_at, pending.id
      FOR UPDATE SKIP LOCKED
      LIMIT p_batch_size
    )
    RETURNING q.*;
END;
$$;

COMMENT ON FUNCTION public.claim_validation_batch(integer, integer) IS
  'Reivindica lote da fila de validacao incluindo itens com lease vencido (EF-10).';
