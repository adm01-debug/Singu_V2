-- Religa o histórico de conversas do WhatsApp que alimenta a IA de perfil (DISC e perfil comportamental).
--
-- Diagnóstico (produção pgxfvjmuubtbowutlide, 06/12/2026):
--   * public.whatsapp_messages tem 0 linhas. A única instância Evolution (wpp2) está em 'connecting'
--     desde 25/11 e nunca entregou mensagem real; o WhatsApp da Promo roda no Zapp Web (banco próprio),
--     com 83.637 mensagens. Nenhum caminho copiava essas mensagens para o Singu.
--   * O evolution-webhook trata o reenvio da Evolution pelo erro 23505 (messages.ts:107), mas não existe
--     índice único em (user_id, instance_name, message_id): reenvio vira mensagem duplicada.
--   * A fila behavioral_profile_regen_queue é alimentada pelo trigger trg_enqueue_bpr_whatsapp, mas o
--     consumidor process-behavioral-regen-queue ficou fora do cron por "falta LOVABLE_API_KEY"
--     (20261111210500:7-8). Isso não vale mais: generate-behavioral-profile usa DEEPSEEK_API_KEY /
--     OPENROUTER_API_KEY (fetch-utils.ts), e o gateway de IA registrou chamadas com sucesso em 25/11.
--
-- O que esta migration faz:
--   1. Índice único parcial em whatsapp_messages (user_id, instance_name, message_id).
--   2. Tabela whatsapp_sync_cursor: ponto de leitura da edge zapp-messages-sync (nunca relê).
--   3. Funções de ingestão e de fila DISC, executáveis só por service_role (SECURITY INVOKER).
--      Só anexa mensagem a contato que JÁ existe no Singu (casamento por DDD + 8 últimos dígitos);
--      não cria contato.
--   4. Dois crons: zapp-messages-sync (a cada 3 min) e process-behavioral-regen-queue (a cada 5 min).
--      Sem os secrets ZAPP_WEB_SUPABASE_URL e ZAPP_WEB_SERVICE_ROLE_KEY a edge responde 503 e não faz nada.
--
-- Idempotente. Não apaga nem altera dado existente. Os 5 jobs zapp-* inativos (pipeline zapp_history)
-- continuam como estão: o motivo de 20261125090000 segue válido.

-- 1. Deduplicação real das mensagens ---------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS whatsapp_messages_user_instance_msg_uidx
  ON public.whatsapp_messages (user_id, instance_name, message_id)
  WHERE message_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS whatsapp_messages_disc_pendente_idx
  ON public.whatsapp_messages (contact_id)
  WHERE (metadata->>'disc') = 'pending';

