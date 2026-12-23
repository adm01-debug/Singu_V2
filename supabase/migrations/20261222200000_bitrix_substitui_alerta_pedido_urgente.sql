-- =============================================================================
-- Substitui o alerta de pedido urgente do Bitrix por notificação nativa
--
-- O que existia (função zapp_history.alert_urgent_order_via_bitrix, presa ao
-- trigger trg_urgent_order_alert em zapp_history.messages):
--   * O corpo não chama o Bitrix — o próprio comentário admite: "a chamada
--     efetiva pro bitrix proxy precisaria de auth/configs do bitrix, então
--     registramos como notification_pending". O alerta nunca saía.
--   * O destino era zapp_history.async_request_log com status
--     'urgent_pending_notification'. Nenhuma tela lê esse status: zero linhas
--     em produção desde sempre.
--
-- O que passa a existir:
--   * O pedido urgente vira notificação no sistema do próprio vendedor da
--     empresa (companies.user_id), com link direto para a conversa.
--   * Sem empresa ou sem dono, cai para os usuários com papel admin, para não
--     ficar órfão.
--   * O registro em async_request_log continua (é auditoria do Zapp), agora
--     com status honesto: 'notificado' ou 'sem_destinatario'.
--
-- Idempotente: pode rodar quantas vezes for preciso.
-- Rollback documentado no fim.
-- =============================================================================
CREATE OR REPLACE FUNCTION zapp_history.alert_urgent_order_via_bitrix()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'zapp_history', 'public', 'pg_catalog'
AS $fn$
DECLARE
  v_message   text;
  v_phone     text;
  v_company   uuid;
  v_dono      uuid;
  v_owners    uuid[];
  v_titulo    text;
  v_resumo    text;
  v_action    text;
  v_notificou int := 0;
BEGIN
  -- Só dispara quando o NLP acabou de popular a mensagem.
  IF NEW.nlp_processed_at IS NULL OR OLD.nlp_processed_at IS NOT NULL THEN
    RETURN NEW;
  END IF;
  IF NEW.nlp_sentiment IS DISTINCT FROM 'urgent' THEN
    RETURN NEW;
  END IF;
  IF NEW.nlp_structured_order IS NULL OR NEW.nlp_structured_order = '{}'::jsonb THEN
    RETURN NEW;
  END IF;

  SELECT c.remote_jid, c.company_id
    INTO v_phone, v_company
    FROM zapp_history.conversations c
   WHERE c.id = NEW.conversation_id;

  v_phone := regexp_replace(COALESCE(v_phone, ''), '@.*', '');

  v_resumo := format(
    'Produto: %s | Qtdade: %s | Prazo: %s%s%s',
    COALESCE(NEW.nlp_structured_order->>'product', '-'),
    COALESCE(NEW.nlp_structured_order->>'quantity', '-'),
    COALESCE(NEW.nlp_structured_order->>'deadline', '-'),
    E'\n', LEFT(COALESCE(NEW.content, ''), 200)
  );

  v_message := format(
    E'Pedido urgente detectado no WhatsApp (contato +%s).\n%s',
    v_phone, v_resumo
  );

  v_titulo := 'Pedido urgente pelo WhatsApp';
  -- /whatsapp redireciona e perde a query; /empresas/:id é a tela onde o
  -- vendedor vê a empresa e o histórico da conversa.
  v_action := CASE WHEN v_company IS NOT NULL
                   THEN '/empresas/' || v_company::text
                   ELSE '/interacoes?canal=whatsapp' END;

  -- 1) O vendedor dono da empresa — só se ele ainda existir em profiles.
  --    companies.user_id não tem FK para profiles, então há empresa apontando
  --    para usuário já apagado. Sem o JOIN, a notificação estourava FK e o
  --    alerta sumia em silêncio.
  IF v_company IS NOT NULL THEN
    SELECT c.user_id
      INTO v_dono
      FROM public.companies c
      JOIN public.profiles pr ON pr.id = c.user_id
     WHERE c.id = v_company
       AND COALESCE(pr.is_active, true);
  END IF;

  IF v_dono IS NOT NULL THEN
    v_owners := ARRAY[v_dono];
  ELSE
    -- 2) Sem dono ativo: administradores, para o pedido não ficar sem resposta.
    SELECT COALESCE(array_agg(DISTINCT ur.user_id), '{}')
      INTO v_owners
      FROM public.user_roles ur
      JOIN public.profiles pr ON pr.id = ur.user_id
     WHERE ur.role = 'admin'
       AND COALESCE(pr.is_active, true);
  END IF;

  IF v_owners IS NOT NULL AND array_length(v_owners, 1) > 0 THEN
    INSERT INTO public.notifications (user_id, type, title, message, entity_type, entity_id, action_url)
    SELECT u, 'action_required', v_titulo, v_message, 'zapp_message', NEW.id, v_action
      FROM unnest(v_owners) AS t(u)
     WHERE NOT EXISTS (
       SELECT 1 FROM public.notifications n
        WHERE n.user_id = t.u
          AND n.entity_type = 'zapp_message'
          AND n.entity_id = NEW.id
     );
    GET DIAGNOSTICS v_notificou = ROW_COUNT;
  END IF;

  -- Auditoria do Zapp: continua, com status que diz a verdade.
  INSERT INTO zapp_history.async_request_log (
    request_kind, entity_type, entity_id, payload_preview, status
  ) VALUES (
    'urgent_alert', 'messages', NEW.id, LEFT(v_message, 500),
    CASE WHEN v_notificou > 0 THEN 'notificado' ELSE 'sem_destinatario' END
  );

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  -- Um alerta jamais pode derrubar a gravação da mensagem.
  RETURN NEW;
END;
$fn$;

COMMENT ON FUNCTION zapp_history.alert_urgent_order_via_bitrix() IS
  'Substitui o alerta via Bitrix: grava notificação nativa (action_required) para o dono ativo da empresa ou, se ele não existir, para os admins, com link para /empresas/<id>. Mantido o nome por compatibilidade histórica.';

-- Garante o trigger (recria com a definição atual).
DROP TRIGGER IF EXISTS trg_urgent_order_alert ON zapp_history.messages;
CREATE TRIGGER trg_urgent_order_alert
  AFTER UPDATE ON zapp_history.messages
  FOR EACH ROW
  EXECUTE FUNCTION zapp_history.alert_urgent_order_via_bitrix();

-- =============================================================================
-- Rollback:
--   DROP TRIGGER IF EXISTS trg_urgent_order_alert ON zapp_history.messages;
--   (o corpo anterior só registrava em async_request_log; restaurar pela
--    migration 20261207261000_recupera_funcoes_somente_producao.sql se preciso)
-- =============================================================================
