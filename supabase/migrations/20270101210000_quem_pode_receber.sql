-- Uma regra só para todo envio comercial: este contato pode receber por este canal? (coordenador, 27/12/2026)
--
--   * Sair do e-mail bloqueia só o e-mail. PARAR no WhatsApp bloqueia WhatsApp e SMS.
--   * "Não quero contato" e pedido de apagamento no site bloqueiam tudo que é comercial, já enquanto ninguém confirmou.
--   * Revogar o tratamento de dados pessoais bloqueia tudo que é comercial.
--   * Autorização nova e explícita reabre só o canal dela, a partir da data dela. Os dados pessoais, só com autorização própria.
--   * O pedido vale para o telefone e o e-mail, em qualquer cadastro que tenha o mesmo.
-- Mensagem de pedido em andamento não passa por aqui. A reserva de envio das sequências de e-mail passa a respeitar.

SET lock_timeout TO '5s';

CREATE OR REPLACE FUNCTION public.fn_contato_bloqueio_de_envio(p_contact_id uuid, p_canal text)
RETURNS text
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  -- o contato e todo cadastro com o mesmo telefone ou e-mail
  v_ids uuid[];
  v_numeros text[];
  v_reabriu timestamptz;
  v_tipos text[];
BEGIN
  IF p_canal IS NULL OR p_canal NOT IN ('email', 'whatsapp', 'sms') THEN
    RAISE EXCEPTION 'Canal desconhecido: %', coalesce(p_canal, '(vazio)') USING ERRCODE = '22023';
  END IF;
  v_numeros := ARRAY(SELECT DISTINCT k FROM public.contact_phones t CROSS JOIN LATERAL public.whatsapp_phone_key(t.numero_normalizado::text) k WHERE t.contact_id = p_contact_id AND k IS NOT NULL);
  v_ids := ARRAY(SELECT p_contact_id
     UNION SELECT t.contact_id FROM public.contact_phones t WHERE public.whatsapp_phone_key(t.numero_normalizado::text) = ANY (v_numeros)
     UNION SELECT o.contact_id FROM public.contact_emails m JOIN public.contact_emails o ON lower(o.email::text) = lower(m.email::text) WHERE m.contact_id = p_contact_id);

  -- dados pessoais: vale a última decisão
  IF (SELECT l.status FROM public.crm_consent_audit_logs l WHERE l.contact_id = ANY (v_ids) AND l.consent_type = 'dados_pessoais' ORDER BY l.created_at DESC, l.status = 'revoked' DESC LIMIT 1) = 'revoked' THEN
    RETURN 'dados_pessoais_revogados';
  END IF;

  -- autorização deste canal, dada para este contato. Reabre o que foi pedido antes dela
  v_reabriu := (SELECT max(l.created_at) FROM public.crm_consent_audit_logs l WHERE l.contact_id = p_contact_id AND l.consent_type = 'marketing_' || p_canal AND l.status = 'granted');

  IF EXISTS (SELECT 1 FROM public.contato_nao_contatar n WHERE n.contact_id = ANY (v_ids) AND n.situacao IN ('valendo', 'a_confirmar') AND n.pedido_em >= coalesce(v_reabriu, '-infinity')) THEN
    RETURN 'pediu_para_nao_receber';
  END IF;

  v_tipos := CASE p_canal WHEN 'email' THEN ARRAY['marketing_email'] ELSE ARRAY['marketing_whatsapp', 'marketing_sms'] END;
  IF EXISTS (SELECT 1 FROM public.crm_consent_audit_logs l WHERE l.contact_id = ANY (v_ids) AND l.status = 'revoked' AND l.consent_type = ANY (v_tipos) AND l.created_at >= coalesce(v_reabriu, '-infinity')) THEN
    RETURN 'saiu_deste_canal';
  END IF;
  IF p_canal <> 'email' AND EXISTS (SELECT 1 FROM public.sms_opt_outs o WHERE o.opted_out_at >= coalesce(v_reabriu, '-infinity')
       AND (o.contact_id = ANY (v_ids) OR public.whatsapp_phone_key(o.phone_number) = ANY (v_numeros) OR public.whatsapp_phone_key(o.phone) = ANY (v_numeros))) THEN
    RETURN 'saiu_deste_canal';
  END IF;
  RETURN NULL;
