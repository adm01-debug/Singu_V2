-- =============================================================================
-- Substitui o alerta de pedido urgente do Bitrix por notificação nativa
--
-- O que existia (função zapp_history.alert_urgent_order_via_bitrix, presa ao
-- trigger trg_urgent_order_alert em zapp_history.messages):
--   * O corpo nao chama o Bitrix — o proprio comentario admite: "a chamada
--     efetiva pro bitrix proxy precisaria de auth/configs do bitrix, entao
--     registramos como notification_pending". O alerta nunca saia.
--   * O destino era zapp_history.async_request_log com status
--     'urgent_pending_notification'. Nenhuma tela le esse status: zero linhas
--     em producao desde sempre.
--
-- Por que o gatilho mudou de tabela:
--   * zapp_history.messages NUNCA recebe linha. Em producao (23/12) tem 0
--     linhas contra 82048 em public.whatsapp_messages. Nenhuma edge function
--     escreve em zapp_history: zapp-messages-sync so LE. O schema inteiro e
--     um pipeline morto; um gatilho preso nele jamais dispara.
--   * O sentimento real do WhatsApp e gravado pelo evolution-webhook em
--     public.interactions (messages.ts:217-226, campo `sentiment`), e ja e
--     consumido pela UI (objection-examples-buckets.ts:32,
--     AdvancedAnalyticsTab.tsx:295).
--
-- O que passa a existir:
--   * Interacao de WhatsApp marcada como 'negative' vira notificacao no
--     sistema do vendedor dono da empresa (companies.user_id), com link
--     direto para a empresa.
--   * Sem empresa ou sem dono ativo, cai para os usuarios com papel admin,
--     para nao ficar orfao.
--   * Deduplicacao por (user_id, entity_type, entity_id): reprocessar a
--     mesma interacao nao duplica o aviso.
--
-- Idempotente: pode rodar quantas vezes for preciso.
-- Rollback documentado no fim.
-- =============================================================================

-- O gatilho antigo apontava para uma tabela que nunca recebe linhas.
DROP TRIGGER IF EXISTS trg_urgent_order_alert ON zapp_history.messages;

CREATE OR REPLACE FUNCTION public.alert_negative_whatsapp_via_bitrix()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  v_company   uuid;
  v_dono      uuid;
  v_owners    uuid[];
  v_titulo    text;
  v_resumo    text;
  v_action    text;
BEGIN
  IF NEW.type IS DISTINCT FROM 'whatsapp' THEN
    RETURN NEW;
  END IF;
  IF lower(COALESCE(NEW.sentiment, '')) NOT IN ('negative', 'negativo', 'urgent', 'urgente') THEN
    RETURN NEW;
  END IF;

  v_company := NEW.company_id;

  v_resumo := format('%s%s', LEFT(COALESCE(NEW.title, 'Interacao'), 120),
                     COALESCE(E'\n' || LEFT(NEW.content, 200), ''));

  v_titulo := 'Cliente insatisfeito no WhatsApp';
  -- /whatsapp redireciona e perde a query; /empresas/:id e a tela onde o
  -- vendedor ve a empresa e o historico da conversa.
  v_action := CASE WHEN v_company IS NOT NULL
                   THEN '/empresas/' || v_company::text
                   ELSE '/interacoes?canal=whatsapp' END;

  -- 1) O vendedor dono da empresa — so se ele ainda existir em profiles.
  --    companies.user_id nao tem FK para profiles, entao ha empresa apontando
  --    para usuario ja apagado. Sem o JOIN, a notificacao estourava FK e o
  --    alerta sumia em silencio.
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
    -- 2) Sem dono ativo: administradores, para o cliente nao ficar sem resposta.
    SELECT COALESCE(array_agg(DISTINCT ur.user_id), '{}')
      INTO v_owners
      FROM public.user_roles ur
      JOIN public.profiles pr ON pr.id = ur.user_id
     WHERE ur.role = 'admin'
       AND COALESCE(pr.is_active, true);
  END IF;

  IF v_owners IS NOT NULL AND array_length(v_owners, 1) > 0 THEN
    INSERT INTO public.notifications (user_id, type, title, message, entity_type, entity_id, action_url)
    SELECT u, 'action_required', v_titulo, v_resumo, 'interaction', NEW.id, v_action
      FROM unnest(v_owners) AS t(u)
     WHERE NOT EXISTS (
       SELECT 1 FROM public.notifications n
        WHERE n.user_id = t.u
          AND n.entity_type = 'interaction'
          AND n.entity_id = NEW.id
     );
  END IF;

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  -- Um alerta jamais pode derrubar a gravacao da interacao.
  RETURN NEW;
END;
$fn$;

COMMENT ON FUNCTION public.alert_negative_whatsapp_via_bitrix() IS
  'Substitui o alerta via Bitrix: interacao de WhatsApp com sentimento negativo vira notificacao nativa (action_required) para o dono ativo da empresa ou, se ele nao existir, para os admins, com link para /empresas/<id>. Nome mantido por compatibilidade historica com o alerta que saia pelo Bitrix.';

-- Funcao de gatilho: nao deve ser chamavel por anon nem authenticated.
-- Sem REVOKE, o padrao do Postgres concede EXECUTE a PUBLIC e qualquer
-- visitante nao autenticado poderia dispara-la. Mesmo padrao das demais
-- funcoes de gatilho do projeto (handle_new_user, set_updated_at).
REVOKE ALL ON FUNCTION public.alert_negative_whatsapp_via_bitrix() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.alert_negative_whatsapp_via_bitrix() TO postgres, service_role;

DROP TRIGGER IF EXISTS trg_negative_whatsapp_alert ON public.interactions;
CREATE TRIGGER trg_negative_whatsapp_alert
  AFTER INSERT OR UPDATE OF sentiment ON public.interactions
  FOR EACH ROW
  EXECUTE FUNCTION public.alert_negative_whatsapp_via_bitrix();

-- =============================================================================
-- Rollback:
--   DROP TRIGGER IF EXISTS trg_negative_whatsapp_alert ON public.interactions;
--   DROP FUNCTION IF EXISTS public.alert_negative_whatsapp_via_bitrix();
--   (o gatilho antigo em zapp_history.messages so registrava em
--    async_request_log; restaurar pela
--    migration 20261207261000_recupera_funcoes_somente_producao.sql se preciso)
-- =============================================================================
