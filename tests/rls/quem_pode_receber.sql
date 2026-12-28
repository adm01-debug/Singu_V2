-- Quem pode receber mensagem comercial, por canal (migration 20270101210000).
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'recebe.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'recebe.example.invalid'), updated_at = now();

-- os três canais, numa linha: e-mail / WhatsApp / SMS
CREATE FUNCTION pg_temp.canais(p_contato uuid) RETURNS text LANGUAGE sql AS $$
  SELECT concat_ws(' ', coalesce(public.fn_contato_bloqueio_de_envio(p_contato, 'email'), 'pode'), coalesce(public.fn_contato_bloqueio_de_envio(p_contato, 'whatsapp'), 'pode'), coalesce(public.fn_contato_bloqueio_de_envio(p_contato, 'sms'), 'pode')) $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  v uuid := gen_random_uuid(); a uuid; b uuid; c uuid; d uuid; e uuid; f uuid; seq uuid; etapa uuid; ins uuid; r text;
  p constant text := 'pode'; saiu constant text := 'saiu_deste_canal'; nao constant text := 'pediu_para_nao_receber'; dados constant text := 'dados_pessoais_revogados';
BEGIN
  INSERT INTO auth.users(id, email) VALUES (v, 'v@recebe.example.invalid');
  UPDATE public.profiles SET is_active = true WHERE id = v;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (v, 'A', 'x') RETURNING id INTO a;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (v, 'B', 'x') RETURNING id INTO b;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (v, 'C', 'x') RETURNING id INTO c;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (v, 'D', 'x') RETURNING id INTO d;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (v, 'E', 'x') RETURNING id INTO e;
  INSERT INTO public.contacts(user_id, first_name, last_name) VALUES (v, 'F', 'x') RETURNING id INTO f;
  -- B tem o celular do A (com 55 e sem o nono dígito); C tem o e-mail do A
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (a, '20991110001', '20991110001'), (b, '552091110001', '552091110001'), (d, '20991110004', '20991110004');
  INSERT INTO public.contact_emails(contact_id, email) VALUES (a, 'a@recebe.example.invalid'), (c, 'A@Recebe.example.invalid'), (f, 'f@recebe.example.invalid');
  PERFORM pg_temp.confere('sem pedido', pg_temp.canais(a), concat_ws(' ', p, p, p));

  -- sair do e-mail: só o e-mail, também no cadastro com o mesmo e-mail
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, a, 'marketing_email', 'revoked', now() - interval '10 days');
  PERFORM pg_temp.confere('saiu do e-mail', pg_temp.canais(a), concat_ws(' ', saiu, p, p));
  PERFORM pg_temp.confere('o mesmo e-mail em outro cadastro', pg_temp.canais(c), concat_ws(' ', saiu, p, p));
  -- PARAR: WhatsApp e SMS, também no cadastro com o mesmo celular
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, a, 'marketing_whatsapp', 'revoked', now() - interval '9 days');
  PERFORM pg_temp.confere('PARAR', pg_temp.canais(a), concat_ws(' ', saiu, saiu, saiu));
  PERFORM pg_temp.confere('o mesmo celular em outro cadastro', pg_temp.canais(b), concat_ws(' ', saiu, saiu, saiu));
  -- autorização nova: só o canal dela, e só para quem autorizou
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, a, 'marketing_whatsapp', 'granted', now() - interval '5 days');
  PERFORM pg_temp.confere('autorizou o WhatsApp', pg_temp.canais(a), concat_ws(' ', saiu, p, saiu));
  PERFORM pg_temp.confere('o outro cadastro não autorizou', pg_temp.canais(b), concat_ws(' ', saiu, saiu, saiu));
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, a, 'marketing_whatsapp', 'revoked', now() - interval '2 days');
  PERFORM pg_temp.confere('e parou de novo', pg_temp.canais(a), concat_ws(' ', saiu, saiu, saiu));

  -- não quero contato: tudo, já sem confirmar; a autorização de um canal reabre só ele
  INSERT INTO public.contato_nao_contatar(contact_id, origem, referencia, pedido_em, situacao) VALUES (d, 'site', 'recebe-1', now() - interval '8 days', 'a_confirmar');
  PERFORM pg_temp.confere('não quero contato', pg_temp.canais(d), concat_ws(' ', nao, nao, nao));
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, d, 'marketing_email', 'granted', now() - interval '20 days');
  PERFORM pg_temp.confere('autorização antiga não reabre', pg_temp.canais(d), concat_ws(' ', nao, nao, nao));
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, d, 'marketing_email', 'granted', now() - interval '1 day');
  PERFORM pg_temp.confere('autorização nova reabre só o e-mail', pg_temp.canais(d), concat_ws(' ', p, nao, nao));
  UPDATE public.contato_nao_contatar SET situacao = 'nao_procede' WHERE referencia = 'recebe-1';
  PERFORM pg_temp.confere('pedido que não procede', pg_temp.canais(d), concat_ws(' ', p, p, p));

  -- dados pessoais: tudo, e autorizar um canal não basta
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, d, 'dados_pessoais', 'revoked', now() - interval '3 days');
  PERFORM pg_temp.confere('revogou os dados pessoais', pg_temp.canais(d), concat_ws(' ', dados, dados, dados));
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status, created_at) VALUES ('prova', v, d, 'dados_pessoais', 'granted', now() - interval '1 hour');
  PERFORM pg_temp.confere('autorizou de novo os dados pessoais', pg_temp.canais(d), concat_ws(' ', p, p, p));

  -- saída por SMS, só pelo número, sem ligação com o contato
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (e, '20991110005', '20991110005');
  INSERT INTO public.sms_opt_outs(user_id, phone_number, opted_out_at) VALUES (v, '+55 20 99111-0005', now());
  PERFORM pg_temp.confere('saiu pelo SMS', pg_temp.canais(e), concat_ws(' ', p, saiu, saiu));

  -- lote: só os que não podem
  PERFORM pg_temp.confere('lote', (SELECT string_agg(CASE x.contact_id WHEN a THEN 'A' WHEN b THEN 'B' WHEN d THEN 'D' WHEN e THEN 'E' END || '=' || x.motivo, ',' ORDER BY x.contact_id = a DESC, x.contact_id = b DESC) FROM public.contatos_bloqueados_para_envio(ARRAY[a, b, d, a], 'whatsapp') x), 'A=' || saiu || ',B=' || saiu);
  BEGIN
    PERFORM public.fn_contato_bloqueio_de_envio(a, 'carta');
    RAISE EXCEPTION 'aceitou canal desconhecido' USING ERRCODE = 'P0099';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  IF has_function_privilege('authenticated', 'public.fn_contato_bloqueio_de_envio(uuid, text)', 'EXECUTE') OR has_function_privilege('anon', 'public.contatos_bloqueados_para_envio(uuid[], text)', 'EXECUTE') THEN RAISE EXCEPTION 'porta aberta'; END IF;

  -- a sequência de e-mail reserva para quem pode e recusa quem saiu
  UPDATE public.contacts SET email = 'f@recebe.example.invalid' WHERE id = f;
  INSERT INTO public.sequences(user_id, name, status) VALUES (v, 'Seq', 'active') RETURNING id INTO seq;
  INSERT INTO public.sequence_steps(user_id, sequence_id, step_order, step_number, channel) VALUES (v, seq, 1, 1, 'email') RETURNING id INTO etapa;
  INSERT INTO public.sequence_enrollments(user_id, sequence_id, contact_id, status, current_step, next_action_at) VALUES (v, seq, f, 'active', 0, now() - interval '1 minute') RETURNING id INTO ins;
  SET LOCAL ROLE service_role;
  r := (SELECT public.reserve_sequence_email_send(ins, v, etapa, 0, gen_random_uuid(), 1)->>'email');
  RESET ROLE;
  PERFORM pg_temp.confere('reserva para quem pode', r, 'f@recebe.example.invalid');
  DELETE FROM public.sequence_email_reservations WHERE enrollment_id = ins;
  INSERT INTO public.crm_consent_audit_logs(source, user_id, contact_id, consent_type, status) VALUES ('prova', v, f, 'marketing_email', 'revoked');
  SET LOCAL ROLE service_role;
  BEGIN
    PERFORM public.reserve_sequence_email_send(ins, v, etapa, 0, gen_random_uuid(), 1);
    r := 'reservou';
  EXCEPTION WHEN insufficient_privilege THEN r := SQLERRM;
  END;
  RESET ROLE;
  PERFORM pg_temp.confere('sequência para quem saiu', r, 'Contato indisponível para envio');
END $prova$;
SELECT 'quem_pode_receber: OK' AS result;
ROLLBACK;