END;
$fn$;
COMMENT ON FUNCTION public.fn_contato_bloqueio_de_envio(uuid, text) IS
  'Por que este contato não pode receber mensagem comercial por este canal (email, whatsapp, sms). Nulo = pode. Todo envio comercial pergunta aqui.';

-- Para quem envia em lote: só os que não podem, com o motivo.
CREATE OR REPLACE FUNCTION public.contatos_bloqueados_para_envio(p_contact_ids uuid[], p_canal text)
RETURNS TABLE (contact_id uuid, motivo text)
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT x.id, x.motivo FROM (SELECT i AS id, public.fn_contato_bloqueio_de_envio(i, p_canal) AS motivo FROM (SELECT DISTINCT unnest(p_contact_ids) AS i) d) x WHERE x.motivo IS NOT NULL
$fn$;

CREATE OR REPLACE FUNCTION public.reserve_sequence_email_send(p_enrollment_id uuid, p_user_id uuid, p_step_id uuid, p_current_step integer, p_token uuid, p_step_order integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
  enrollment public.sequence_enrollments;
  contact public.contacts;
  inserted uuid;
BEGIN
  IF current_user <> 'service_role' THEN
    RAISE EXCEPTION 'Reserva exclusiva do serviço' USING ERRCODE = '42501';
  END IF;
  IF p_token IS NULL THEN RAISE EXCEPTION 'Reserva obrigatória' USING ERRCODE = '22023'; END IF;
  SELECT c.* INTO contact FROM public.contacts c
  JOIN public.sequence_enrollments e ON e.contact_id = c.id
  WHERE e.id = p_enrollment_id AND e.user_id = p_user_id
    AND c.user_id = p_user_id AND c.deleted_at IS NULL FOR SHARE OF c;
  -- quem pediu para não receber não é mais destinatário: a inscrição pausa, como já faz com contato arquivado
  IF NOT FOUND OR NULLIF(btrim(contact.email), '') IS NULL OR public.fn_contato_bloqueio_de_envio(contact.id, 'email') IS NOT NULL THEN
    RAISE EXCEPTION 'Contato indisponível para envio' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO enrollment FROM public.sequence_enrollments
  WHERE id = p_enrollment_id AND user_id = p_user_id FOR UPDATE;
  IF NOT FOUND OR enrollment.status <> 'active' OR enrollment.current_step <> p_current_step
    OR enrollment.contact_id IS DISTINCT FROM contact.id
    OR enrollment.next_action_at IS NULL OR enrollment.next_action_at > now() THEN
    RETURN NULL;
  END IF;
  PERFORM 1 FROM public.sequence_steps step JOIN public.sequences sequence ON sequence.id = step.sequence_id
  WHERE step.id = p_step_id AND step.sequence_id = enrollment.sequence_id
    AND step.user_id = p_user_id AND step.channel = 'email'
    AND step.step_order = p_step_order AND step.step_order > p_current_step
    AND sequence.user_id = p_user_id AND sequence.status = 'active' FOR SHARE OF sequence;
  IF NOT FOUND THEN RAISE EXCEPTION 'Etapa indisponível para envio' USING ERRCODE = '42501'; END IF;
  INSERT INTO public.sequence_email_reservations(contact_id, enrollment_id, user_id, token, step_id, current_step, step_order)
  VALUES (contact.id, enrollment.id, p_user_id, p_token, p_step_id, p_current_step, p_step_order)
  ON CONFLICT DO NOTHING RETURNING token INTO inserted;
  IF inserted IS NULL THEN RETURN NULL; END IF;
  RETURN jsonb_build_object('id', contact.id, 'user_id', contact.user_id, 'first_name', contact.first_name,
    'last_name', contact.last_name, 'email', contact.email, 'token', inserted);
END;
$function$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_contato_bloqueio_de_envio(uuid, text)', 'contatos_bloqueados_para_envio(uuid[], text)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual): recriar reserve_sequence_email_send a partir da última migration anterior que a define e só então
-- DROP FUNCTION IF EXISTS public.contatos_bloqueados_para_envio(uuid[], text), public.fn_contato_bloqueio_de_envio(uuid, text);