-- 2. Cursor da sincronização -----------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.whatsapp_sync_cursor (
  source          text PRIMARY KEY,
  last_created_at timestamptz,
  last_id         uuid,
  last_stats      jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at      timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.whatsapp_sync_cursor ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.whatsapp_sync_cursor FROM anon, authenticated;
GRANT SELECT ON public.whatsapp_sync_cursor TO authenticated;
GRANT ALL ON public.whatsapp_sync_cursor TO service_role;

DROP POLICY IF EXISTS whatsapp_sync_cursor_admin_select ON public.whatsapp_sync_cursor;
CREATE POLICY whatsapp_sync_cursor_admin_select ON public.whatsapp_sync_cursor
  FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'::public.app_role));

-- 3. Funções --------------------------------------------------------------------------------------
-- Chave de telefone: DDD + 8 últimos dígitos (ignora +55 e o nono dígito). NULL se não for BR válido.
CREATE OR REPLACE FUNCTION public.whatsapp_phone_key(p_phone text)
RETURNS text
LANGUAGE sql
IMMUTABLE
SET search_path = public, pg_temp
AS $fn$
  SELECT CASE WHEN length(d) BETWEEN 10 AND 11 THEN left(d, 2) || right(d, 8) END
  FROM (
    SELECT CASE WHEN d0 LIKE '55%' AND length(d0) >= 12 THEN substr(d0, 3) ELSE d0 END AS d
    FROM (SELECT regexp_replace(coalesce(p_phone, ''), '\D', '', 'g') AS d0) a
  ) b
$fn$;

-- Recebe até 2000 mensagens do Zapp Web e grava as que casam com contato do Singu.
-- Uma mensagem vai para cada dono (user_id) que tem aquele telefone; reenvio não duplica.
CREATE OR REPLACE FUNCTION public.ingest_zapp_whatsapp_messages(p_messages jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
DECLARE
  v_recebidas int;
  v_casadas   int;
  v_inseridas int;
BEGIN
  IF p_messages IS NULL OR jsonb_typeof(p_messages) <> 'array' THEN
    RAISE EXCEPTION 'p_messages deve ser um array JSON';
  END IF;
  IF jsonb_array_length(p_messages) > 2000 THEN
    RAISE EXCEPTION 'lote acima de 2000 mensagens';
  END IF;

  WITH src AS (
    SELECT x.*, public.whatsapp_phone_key(x.phone) AS chave
    FROM jsonb_to_recordset(p_messages) AS x(
      zapp_message_id text, phone text, from_me boolean, message_type text,
      content text, sender_name text, sent_at timestamptz
    )
    WHERE x.zapp_message_id IS NOT NULL AND x.sent_at IS NOT NULL
  ),
  contato AS (
    SELECT c.id, c.user_id, c.company_id, c.updated_at, k.chave
    FROM public.contacts c
    CROSS JOIN LATERAL (
      SELECT DISTINCT unnest(ARRAY[public.whatsapp_phone_key(c.whatsapp), public.whatsapp_phone_key(c.phone)]) AS chave
    ) k
    WHERE k.chave IN (SELECT chave FROM src WHERE chave IS NOT NULL)
      AND c.user_id IS NOT NULL
  ),
  alvo AS (
    SELECT DISTINCT ON (ct.user_id, s.zapp_message_id)
      s.*, ct.id AS contact_id, ct.user_id, ct.company_id
    FROM src s
    JOIN contato ct ON ct.chave = s.chave
    ORDER BY ct.user_id, s.zapp_message_id, ct.updated_at DESC NULLS LAST, ct.id
  ),
  ins AS (
    INSERT INTO public.whatsapp_messages (
      user_id, contact_id, company_id, instance_name, remote_jid, message_id, from_me, direction,
      message_type, content, status, sender_name, "timestamp", sent_at, metadata
    )
    SELECT
      a.user_id, a.contact_id, a.company_id, 'zapp-web',
      regexp_replace(coalesce(a.phone, ''), '\D', '', 'g') || '@s.whatsapp.net',
      a.zapp_message_id, coalesce(a.from_me, false),
      CASE WHEN coalesce(a.from_me, false) THEN 'outbound' ELSE 'inbound' END,
      CASE WHEN a.message_type IN ('text','image','audio','video','document','location','contact','sticker')
           THEN a.message_type ELSE 'text' END,
      left(a.content, 10000),
      CASE WHEN coalesce(a.from_me, false) THEN 'sent' ELSE 'delivered' END,
      left(a.sender_name, 200), a.sent_at, a.sent_at,
      jsonb_strip_nulls(jsonb_build_object(
        'source', 'zapp-web',
        'disc', CASE WHEN NOT coalesce(a.from_me, false) AND a.message_type = 'text'
                          AND length(coalesce(a.content, '')) >= 100 THEN 'pending' END
      ))
    FROM alvo a
    ON CONFLICT (user_id, instance_name, message_id) WHERE message_id IS NOT NULL DO NOTHING
    RETURNING 1
  )
  SELECT (SELECT count(*) FROM src),
         (SELECT count(DISTINCT zapp_message_id) FROM alvo),
         (SELECT count(*) FROM ins)
  INTO v_recebidas, v_casadas, v_inseridas;

  RETURN jsonb_build_object('recebidas', v_recebidas, 'casadas', v_casadas, 'inseridas', v_inseridas);
END;
$fn$;

-- Contatos com mensagens longas recebidas ainda sem análise DISC (mais recentes primeiro).
CREATE OR REPLACE FUNCTION public.zapp_disc_pendentes(p_contatos int DEFAULT 3, p_textos int DEFAULT 20)
RETURNS TABLE (contact_id uuid, user_id uuid, ids uuid[], textos text[])
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $fn$
  SELECT m.contact_id, m.user_id,
         array_agg(m.id),
         (array_agg(left(m.content, 5000) ORDER BY m."timestamp" DESC))[1:least(greatest(p_textos, 1), 50)]
  FROM public.whatsapp_messages m
  WHERE (m.metadata->>'disc') = 'pending' AND m.contact_id IS NOT NULL AND m.user_id IS NOT NULL
  GROUP BY m.contact_id, m.user_id
  ORDER BY max(m."timestamp") DESC
  LIMIT least(greatest(p_contatos, 1), 20)
$fn$;

-- Marca o resultado da análise DISC; só mexe em quem ainda está 'pending' (não reprocessa).
CREATE OR REPLACE FUNCTION public.zapp_disc_concluir(p_ids uuid[], p_status text)
RETURNS int
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
DECLARE
  v_n int;
BEGIN
  IF p_status NOT IN ('done', 'failed') THEN
    RAISE EXCEPTION 'status inválido: %', p_status;
  END IF;
  UPDATE public.whatsapp_messages
     SET metadata = metadata || jsonb_build_object('disc', p_status), updated_at = now()
   WHERE id = ANY(p_ids) AND (metadata->>'disc') = 'pending';
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END;
$fn$;

REVOKE ALL ON FUNCTION public.whatsapp_phone_key(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.ingest_zapp_whatsapp_messages(jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.zapp_disc_pendentes(int, int) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.zapp_disc_concluir(uuid[], text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.whatsapp_phone_key(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.ingest_zapp_whatsapp_messages(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.zapp_disc_pendentes(int, int) TO service_role;
GRANT EXECUTE ON FUNCTION public.zapp_disc_concluir(uuid[], text) TO service_role;

-- 4. Crons (segredo lido do Vault 'singu_cron_secret', igual a 20261111210500) --------------------
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-zapp-messages-sync';
SELECT cron.schedule('singu-edge-zapp-messages-sync', '*/3 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/zapp-messages-sync',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-process-behavioral-regen-queue';
SELECT cron.schedule('singu-edge-process-behavioral-regen-queue', '*/5 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/process-behavioral-regen-queue',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);

-- DOWN MIGRATION
-- SELECT cron.unschedule(jobid) FROM cron.job
--  WHERE jobname IN ('singu-edge-zapp-messages-sync', 'singu-edge-process-behavioral-regen-queue');
-- DROP FUNCTION IF EXISTS public.zapp_disc_concluir(uuid[], text);
-- DROP FUNCTION IF EXISTS public.zapp_disc_pendentes(int, int);
-- DROP FUNCTION IF EXISTS public.ingest_zapp_whatsapp_messages(jsonb);
-- DROP FUNCTION IF EXISTS public.whatsapp_phone_key(text);
-- DROP TABLE IF EXISTS public.whatsapp_sync_cursor;
-- DROP INDEX IF EXISTS public.whatsapp_messages_disc_pendente_idx;
-- DROP INDEX IF EXISTS public.whatsapp_messages_user_instance_msg_uidx;
-- (mensagens já copiadas ficam; apagar só com aprovação do dono: instance_name = 'zapp-web')
