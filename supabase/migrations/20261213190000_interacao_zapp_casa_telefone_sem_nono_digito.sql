-- ============================================================================
-- Evento 35 (interacao.registrada, Zapp_Web_V2 -> Singu): a interacao do Zapp
-- passa a achar o contato quando o telefone chega sem o nono digito.
--
-- Causa (medida em 13/12/2026, so leitura):
--   * O Zapp manda o telefone do WhatsApp como esta no contato dele. Para
--     celular antigo isso e 55 + DDD + 8 digitos (ex.: 55 47 9926-3247), sem o
--     nono digito.
--   * O Singu guarda o celular com o nono digito: contact_phones tem 18.849
--     numeros com 11 digitos em numero_normalizado e 2.529 com 10.
--   * sync_interaction_from_zapp so compara o numero exato (numero_normalizado,
--     numero_e164 e numero). Sem o nono digito nao casa e devolve
--     {synced:false, reason:'contact_not_found'}; o Zapp grava
--     CRM_CONTACT_NOT_FOUND e o item vai para dead_letter.
--   * Dos 16 itens reais da fila do Zapp, 5 so casam com o nono digito.
--
-- O que muda:
--   * Mesmo corpo de producao. So entra um passo novo DEPOIS das buscas exatas
--     de hoje (contact_phones e depois company_phones): se nada casou, procura
--     em contact_phones pela chave canonica public.whatsapp_phone_key (DDD + 8
--     ultimos digitos, sem +55 e sem o nono digito; a mesma chave que
--     ingest_zapp_whatsapp_messages ja usa desde 20261207090000).
--   * O passo novo so aceita quando a chave aponta para UM contato ativo
--     (deleted_at IS NULL). Dois ou mais contatos = ambiguo = nao casa, e o
--     retorno continua contact_not_found. Nada e atribuido por palpite.
--   * Nao cria nem altera contato ou telefone. Nao muda assinatura, SECURITY
--     INVOKER, search_path nem grants (CREATE OR REPLACE mantem a ACL).
--
-- Idempotente (CREATE OR REPLACE). Pre-condicao: whatsapp_phone_key existe.
-- Reversao: ver rodape.
-- ============================================================================

DO $pre$
BEGIN
  IF to_regprocedure('public.whatsapp_phone_key(text)') IS NULL THEN
    RAISE EXCEPTION 'pre-condicao: public.whatsapp_phone_key(text) ausente (aplicar 20261207090000 antes)';
  END IF;
END
$pre$;

