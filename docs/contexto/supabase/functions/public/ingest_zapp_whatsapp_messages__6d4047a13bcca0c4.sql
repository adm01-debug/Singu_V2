CREATE OR REPLACE FUNCTION public.ingest_zapp_whatsapp_messages(p_messages jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_recebidas int;
  v_casadas   int;
  v_inseridas int;
  v_criados   int;
BEGIN
  IF p_messages IS NULL OR jsonb_typeof(p_messages) <> 'array' THEN
    RAISE EXCEPTION 'p_messages deve ser um array JSON';
  END IF;
  IF jsonb_array_length(p_messages) > 2000 THEN
    RAISE EXCEPTION 'lote acima de 2000 mensagens';
  END IF;

  v_criados := public.zapp_criar_contatos_novos(p_messages);

  WITH src AS (
    SELECT x.*, public.whatsapp_phone_key(x.phone) AS chave
    FROM jsonb_to_recordset(p_messages) AS x(
      zapp_message_id text, phone text, from_me boolean, message_type text,
      content text, sender_name text, sent_at timestamptz
    )
    WHERE x.zapp_message_id IS NOT NULL AND x.sent_at IS NOT NULL
  ),
  contato AS (
    SELECT c.id, c.user_id, c.company_id, c.updated_at, k.chave, 0 AS prioridade
    FROM public.contacts c
    CROSS JOIN LATERAL (
      SELECT DISTINCT unnest(ARRAY[public.whatsapp_phone_key(c.whatsapp), public.whatsapp_phone_key(c.phone)]) AS chave
    ) k
    WHERE k.chave IN (SELECT chave FROM src WHERE chave IS NOT NULL)
      AND c.user_id IS NOT NULL
    UNION ALL
    SELECT c.id, c.user_id, c.company_id, c.updated_at, public.whatsapp_phone_key(cp.numero_normalizado::text), 1
    FROM public.contact_phones cp
    JOIN public.contacts c ON c.id = cp.contact_id AND c.user_id IS NOT NULL
    WHERE public.whatsapp_phone_key(cp.numero_normalizado::text) IN (SELECT chave FROM src WHERE chave IS NOT NULL)
  ),
  alvo AS (
    SELECT DISTINCT ON (ct.user_id, s.zapp_message_id)
      s.*, ct.id AS contact_id, ct.user_id, ct.company_id
    FROM src s
    JOIN contato ct ON ct.chave = s.chave
    ORDER BY ct.user_id, s.zapp_message_id, ct.prioridade, ct.updated_at DESC NULLS LAST, ct.id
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

  RETURN jsonb_build_object('recebidas', v_recebidas, 'casadas', v_casadas,
                            'inseridas', v_inseridas, 'contatos_criados', v_criados);
END;
$function$
