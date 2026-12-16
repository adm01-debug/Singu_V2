-- ============================================================================
-- sync_interaction_from_zapp nunca recusa em definitivo (TAREFA do coordenador,
-- mural 2026-12-14 22:30; regra do dono: nenhuma interacao some).
--
-- Estado antes: telefone que nao existe no Singu devolvia
-- {synced:false, reason:'contact_not_found'}, o Zapp gravava CRM_CONTACT_NOT_FOUND
-- e o item ia para dead_letter. Medido no Zapp: 479 conversas mortas assim, 1
-- vinculo para 5.708 contatos.
--
-- O que muda:
--   1. Telefone sem contato no Singu nao perde a interacao: cria CADASTRO
--      PENDENTE (contato sem carteira definida pelo dono, origem WHATSAPP, tag
--      cadastro_pendente), grava o telefone em contact_phones, guarda a
--      interacao nele e abre tarefa de triagem para o responsavel pelo cadastro.
--      A juncao com o cliente existente continua sendo decisao da pessoa.
--   2. O retorno passa a dizer que o contato e pendente
--      (contact_pending: true) e devolve o id da tarefa de triagem. O Zapp
--      completa a fila em vez de matar o item.
--   3. Se nem isso for possivel (nenhum usuario ativo para receber o cadastro),
--      o motivo e RECUPERAVEL: {synced:false, reason:'contact_pending',
--      recoverable:true}. Nunca 'contact_not_found'.
--   4. Parametro novo p_contact_name (DEFAULT NULL): nome do WhatsApp para o
--      cadastro pendente. Chamada com 11 argumentos nomeados continua valida.
--   5. Busca exata de contact_phones deixa de casar contato excluido
--      (deleted_at IS NOT NULL) — igual ao passo da chave canonica.
--   6. Chave canonica (public.whatsapp_phone_key: DDD + 8 ultimos digitos) com
--      mais de um contato ativo = ambiguo: nao atribui por palpite, cria
--      cadastro pendente e registra os candidatos na tarefa de triagem.
--
-- Deduplicacao por telefone normalizado E.164 (a chave canonica cobre o nono
-- digito) e por external_id + source_system.
--
-- SECURITY INVOKER (como antes): o unico chamador e o service role do Zapp; o
-- corpo recusa qualquer chamada com auth.uid() definido.
-- Reversao: rodape.
-- ============================================================================

DO $pre$
BEGIN
  IF to_regprocedure('public.whatsapp_phone_key(text)') IS NULL THEN
    RAISE EXCEPTION 'pre-condicao: public.whatsapp_phone_key(text) ausente (aplicar 20261207090000 antes)';
  END IF;
END
$pre$;

-- A assinatura muda (entra p_contact_name). DROP + CREATE e obrigatorio: sem o
-- DROP, o CREATE deixaria DUAS sobrecargas e qual delas responde fica implicito.
--
-- O DROP e pelo NOME, nao por uma lista fixa de 11 tipos: producao ja tem a
-- sobrecarga de 12 argumentos (text x7 + integer x2 + text x3, com p_contact_name
-- no fim, recuperada por 20261207240000) e dropar so a de 11 deixava as duas no
-- ar -- o CREATE abortava com "function already exists with same argument types",
-- o ledger nunca saia de 20261210213000 e o gate de toda PR nascia vermelho
-- (runs 49709065300 e 49714834433). Nenhuma chamada posicional chega a 12
-- argumentos, entao dropar tudo o que se chama sync_interaction_from_zapp nao
-- quebra chamador: o CREATE abaixo e o unico que fica.
DO $drop$
DECLARE
  alvo record;
  assinatura text;
BEGIN
  FOR alvo IN
    SELECT p.oid
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'sync_interaction_from_zapp'
  LOOP
    assinatura := alvo.oid::regprocedure;
    EXECUTE format('DROP FUNCTION %s', assinatura);
    RAISE NOTICE 'sync_interaction_from_zapp: removida a sobrecarga %', assinatura;
  END LOOP;
