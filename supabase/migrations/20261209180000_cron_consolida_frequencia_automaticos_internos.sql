-- Consolida a frequencia dos crons automaticos INTERNOS, para reduzir a pressao de conexao
-- do pooler (Supavisor, max_connections = 60).
--
-- Diagnostico: 42 crons ativos, dos quais 8 rodam a cada 3-5 min => ~104 tentativas de
-- conexao por hora. Quando o banco esta sob pico, o pg_cron nao consegue nem abrir conexao
-- para iniciar o job ("job startup timeout") e o pooler recusa clientes
-- (ECHECKOUTTIMEOUT / PGRST002), derrubando CI, PostgREST e consultas do app.
--
-- Esta migration mexe APENAS nos 4 jobs que sao automaticos internos, onde atrasar a
-- execucao nao muda nada que o cliente veja:
--   288  evaluate_ai_gateway_alerts        (monitoramento interno de gasto de IA)
--   289  auto_resolve_ai_gateway_alerts     (fecha alertas do monitor acima)
--   2464 dispatch_social_sync(25)           (sincronizacao social, sem SLA de minutos)
--   3711 process-behavioral-regen-queue     (regeracao de score comportamental)
-- 5 -> 15 minutos, com minutos desencontrados para nao coincidirem entre si.
-- Economia: cada job cai de 12 para 4 execucoes/hora, ou seja 4 x 8 = 32 conexoes/hora a
-- menos. As tentativas de alta frequencia (<= 5 min) vao de 104 para 72 por hora (-31%).
--
-- NAO foram alterados, de proposito (impacto direto no cliente, decisao do dono):
--   3710 zapp-messages-sync                  (*/3)  mensagens de WhatsApp
--   2444 validation-queue-worker             (*/5)  fila de validacao
--   2445 process-webhook-dlq                 (*/5)  retentativa de webhook na DLQ
--   2446 sequence-processor                  (*/5)  cadencia de envio de sequencias
--
-- ATENCAO ao testar: o BEGIN/COMMIT abaixo e' exigido pelo gate
-- (tests/rls/prepare-sql.mjs). Um BEGIN aberto por fora NAO protege: o COMMIT daqui
-- commita a transacao do chamador e a alteracao fica aplicada. Para testar sem aplicar,
-- use a versao normalizada dentro de uma transacao revertida:
--   node tests/rls/prepare-sql.mjs migration <este arquivo> > /tmp/m.sql
--   psql -v ON_ERROR_STOP=1 -c 'BEGIN' -f /tmp/m.sql -c 'ROLLBACK'
--
-- ROLLBACK:
--   SELECT cron.alter_job(288,  schedule := '*/5 * * * *');
--   SELECT cron.alter_job(289,  schedule := '2-59/5 * * * *');
--   SELECT cron.alter_job(2464, schedule := '*/5 * * * *');
--   SELECT cron.alter_job(3711, schedule := '*/5 * * * *');

BEGIN;

-- [singu-idem] guardado por jobid: se o job nao existir neste banco, nada acontece.
DO $m$
DECLARE
    alvo record;
BEGIN
    FOR alvo IN
        SELECT * FROM (VALUES
            (288,  '3-59/15 * * * *'),
            (289,  '8-59/15 * * * *'),
            (2464, '11-59/15 * * * *'),
            (3711, '13-59/15 * * * *')
        ) AS t(jobid, schedule)
    LOOP
        IF EXISTS (SELECT 1 FROM cron.job WHERE jobid = alvo.jobid) THEN
            PERFORM cron.alter_job(alvo.jobid, schedule := alvo.schedule);
            RAISE NOTICE 'cron % : schedule -> %', alvo.jobid, alvo.schedule;
        ELSE
            RAISE NOTICE 'cron % inexistente neste banco: ignorado', alvo.jobid;
        END IF;
    END LOOP;
END
$m$;

COMMIT;