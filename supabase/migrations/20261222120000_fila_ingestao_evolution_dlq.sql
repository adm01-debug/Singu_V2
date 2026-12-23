-- EDGE-190: dead letter queue do webhook da Evolution (WhatsApp).
--
-- Diagnostico: `evolution-webhook` respondia 500 quando a gravacao principal
-- falhava (whatsapp_messages ou interactions) e nao guardava o payload em lugar
-- nenhum. A Evolution tenta reenviar algumas vezes e desiste; passado esse
-- intervalo o evento se perde para sempre — e o retry nao cura a interacao
-- perdida, porque o probe EDGE-053 encontra a mensagem ja gravada e pula a
-- criacao da interacao.
--
-- A DLQ existente (`incoming_webhook_dlq`) nao serve: exige webhook_id de
-- `incoming_webhooks` (FK NOT NULL) e os alvos aceitos nao incluem o pipeline
-- do WhatsApp (contato por telefone, message_type, metadata, interacao).
--
-- Desenho: payload cru da Evolution (o mesmo que o handler recebe) + chave de
-- idempotencia do evento. O worker `process-evolution-dlq` reexecuta o mesmo
-- handler. Uma linha por (evento, instancia, message_id): o reprocessamento nao
-- duplica. RLS de leitura para admin; escrita apenas por service_role (edge).

CREATE TABLE IF NOT EXISTS public.evolution_webhook_dlq (
    id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    event TEXT NOT NULL,
    instance_name TEXT NOT NULL,
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    dedupe_key TEXT NOT NULL,
    payload JSONB NOT NULL,
    origem TEXT NOT NULL DEFAULT 'webhook',
    attempts INTEGER NOT NULL DEFAULT 0,
    max_attempts INTEGER NOT NULL DEFAULT 5,
    next_retry_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    status TEXT NOT NULL DEFAULT 'pending',
    last_error TEXT,
    claimed_by UUID,
    lease_expires_at TIMESTAMP WITH TIME ZONE,
    resolved_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    CONSTRAINT evolution_webhook_dlq_status_check
        CHECK (status IN ('pending', 'processing', 'succeeded', 'failed', 'abandoned')),
    CONSTRAINT evolution_webhook_dlq_event_check
        CHECK (event IN ('messages.upsert', 'messages.update', 'connection.update',
                         'contacts.upsert', 'presence.update', 'call', 'send.message')),
    CONSTRAINT evolution_webhook_dlq_attempts_check
        CHECK (attempts >= 0 AND max_attempts BETWEEN 1 AND 20)
);

-- Dedupe vale para a fila ATIVA: retry da Evolution enquanto o evento ainda
-- esta pendente nao abre outra linha; depois de resolvido, um evento novo com
-- a mesma chave (ex.: conexao open -> close -> open) volta a entrar.
CREATE UNIQUE INDEX IF NOT EXISTS evolution_webhook_dlq_dedupe_uidx
    ON public.evolution_webhook_dlq (dedupe_key)
    WHERE status IN ('pending', 'processing');
CREATE INDEX IF NOT EXISTS evolution_webhook_dlq_fila_idx
    ON public.evolution_webhook_dlq (status, next_retry_at);
CREATE INDEX IF NOT EXISTS evolution_webhook_dlq_instancia_idx
    ON public.evolution_webhook_dlq (instance_name);

CREATE OR REPLACE FUNCTION public.evolution_webhook_dlq_touch_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$fn$;

-- Funcao de trigger nao e RPC: anon/authenticated nao devem executa-la.
REVOKE ALL ON FUNCTION public.evolution_webhook_dlq_touch_updated_at() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS evolution_webhook_dlq_touch ON public.evolution_webhook_dlq;
CREATE TRIGGER evolution_webhook_dlq_touch
    BEFORE UPDATE ON public.evolution_webhook_dlq
    FOR EACH ROW EXECUTE FUNCTION public.evolution_webhook_dlq_touch_updated_at();

ALTER TABLE public.evolution_webhook_dlq ENABLE ROW LEVEL SECURITY;

-- Leitura somente para admin: o payload pode conter conversa de cliente (LGPD).
DROP POLICY IF EXISTS "Admins leem a fila de ingestao da Evolution" ON public.evolution_webhook_dlq;
CREATE POLICY "Admins leem a fila de ingestao da Evolution"
    ON public.evolution_webhook_dlq FOR SELECT
    TO authenticated
    USING (public.has_role(auth.uid(), 'admin'));

GRANT SELECT ON TABLE public.evolution_webhook_dlq TO authenticated;
GRANT ALL ON TABLE public.evolution_webhook_dlq TO service_role;

-- Claim atomico com lease: cron e disparo manual nunca processam a mesma linha.
CREATE OR REPLACE FUNCTION public.claim_evolution_webhook_dlq_batch(
  p_batch_size integer DEFAULT 20,
  p_lease_minutes integer DEFAULT 5
)
RETURNS SETOF public.evolution_webhook_dlq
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
$function$;

REVOKE ALL ON FUNCTION public.claim_evolution_webhook_dlq_batch(integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_evolution_webhook_dlq_batch(integer, integer) TO service_role;

COMMENT ON FUNCTION public.claim_evolution_webhook_dlq_batch(integer, integer) IS
  'EDGE-190: reivindica lote da DLQ da Evolution com lease. Dois workers recebem linhas disjuntas.';
COMMENT ON TABLE public.evolution_webhook_dlq IS
  'EDGE-190: eventos da Evolution que falharam no processamento, para reexecucao idempotente.';

-- Worker a cada 5 minutos (mesma cadencia do cron da DLQ de webhooks genericos).
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-process-evolution-dlq';
SELECT cron.schedule('singu-edge-process-evolution-dlq', '3-59/5 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/process-evolution-dlq',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
$job$);