END
$drop$;

CREATE FUNCTION public.sync_interaction_from_zapp(
  p_phone text,
  p_channel text DEFAULT 'whatsapp'::text,
  p_direction text DEFAULT 'inbound'::text,
  p_assunto text DEFAULT NULL::text,
  p_resumo text DEFAULT NULL::text,
  p_conteudo text DEFAULT NULL::text,
  p_sentiment text DEFAULT 'neutral'::text,
  p_message_count integer DEFAULT 0,
  p_duration_seconds integer DEFAULT NULL::integer,
  p_agent_name text DEFAULT NULL::text,
  p_zapp_conversation_id text DEFAULT NULL::text,
  p_contact_name text DEFAULT NULL::text
)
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
  v_candidates UUID[];
  v_ambiguous BOOLEAN := false;
  v_pending BOOLEAN := false;
  v_responsavel UUID;
  v_nome TEXT;
  v_task_id UUID;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  v_clean := regexp_replace(p_phone, '[^0-9]', '', 'g');
  IF length(v_clean) >= 12 AND v_clean LIKE '55%' THEN
    v_clean := substring(v_clean FROM 3);
  END IF;

  -- Repeticao da mesma conversa: ja guardada, nao duplica e nao e erro final.
  IF p_zapp_conversation_id IS NOT NULL THEN
    IF EXISTS (
      SELECT 1 FROM interactions WHERE external_id = p_zapp_conversation_id AND source_system = 'zapp-web'
    ) THEN
      RETURN jsonb_build_object('synced', false, 'reason', 'duplicate', 'external_id', p_zapp_conversation_id);
    END IF;
  END IF;

  SELECT cp.contact_id INTO v_contact_id
  FROM contact_phones cp
  JOIN contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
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
      SELECT count(DISTINCT cp.contact_id), array_agg(DISTINCT cp.contact_id)
      INTO v_key_matches, v_candidates
      FROM contact_phones cp
      JOIN contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
      WHERE public.whatsapp_phone_key(cp.numero_normalizado) = v_phone_key;
      IF v_key_matches = 1 THEN
        v_contact_id := v_candidates[1];
        SELECT c.company_id INTO v_company_id
        FROM contacts c WHERE c.id = v_contact_id;
      ELSE
        v_contact_id := NULL;
        v_ambiguous := v_key_matches > 1;
      END IF;
    END IF;
  END IF;

  -- Nenhum contato: cadastro pendente. A interacao fica guardada e a juncao
  -- com um cliente existente vira tarefa para a pessoa responsavel.
  IF v_contact_id IS NULL THEN
    SELECT p.id INTO v_responsavel
    FROM profiles p
    WHERE p.is_active IS TRUE
      AND EXISTS (SELECT 1 FROM user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
    ORDER BY p.created_at ASC NULLS LAST
    LIMIT 1;

    IF v_responsavel IS NULL THEN
      SELECT p.id INTO v_responsavel
      FROM profiles p
      WHERE p.is_active IS TRUE
      ORDER BY p.created_at ASC NULLS LAST
      LIMIT 1;
    END IF;

    IF v_responsavel IS NULL THEN
      -- Motivo RECUPERAVEL: o Zapp retenta quando houver responsavel ativo.
      RETURN jsonb_build_object(
        'synced', false,
        'reason', 'contact_pending',
        'recoverable', true,
        'contact_pending', true,
        'phone', p_phone
      );
    END IF;

    v_nome := NULLIF(btrim(COALESCE(p_contact_name, '')), '');

    INSERT INTO contacts (
      user_id, first_name, last_name, full_name, source, tags, notes,
      relationship_score, last_interaction_at
    ) VALUES (
      v_responsavel,
      COALESCE(v_nome, 'Contato Zapp'),
      '',
      v_nome,
      'WHATSAPP',
      ARRAY['cadastro_pendente'],
      LEFT('Cadastro pendente criado pela conversa encerrada no Zapp (WhatsApp). '
        || 'Telefone: +55' || v_clean
        || '. Triagem: juntar com o cliente existente (merge) ou completar o cadastro.', 1000),
      0,
      NOW()
    )
    RETURNING id INTO v_contact_id;

    INSERT INTO contact_phones (
      contact_id, numero, numero_normalizado, numero_e164,
      is_primary, is_whatsapp, is_verified, fonte, phone_type, observacao
    ) VALUES (
      v_contact_id,
      v_clean,
      v_clean,
      '+55' || v_clean,
      true,
      true,
      false,
      'zapp',
      'mobile',
      'Criado automaticamente pelo sync do Zapp em ' || NOW()::date
    )
    ON CONFLICT DO NOTHING;

    INSERT INTO tasks (
      user_id, contact_id, title, description, status, priority, task_type, due_date
    ) VALUES (
      v_responsavel,
      v_contact_id,
      'Cadastro pendente: ' || COALESCE(v_nome, '+55' || v_clean),
      LEFT('Conversa do WhatsApp encerrada no Zapp chegou para um telefone que nao existia no Singu. '
        || 'Telefone: +55' || v_clean
        || CASE WHEN v_ambiguous
             THEN '. ATENCAO: a chave canonica do numero casa com mais de um contato (' || array_to_string(v_candidates, ', ')
               || '); decidir com qual juntar.'
             ELSE '' END
        || CASE WHEN p_zapp_conversation_id IS NOT NULL
             THEN '. Conversa Zapp: ' || p_zapp_conversation_id ELSE '' END
        || '. Fazer: juntar com o cliente existente ou completar o cadastro.', 2000),
      'pendente',
      CASE WHEN v_ambiguous THEN 'alta' ELSE 'normal' END,
      'todo',
      CURRENT_DATE + 2
    )
    RETURNING id INTO v_task_id;

    v_pending := true;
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
    jsonb_build_object(
      'message_count', p_message_count,
      'agent_name', p_agent_name,
      'synced_at', NOW(),
      'contact_pending', v_pending,
      'ambiguous_phone', v_ambiguous,
      'phone', p_phone,
      'contact_name', p_contact_name,
      'triage_task_id', v_task_id
    )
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
    'rfm_update', v_rfm_result,
    'contact_pending', v_pending,
    'triage_task_id', v_task_id
  );
