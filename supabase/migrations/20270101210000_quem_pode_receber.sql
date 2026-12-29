-- Uma regra só para todo envio comercial: este contato pode receber por este canal? (coordenador, 27/12/2026)
--
--   * Sair do e-mail bloqueia só o e-mail. PARAR no WhatsApp bloqueia WhatsApp e SMS.
--   * "Não quero contato" e pedido de apagamento no site bloqueiam tudo que é comercial, já enquanto ninguém confirmou.
--   * Revogar o tratamento de dados pessoais bloqueia tudo que é comercial.
--   * Autorização nova e explícita reabre só o canal dela, a partir da data dela. Os dados pessoais, só com autorização própria.
--   * O pedido vale para a pessoa em todos os canais que ele alcança, e para outro cadastro com o mesmo endereço só naquele endereço:
--     mesmo e-mail, no e-mail; mesmo telefone, no WhatsApp e no SMS. Telefone é dividido entre colegas; a autorização é só de quem deu.
-- O registro de consentimento passa a ser lido por quem vê o contato e gravado por quem pode editá-lo, com a data do servidor.
-- A saída pelo SMS deixa de poder ser trocada ou apagada por quem a gravou.
-- Mensagem de pedido em andamento não passa por aqui. A reserva de envio das sequências de e-mail passa a respeitar.

SET lock_timeout TO '5s';

-- As buscas por número da função abaixo, com a mesma expressão: sem isto cada contato de um lote relê a tabela inteira.
CREATE INDEX IF NOT EXISTS idx_contact_phones_chave_sem_zero ON public.contact_phones
  (public.whatsapp_phone_key(ltrim(regexp_replace(numero_normalizado::text, '\D', '', 'g'), '0')));
CREATE INDEX IF NOT EXISTS idx_sms_opt_outs_chave_numero ON public.sms_opt_outs
  (public.whatsapp_phone_key(ltrim(regexp_replace(phone_number, '\D', '', 'g'), '0')));
CREATE INDEX IF NOT EXISTS idx_sms_opt_outs_chave_telefone ON public.sms_opt_outs
  (public.whatsapp_phone_key(ltrim(regexp_replace(phone, '\D', '', 'g'), '0')));
CREATE INDEX IF NOT EXISTS idx_sms_opt_outs_contato ON public.sms_opt_outs (contact_id);

CREATE OR REPLACE FUNCTION public.fn_contato_bloqueio_de_envio(p_contact_id uuid, p_canal text)
RETURNS text
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  -- o contato e todo cadastro com o mesmo endereço deste canal
  v_ids uuid[];
  v_numeros text[];
  v_reabriu timestamptz;
  v_tipos text[];
BEGIN
  IF p_canal IS NULL OR p_canal NOT IN ('email', 'whatsapp', 'sms') THEN
    RAISE EXCEPTION 'Canal desconhecido: %', coalesce(p_canal, '(vazio)') USING ERRCODE = '22023';
  END IF;
  IF p_canal = 'email' THEN
    v_ids := ARRAY(SELECT p_contact_id UNION SELECT o.contact_id FROM public.contact_emails m JOIN public.contact_emails o ON lower(o.email::text) = lower(m.email::text) WHERE m.contact_id = p_contact_id);
  ELSE
    -- o zero da ligação interurbana, na frente do número, não conta
    v_numeros := ARRAY(SELECT DISTINCT k FROM public.contact_phones t CROSS JOIN LATERAL public.whatsapp_phone_key(ltrim(regexp_replace(t.numero_normalizado::text, '\D', '', 'g'), '0')) k WHERE t.contact_id = p_contact_id AND k IS NOT NULL);
    v_ids := ARRAY(SELECT p_contact_id UNION SELECT t.contact_id FROM public.contact_phones t WHERE public.whatsapp_phone_key(ltrim(regexp_replace(t.numero_normalizado::text, '\D', '', 'g'), '0')) = ANY (v_numeros));
  END IF;

  -- dados pessoais: a revogação fecha tudo até que este contato autorize de novo. Autorização com data futura não vale
  IF EXISTS (SELECT 1 FROM public.crm_consent_audit_logs l WHERE l.contact_id = ANY (v_ids) AND l.consent_type = 'dados_pessoais' AND l.status = 'revoked'
       AND l.created_at >= coalesce((SELECT max(g.created_at) FROM public.crm_consent_audit_logs g WHERE g.contact_id = p_contact_id AND g.consent_type = 'dados_pessoais' AND g.status = 'granted' AND g.created_at <= now()), '-infinity')) THEN
    RETURN 'dados_pessoais_revogados';
  END IF;

  -- autorização deste canal, dada para este contato. Reabre o que foi pedido antes dela
  v_reabriu := (SELECT max(l.created_at) FROM public.crm_consent_audit_logs l WHERE l.contact_id = p_contact_id AND l.consent_type = 'marketing_' || p_canal AND l.status = 'granted' AND l.created_at <= now());

  IF EXISTS (SELECT 1 FROM public.contato_nao_contatar n WHERE n.contact_id = ANY (v_ids) AND n.situacao IN ('valendo', 'a_confirmar') AND n.pedido_em >= coalesce(v_reabriu, '-infinity')) THEN
    RETURN 'pediu_para_nao_receber';
  END IF;

  v_tipos := CASE p_canal WHEN 'email' THEN ARRAY['marketing_email'] ELSE ARRAY['marketing_whatsapp', 'marketing_sms'] END;
  IF EXISTS (SELECT 1 FROM public.crm_consent_audit_logs l WHERE l.contact_id = ANY (v_ids) AND l.status = 'revoked' AND l.consent_type = ANY (v_tipos) AND l.created_at >= coalesce(v_reabriu, '-infinity')) THEN
    RETURN 'saiu_deste_canal';
  END IF;
  IF p_canal <> 'email' AND EXISTS (SELECT 1 FROM public.sms_opt_outs o WHERE o.opted_out_at >= coalesce(v_reabriu, '-infinity')
       AND (o.contact_id = ANY (v_ids) OR public.whatsapp_phone_key(ltrim(regexp_replace(o.phone_number, '\D', '', 'g'), '0')) = ANY (v_numeros)
         OR public.whatsapp_phone_key(ltrim(regexp_replace(o.phone, '\D', '', 'g'), '0')) = ANY (v_numeros))) THEN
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

