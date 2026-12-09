-- Reagenda a rotina de revalidacao de telefones que nunca chegou a producao.
--
-- A migration 20261111233000_reagenda_rotinas_sql_e_rpc_nurturing.sql deixou
-- 'revalidate-stale-phones' de fora concluindo que public.phone_verifications nao existia.
-- O comando original, porem, le public.phone_validations - tabela que existe em producao,
-- com as colunas user_id, contact_id, phone_input e validated_at, junto com
-- public.validation_queue (user_id, contact_id, kind, value, status) e o tipo
-- public.validation_kind.
--
-- Efeito do descarte: nenhum telefone validado ha mais de 90 dias voltava para a fila de
-- validacao. Reagenda o comando original, identico ao de 20260417120721, com
-- unschedule antes para nao duplicar o job.

DO $do$
DECLARE r RECORD;
BEGIN
  IF to_regclass('public.phone_validations') IS NULL
     OR to_regclass('public.validation_queue') IS NULL THEN
    RAISE NOTICE 'revalidate-stale-phones: tabelas base ausentes, job nao agendado';
    RETURN;
  END IF;

  FOR r IN SELECT jobid FROM cron.job WHERE jobname = 'revalidate-stale-phones' LOOP
    PERFORM cron.unschedule(r.jobid);
  END LOOP;

  PERFORM cron.schedule('revalidate-stale-phones', '30 4 * * *', $cron$
    INSERT INTO public.validation_queue (user_id, contact_id, kind, value)
    SELECT DISTINCT pv.user_id, pv.contact_id, 'phone'::public.validation_kind, pv.phone_input
    FROM public.phone_validations pv
    WHERE pv.validated_at < now() - INTERVAL '90 days'
      AND NOT EXISTS (
        SELECT 1 FROM public.validation_queue vq
        WHERE vq.user_id = pv.user_id AND vq.value = pv.phone_input AND vq.kind = 'phone'
          AND vq.status IN ('pending','processing')
      )
    LIMIT 500;
  $cron$);
END
$do$;