END;
$function$;

-- ACL na assinatura nova (11 argumentos, a mesma de 20261213190000): DROP + CREATE perde a antiga,
-- entao o grant e reconcedido aqui. Sem anon: este RPC nao esta entre as RPCs publicas e
-- tests/rls/functions_authenticated_allowlist.sql recusa anon em SECURITY DEFINER. O Zapp chama
-- pelo servidor (service_role); quem chama com JWT de usuario continua na allowlist de authenticated.
REVOKE ALL ON FUNCTION public.sync_interaction_from_zapp(
  text, text, text, text, text, text, text, integer, integer, text, text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.sync_interaction_from_zapp(
  text, text, text, text, text, text, text, integer, integer, text, text, text) FROM anon;
GRANT EXECUTE ON FUNCTION public.sync_interaction_from_zapp(
  text, text, text, text, text, text, text, integer, integer, text, text, text) TO authenticated, service_role;

COMMENT ON FUNCTION public.sync_interaction_from_zapp(
  text, text, text, text, text, text, text, integer, integer, text, text, text) IS
  'Recebe a conversa encerrada no Zapp. Nunca recusa em definitivo: telefone desconhecido vira cadastro pendente (tag cadastro_pendente) + tarefa de triagem; motivo recuperavel contact_pending so quando nao ha usuario ativo.';

-- ============================================================================
-- Reversao: aplicar de novo o bloco CREATE OR REPLACE de
-- 20261213190000_interacao_zapp_casa_telefone_sem_nono_digito.sql. Isso recria a
-- assinatura de 11 argumentos; o cadastro pendente deixa de ser criado, mas
-- nenhum contato, telefone, interacao ou tarefa ja gravados sao apagados.
-- ============================================================================