-- registro de consentimento: lê quem vê o contato; grava quem pode editar o contato, em seu nome e com a data do servidor
DROP POLICY IF EXISTS "Users can insert their own consent logs" ON public.crm_consent_audit_logs;
DROP POLICY IF EXISTS crm_consent_audit_logs_criar ON public.crm_consent_audit_logs;
CREATE POLICY crm_consent_audit_logs_criar ON public.crm_consent_audit_logs FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid()) AND created_at = now() AND public.fn_contato_editavel(contact_id));
DROP POLICY IF EXISTS crm_consent_audit_logs_ver ON public.crm_consent_audit_logs;
CREATE POLICY crm_consent_audit_logs_ver ON public.crm_consent_audit_logs FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_id));

-- saída pelo SMS: quem gravou continua vendo e gravando, com a data do servidor; não troca nem apaga
DROP POLICY IF EXISTS "Users manage own SMS opt-outs" ON public.sms_opt_outs;
DROP POLICY IF EXISTS "Users can delete own" ON public.sms_opt_outs;
DROP POLICY IF EXISTS "Users can update own" ON public.sms_opt_outs;
DROP POLICY IF EXISTS "Users can insert own" ON public.sms_opt_outs;
CREATE POLICY "Users can insert own" ON public.sms_opt_outs FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid()) AND opted_out_at = now());

RESET lock_timeout;

-- DOWN MIGRATION (manual): recriar reserve_sequence_email_send a partir da última migration anterior que a define e só então
-- DROP FUNCTION IF EXISTS public.contatos_bloqueados_para_envio(uuid[], text), public.fn_contato_bloqueio_de_envio(uuid, text);
-- DROP POLICY IF EXISTS crm_consent_audit_logs_criar ON public.crm_consent_audit_logs;
-- DROP POLICY IF EXISTS crm_consent_audit_logs_ver ON public.crm_consent_audit_logs;
-- CREATE POLICY "Users can insert their own consent logs" ON public.crm_consent_audit_logs FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = user_id);
-- DROP POLICY IF EXISTS "Users can insert own" ON public.sms_opt_outs;
-- CREATE POLICY "Users can insert own" ON public.sms_opt_outs FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) = user_id);
-- CREATE POLICY "Users manage own SMS opt-outs" ON public.sms_opt_outs FOR ALL TO authenticated USING ((SELECT auth.uid()) = user_id) WITH CHECK ((SELECT auth.uid()) = user_id);
-- CREATE POLICY "Users can delete own" ON public.sms_opt_outs FOR DELETE TO authenticated USING ((SELECT auth.uid()) = user_id);
-- CREATE POLICY "Users can update own" ON public.sms_opt_outs FOR UPDATE TO authenticated USING ((SELECT auth.uid()) = user_id) WITH CHECK ((SELECT auth.uid()) = user_id);