CREATE OR REPLACE FUNCTION public.sync_interaction_from_zapp(p_phone text, p_channel text DEFAULT 'whatsapp'::text, p_direction text DEFAULT 'inbound'::text, p_assunto text DEFAULT NULL::text, p_resumo text DEFAULT NULL::text, p_conteudo text DEFAULT NULL::text, p_sentiment text DEFAULT 'neutral'::text, p_message_count integer DEFAULT 0, p_duration_seconds integer DEFAULT NULL::integer, p_agent_name text DEFAULT NULL::text, p_zapp_conversation_id text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_clean TEXT;
  v_contact_id UUID;
  v_company_id UUID;
  v_interaction_id UUID;
  v_new_score INT;
  v_rfm_result JSONB;
  v_phone_key TEXT;
  v_key_matches INT;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  v_clean := regexp_replace(p_phone, '[^0-9]', '', 'g');
  IF length(v_clean) >= 12 AND v_clean LIKE '55%' THEN
    v_clean := substring(v_clean FROM 3);
  END IF;

  SELECT cp.contact_id INTO v_contact_id
  FROM contact_phones cp
  WHERE cp.numero_normalizado = v_clean OR cp.numero_e164 = '+55' || v_clean OR cp.numero = v_clean
  LIMIT 1;

  IF v_contact_id IS NULL THEN
    SELECT cph.company_id INTO v_company_id
    FROM company_phones cph
    WHERE cph.numero_normalizado = v_clean OR cph.numero_e164 = '+55' || v_clean OR cph.numero = v_clean
    LIMIT 1;
    IF v_company_id IS NOT NULL THEN
      SELECT c.id INTO v_contact_id
      FROM contacts c WHERE c.company_id = v_company_id AND c.deleted_at IS NULL
      ORDER BY c.created_at ASC LIMIT 1;
    END IF;
  ELSE
    SELECT c.company_id INTO v_company_id
    FROM contacts c WHERE c.id = v_contact_id;
  END IF;

  -- Telefone sem o nono digito (ou com ele, quando o Singu guardou sem): casa
  -- pela chave DDD + 8 ultimos digitos, so quando ela aponta para UM contato.
  IF v_contact_id IS NULL THEN
    v_phone_key := public.whatsapp_phone_key(p_phone);
    IF v_phone_key IS NOT NULL THEN
      SELECT count(DISTINCT cp.contact_id), (array_agg(DISTINCT cp.contact_id))[1]
      INTO v_key_matches, v_contact_id
      FROM contact_phones cp
      JOIN contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
      WHERE public.whatsapp_phone_key(cp.numero_normalizado) = v_phone_key;
      IF v_key_matches = 1 THEN
        SELECT c.company_id INTO v_company_id
        FROM contacts c WHERE c.id = v_contact_id;
      ELSE
        v_contact_id := NULL;
      END IF;
    END IF;
  END IF;

  IF v_contact_id IS NULL THEN
    RETURN jsonb_build_object('synced', false, 'reason', 'contact_not_found', 'phone', p_phone);
  END IF;

  IF p_zapp_conversation_id IS NOT NULL THEN
    IF EXISTS (
      SELECT 1 FROM interactions WHERE external_id = p_zapp_conversation_id AND source_system = 'zapp-web'
    ) THEN
      RETURN jsonb_build_object('synced', false, 'reason', 'duplicate', 'external_id', p_zapp_conversation_id);
    END IF;
  END IF;

  INSERT INTO interactions (
    contact_id, company_id, channel, direction, status,
    assunto, resumo, conteudo, sentiment,
    data_interacao, duracao_segundos,
    external_id, source_system,
    type, title, content,
    metadata
  ) VALUES (
    v_contact_id, v_company_id, p_channel, p_direction, 'concluido',
    COALESCE(p_assunto, 'Conversa via WhatsApp'),
    p_resumo, p_conteudo, p_sentiment,
    NOW(), p_duration_seconds,
    p_zapp_conversation_id, 'zapp-web',
    p_channel, COALESCE(p_assunto, 'Conversa WhatsApp'), p_conteudo,
    jsonb_build_object('message_count', p_message_count, 'agent_name', p_agent_name, 'synced_at', NOW())
  )
  RETURNING id INTO v_interaction_id;

  -- Recalculate relationship score
  BEGIN
    v_new_score := calculate_relationship_score(v_contact_id);
    UPDATE contacts SET relationship_score = v_new_score, updated_at = NOW()
    WHERE id = v_contact_id;
  EXCEPTION WHEN OTHERS THEN v_new_score := NULL;
  END;

  -- Recalculate RFM if company exists
  IF v_company_id IS NOT NULL THEN
    BEGIN
      v_rfm_result := recalculate_rfm_for_company(v_company_id);
    EXCEPTION WHEN OTHERS THEN v_rfm_result := NULL;
    END;
  END IF;

  RETURN jsonb_build_object(
    'synced', true,
    'interaction_id', v_interaction_id,
    'contact_id', v_contact_id,
    'company_id', v_company_id,
    'new_relationship_score', v_new_score,
    'rfm_update', v_rfm_result
  );
END;
$function$;

-- ============================================================================
-- Reversao: reexecutar o bloco "CREATE OR REPLACE FUNCTION
-- public.sync_interaction_from_zapp" de 20261207240000_recupera_corpos_de_producao.sql
-- (corpo identico a este, sem o passo da chave DDD + 8 ultimos digitos).
-- Nenhum dado muda na ida nem na volta.
-- ============================================================================
