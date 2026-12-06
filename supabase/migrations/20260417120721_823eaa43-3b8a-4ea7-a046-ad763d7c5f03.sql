-- Garante extensions
CREATE EXTENSION IF NOT EXISTS pg_cron;
CREATE EXTENSION IF NOT EXISTS pg_net;

-- Limpa jobs antigos com mesmo nome
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT jobid FROM cron.job WHERE jobname IN ('validation-queue-drain','revalidate-stale-emails','revalidate-stale-phones') LOOP
    PERFORM cron.unschedule(r.jobid);
  END LOOP;
END $$;

-- A2/SEG: o agendamento 'validation-queue-drain' com JWT literal foi REMOVIDO daqui.
-- O job equivalente roda desde 20261111210500 como 'singu-edge-validation-queue-worker',
-- apontando para o projeto correto e autenticando por x-cron-secret lido do Vault.
-- A remocao do job legado com JWT embutido esta em 20261205140000_drop_cron_com_jwt_literal.sql.


SELECT cron.schedule(
  'revalidate-stale-emails',
  '0 4 * * *',
  $$
  INSERT INTO public.validation_queue (user_id, contact_id, kind, value)
  SELECT DISTINCT ev.user_id, ev.contact_id, 'email'::public.validation_kind, ev.email
  FROM public.email_verifications ev
  WHERE ev.verified_at < now() - INTERVAL '30 days'
    AND NOT EXISTS (
      SELECT 1 FROM public.validation_queue vq
      WHERE vq.user_id = ev.user_id AND vq.value = ev.email AND vq.kind = 'email'
        AND vq.status IN ('pending','processing')
    )
  LIMIT 500
  $$
);

SELECT cron.schedule(
  'revalidate-stale-phones',
  '30 4 * * *',
  $$
  INSERT INTO public.validation_queue (user_id, contact_id, kind, value)
  SELECT DISTINCT pv.user_id, pv.contact_id, 'phone'::public.validation_kind, pv.phone_input
  FROM public.phone_validations pv
  WHERE pv.validated_at < now() - INTERVAL '90 days'
    AND NOT EXISTS (
      SELECT 1 FROM public.validation_queue vq
      WHERE vq.user_id = pv.user_id AND vq.value = pv.phone_input AND vq.kind = 'phone'
        AND vq.status IN ('pending','processing')
    )
  LIMIT 500
  $$
);