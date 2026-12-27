-- Retirada de autorização e correção de dado do pedido que virou lead (migration 20270101130000):
--   1. cadastro que nasceu do lead: não contatar na hora, prazo some, outros sistemas avisados uma vez;
--   2. cadastro que já existia: só bloqueia depois que uma pessoa confirma;  3. retirada que chega antes do lead vale quando ele chega;
--   4. autorizou de novo depois: aviso atrasado não bloqueia;  5. "não foi ele" e nova retirada: a pergunta reabre;
--   6. correção fica pendente, vale a mais nova, e só confirma quem pode mexer no contato; nada se apaga;
--   7. correção antes do lead, repetida e inválida;  8. juntar cadastros leva o bloqueio junto;
--   9. quem provou o e-mail bloqueia na hora o cadastro achado por ele; pedido de apagamento fica registrado e nada se apaga.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'retira.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'retira.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.quem(p_uid uuid) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true),
         set_config('request.jwt.claims', CASE WHEN p_uid IS NULL THEN '{"role":"service_role"}'
           ELSE jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', 'aal1')::text END, true);
$$;
CREATE FUNCTION pg_temp.recebe(p_tipo text, p_captado text, p_dados jsonb) RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v uuid := gen_random_uuid();
BEGIN
  PERFORM pg_temp.quem(NULL);
  SET LOCAL ROLE service_role;
  PERFORM public.eventos_receber(v, p_tipo, 'prova', now(), jsonb_build_object('lead_captado_id', p_captado), p_dados || '{"origem_sistema":"site"}');
  RESET ROLE;
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.recebe_ids(p_tipo text, p_ids jsonb, p_dados jsonb) RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v uuid := gen_random_uuid();
BEGIN
  PERFORM pg_temp.quem(NULL);
  SET LOCAL ROLE service_role;
  PERFORM public.eventos_receber(v, p_tipo, 'prova', now(), p_ids, p_dados || '{"origem_sistema":"site"}');
  RESET ROLE;
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.lead(p_captado text, p_email text, p_em text DEFAULT '2026-12-27T13:00:00Z') RETURNS uuid LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_temp.recebe('lead.captado', p_captado, jsonb_build_object('captado_em', p_em, 'canal', 'formulario', 'nome', 'Prova Retira', 'email', p_email, 'aceita_contato', true));
  RETURN (SELECT lead_id FROM public.lead_entradas WHERE lead_captado_id = p_captado);
END $$;
CREATE FUNCTION pg_temp.retira(p_captado text, p_em text) RETURNS uuid LANGUAGE sql AS $$
  SELECT pg_temp.recebe('lead.consentimento.retirado', p_captado, jsonb_build_object('retirado_em', p_em)) $$;
CREATE FUNCTION pg_temp.corrige(p_captado text, p_id text, p_campo text, p_valor text, p_em text) RETURNS uuid LANGUAGE sql AS $$
  SELECT pg_temp.recebe('lead.dados.corrigidos', p_captado, jsonb_build_object('correcao_id', p_id, 'corrigido_em', p_em, 'campo', p_campo, 'valor_novo', p_valor)) $$;
-- Roda como a pessoa; devolve quantas linhas mudou, ou o código do erro.
CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text; n int;
BEGIN
  PERFORM pg_temp.quem(p_uid);
  SET LOCAL ROLE authenticated;
  BEGIN
    EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := n::text;
  EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM pg_temp.quem(NULL);
  RETURN v;
END $$;
-- O que saiu para os outros sistemas sobre um contato, em ordem: "recusado:cliente", "autorizado:colaborador"...
CREATE FUNCTION pg_temp.avisos(p_contato uuid) RETURNS text[] LANGUAGE sql AS $$
  SELECT coalesce(array_agg((f.dados->>'situacao') || ':' || (f.dados->>'origem') ORDER BY f.id), '{}')
    FROM public.evento_publicacao_falha f WHERE f.tipo = 'singu.consentimento.alterado' AND f.ids->>'singu_contato_id' = p_contato::text $$;

DO $prova$
DECLARE
  g uuid := gen_random_uuid(); v uuid := gen_random_uuid(); o uuid := gen_random_uuid();
  ct uuid; ct2 uuid; l uuid; l2 uuid; c uuid; ev uuid; k uuid; r record; t text; n int;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data)
  SELECT u, u || '@retira.example.invalid', '{"first_name":"Prova","last_name":"Retira"}' FROM unnest(ARRAY[g, v, o]) u;
  INSERT INTO public.profiles(id, email, full_name, is_active)
  SELECT u, u || '@retira.example.invalid', nm, true FROM (VALUES (g, 'Gestor'), (v, 'Vendedor'), (o, 'Outro')) t(u, nm)
  ON CONFLICT (id) DO UPDATE SET is_active = true, full_name = EXCLUDED.full_name;
  INSERT INTO public.user_roles(user_id, role) VALUES (g, 'manager'), (v, 'salesperson'), (o, 'salesperson') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor) VALUES (987650001, 'Vendedor', true), (987650002, 'Outro', true);
  UPDATE public.profiles p SET bitrix_user_id = x.b FROM (VALUES (v, 987650001), (o, 987650002)) x(u, b) WHERE p.id = x.u;
  -- a transação da prova é uma só: o contato antigo precisa de data antiga para não parecer nascido do lead
  INSERT INTO public.contacts(user_id, first_name, last_name, created_at) VALUES (v, 'Prova', 'Antiga', now() - interval '90 days') RETURNING id INTO ct;
  INSERT INTO public.contact_emails(contact_id, email, is_primary) VALUES (ct, 'antiga@retira.example.invalid', true);
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado, is_primary) VALUES (ct, '20990000001', '20990000001', true);

  -- 1. nasceu do lead
  l := pg_temp.lead('ret-1', 'nova@retira.example.invalid');
  SELECT contact_id INTO c FROM public.leads WHERE id = l;
  IF (SELECT prazo_em FROM public.lead_entradas WHERE lead_id = l) IS NULL OR public.fn_contato_nao_contatar(c) THEN RAISE EXCEPTION 'antes da retirada já estava parado'; END IF;
  PERFORM pg_temp.retira('ret-1', '2026-12-27T14:00:00Z');
  PERFORM pg_temp.retira('ret-1', '2026-12-27T14:00:00Z');
  SELECT * INTO r FROM public.lead_entradas WHERE lead_id = l;
  IF r.retirado_em IS DISTINCT FROM '2026-12-27T14:00:00Z' OR r.aceita_contato IS NOT FALSE OR r.prazo_em IS NOT NULL OR NOT public.fn_contato_nao_contatar(c) THEN
    RAISE EXCEPTION 'a retirada não parou o contato: %', r; END IF;
  IF pg_temp.avisos(c) IS DISTINCT FROM ARRAY['recusado:cliente'] THEN RAISE EXCEPTION 'aviso aos outros sistemas: %', pg_temp.avisos(c); END IF;
  SELECT f.dados, f.ids INTO r FROM public.evento_publicacao_falha f WHERE f.tipo = 'singu.consentimento.alterado' AND f.ids->>'singu_contato_id' = c::text;
  IF r.dados->>'canal' <> 'todos' OR r.dados->>'finalidade' <> 'contato_comercial' OR r.dados->>'alterado_em' IS NULL
     OR r.dados - ARRAY['canal', 'situacao', 'finalidade', 'alterado_em', 'origem'] <> '{}' OR r.ids - 'singu_contato_id' <> '{}' THEN RAISE EXCEPTION 'fora do contrato: % %', r.dados, r.ids; END IF;
  SELECT count(*) INTO n FROM public.notifications WHERE entity_id = l AND title = 'A pessoa não quer mais contato';
  IF n <> (SELECT count(*) FROM public.fn_leads_gestores()) THEN RAISE EXCEPTION 'gestor avisado % vez(es)', n; END IF;

  -- 2. já existia: o vendedor confirma
  l2 := pg_temp.lead('ret-2', 'antiga@retira.example.invalid');
  IF (SELECT contact_id FROM public.leads WHERE id = l2) <> ct THEN RAISE EXCEPTION 'não achou o contato antigo'; END IF;
  PERFORM pg_temp.retira('ret-2', '2026-12-27T14:00:00Z');
  IF public.fn_contato_nao_contatar(ct) OR pg_temp.avisos(ct) <> '{}' OR (SELECT situacao FROM public.contato_nao_contatar WHERE referencia = 'ret-2') <> 'a_confirmar' THEN
    RAISE EXCEPTION 'formulário público bloqueou um cliente sem confirmação'; END IF;
  IF (SELECT prazo_em FROM public.lead_entradas WHERE lead_id = l2) IS NOT NULL THEN RAISE EXCEPTION 'o pedido retirado continua cobrando retorno'; END IF;
  t := pg_temp.como(o, 'UPDATE public.contato_nao_contatar SET situacao = ''valendo'' WHERE referencia = ''ret-2''');
  IF t <> '0' THEN RAISE EXCEPTION 'vendedor alheio decidiu: %', t; END IF;
  t := pg_temp.como(v, 'UPDATE public.contato_nao_contatar SET situacao = ''nao_procede'' WHERE referencia = ''ret-2''');
  IF t <> '1' OR pg_temp.avisos(ct) <> '{}' THEN RAISE EXCEPTION 'não foi ele: % %', t, pg_temp.avisos(ct); END IF;
  -- 5. retirou de novo depois da decisão: a pergunta reabre; confirmada, bloqueia e avisa
  PERFORM pg_temp.retira('ret-2', to_char(now() AT TIME ZONE 'UTC' + interval '1 hour', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'));
  IF (SELECT situacao FROM public.contato_nao_contatar WHERE referencia = 'ret-2') <> 'a_confirmar' THEN RAISE EXCEPTION 'a nova retirada foi ignorada'; END IF;
  t := pg_temp.como(v, 'UPDATE public.contato_nao_contatar SET situacao = ''valendo'' WHERE referencia = ''ret-2''');
  IF t <> '1' OR NOT public.fn_contato_nao_contatar(ct) OR pg_temp.avisos(ct) IS DISTINCT FROM ARRAY['recusado:colaborador'] THEN RAISE EXCEPTION 'confirmada: % %', t, pg_temp.avisos(ct); END IF;
  t := pg_temp.como(v, 'UPDATE public.contato_nao_contatar SET situacao = ''autorizou_de_novo'' WHERE referencia = ''ret-2''');
  IF pg_temp.avisos(ct) IS DISTINCT FROM ARRAY['recusado:colaborador', 'autorizado:colaborador'] THEN RAISE EXCEPTION 'voltou a autorizar: %', pg_temp.avisos(ct); END IF;

  -- 9. provou que o dado é dela: vale na hora no cadastro achado por esse dado, e só nele; o apagamento fica registrado
  INSERT INTO public.contacts(user_id, first_name, created_at) VALUES (v, 'Provada', now() - interval '90 days') RETURNING id INTO ct2;
  INSERT INTO public.contact_emails(contact_id, email, is_primary) VALUES (ct2, 'provada@retira.example.invalid', true);
  PERFORM pg_temp.recebe('lead.captado', 'ret-9', '{"captado_em":"2026-12-27T13:00:00Z","canal":"formulario","nome":"Provada","email":"provada@retira.example.invalid","aceita_contato":false}');
  PERFORM pg_temp.recebe('lead.consentimento.retirado', 'ret-9', '{"retirado_em":"2026-12-27T14:00:00Z","comprovado_por":"telefone"}');
  IF public.fn_contato_nao_contatar(ct2) THEN RAISE EXCEPTION 'provou o telefone e bloqueou o cadastro achado pelo e-mail'; END IF;
  PERFORM pg_temp.recebe('lead.consentimento.retirado', 'ret-9', '{"retirado_em":"2026-12-27T15:00:00Z","comprovado_por":"email","pediu_apagamento":true}');
  IF NOT public.fn_contato_nao_contatar(ct2) OR pg_temp.avisos(ct2) IS DISTINCT FROM ARRAY['recusado:cliente']
     OR (SELECT apagamento_pedido_em FROM public.contato_nao_contatar WHERE referencia = 'ret-9') IS DISTINCT FROM '2026-12-27T15:00:00Z'
     OR EXISTS (SELECT 1 FROM public.contacts WHERE id = ct2 AND deleted_at IS NOT NULL) THEN RAISE EXCEPTION 'apagamento com e-mail provado: %', pg_temp.avisos(ct2); END IF;

  -- 10. sem lead: o código do e-mail provado acha todos os cadastros da pessoa; sem prova ou sem nada que a identifique, vira erro
  INSERT INTO public.contacts(user_id, first_name, created_at) VALUES (v, 'Conta', now() - interval '90 days') RETURNING id INTO ct2;
  INSERT INTO public.contacts(user_id, first_name, created_at) VALUES (o, 'Conta', now() - interval '80 days') RETURNING id INTO c;
  INSERT INTO public.contact_emails(contact_id, email) VALUES (ct2, 'Conta@Retira.example.invalid'), (c, 'conta@retira.example.invalid');
  t := encode(sha256('conta@retira.example.invalid'), 'hex');
  FOREACH k IN ARRAY ARRAY[pg_temp.recebe_ids('lead.consentimento.retirado', '{"origem_registro_id":"r-0"}', '{"retirado_em":"2026-12-27T14:00:00Z","comprovado_por":"email"}'),
      pg_temp.recebe_ids('lead.consentimento.retirado', '{"origem_registro_id":"r-1"}', jsonb_build_object('retirado_em', '2026-12-27T14:00:00Z', 'email_sha256', t)),
      pg_temp.recebe_ids('lead.consentimento.retirado', '{"origem_registro_id":"r-2"}', jsonb_build_object('retirado_em', '2026-12-27T14:00:00Z', 'email_sha256', t, 'comprovado_por', 'telefone'))] LOOP
    IF coalesce((SELECT erro FROM public.evento_inbox_erros WHERE evento_id = k AND resolvido_em IS NULL), '') NOT IN ('RETIRADA_INCOMPLETA', 'EMAIL_SEM_PROVA') THEN RAISE EXCEPTION 'retirada sem prova aceita'; END IF;
  END LOOP;
  IF public.fn_contato_nao_contatar(ct2) OR public.fn_contato_nao_contatar(c) THEN RAISE EXCEPTION 'bloqueou sem prova'; END IF;
  FOR n IN 1..2 LOOP
    PERFORM pg_temp.recebe_ids('lead.consentimento.retirado', '{"origem_registro_id":"r-3"}', jsonb_build_object('retirado_em', '2026-12-27T14:00:00Z', 'email_sha256', t, 'comprovado_por', 'email', 'pediu_apagamento', true));
  END LOOP;
  -- outro aviso da mesma pessoa não empilha pedido em quem já está bloqueado
  PERFORM pg_temp.recebe_ids('lead.consentimento.retirado', '{"origem_registro_id":"r-4"}', jsonb_build_object('retirado_em', '2026-12-27T16:00:00Z', 'email_sha256', t, 'comprovado_por', 'email'));
  IF NOT public.fn_contato_nao_contatar(ct2) OR NOT public.fn_contato_nao_contatar(c) OR pg_temp.avisos(ct2) IS DISTINCT FROM ARRAY['recusado:cliente']
     OR (SELECT count(*) FROM public.contato_nao_contatar WHERE contact_id IN (ct2, c)) <> 2 OR pg_temp.avisos(c) IS DISTINCT FROM ARRAY['recusado:cliente'] OR (SELECT count(*) FROM public.notifications WHERE entity_id IN (ct2, c)) <> 2
     OR (SELECT count(*) FROM public.contato_nao_contatar WHERE contact_id IN (ct2, c) AND apagamento_pedido_em IS NOT NULL) <> 2
     OR public.fn_contato_nao_contatar(ct) THEN RAISE EXCEPTION 'código do e-mail: % %', pg_temp.avisos(ct2), pg_temp.avisos(c); END IF;

  -- 3. a retirada chegou antes: não é erro, e vale quando o lead chega
  ev := pg_temp.retira('ret-3', '2026-12-27T14:00:00Z');
  IF EXISTS (SELECT 1 FROM public.evento_inbox_erros WHERE evento_id = ev) THEN RAISE EXCEPTION 'retirada antes do lead virou erro'; END IF;
  l := pg_temp.lead('ret-3', 'terceira@retira.example.invalid');
  SELECT contact_id INTO c FROM public.leads WHERE id = l;
  IF NOT public.fn_contato_nao_contatar(c) OR (SELECT aceita_contato FROM public.lead_entradas WHERE lead_id = l) IS NOT FALSE OR pg_temp.avisos(c) IS DISTINCT FROM ARRAY['recusado:cliente'] THEN
    RAISE EXCEPTION 'a retirada que chegou antes se perdeu: %', pg_temp.avisos(c); END IF;

  -- 4. autorizou de novo em outro pedido, mais novo que a retirada atrasada
  l := pg_temp.lead('ret-4', 'quarta@retira.example.invalid', '2026-12-27T10:00:00Z');
  l2 := pg_temp.lead('ret-4b', 'quarta@retira.example.invalid', '2026-12-27T12:00:00Z');
  SELECT contact_id INTO c FROM public.leads WHERE id = l;
  IF (SELECT contact_id FROM public.leads WHERE id = l2) <> c THEN RAISE EXCEPTION 'o segundo pedido abriu outro cadastro'; END IF;
  PERFORM pg_temp.retira('ret-4', '2026-12-27T11:00:00Z');
  IF public.fn_contato_nao_contatar(c) THEN RAISE EXCEPTION 'aviso atrasado derrubou uma autorização mais nova'; END IF;
  PERFORM pg_temp.retira('ret-4b', '2026-12-27T13:00:00Z');
  IF NOT public.fn_contato_nao_contatar(c) THEN RAISE EXCEPTION 'retirada do pedido mais novo não valeu'; END IF;

  -- dois pedidos bloqueando o mesmo contato: para fora, um aviso ao entrar e nenhum enquanto o outro ainda valer
  l := pg_temp.lead('ret-4c', 'quarta@retira.example.invalid', '2026-12-27T14:00:00Z');
  PERFORM pg_temp.retira('ret-4c', '2026-12-27T15:00:00Z');
  UPDATE public.contato_nao_contatar SET situacao = 'nao_procede' WHERE referencia = 'ret-4c';
  IF pg_temp.avisos(c) IS DISTINCT FROM ARRAY['recusado:cliente'] OR NOT public.fn_contato_nao_contatar(c) THEN RAISE EXCEPTION 'dois pedidos no mesmo contato: %', pg_temp.avisos(c); END IF;

  -- 6. correção: pendente, a mais nova vale, e só confirma quem pode mexer no contato
  SELECT lead_id INTO l FROM public.lead_entradas WHERE lead_captado_id = 'ret-2';
  PERFORM pg_temp.corrige('ret-2', 'cor-1', 'telefone', '(20) 99000-0002', '2026-12-27T15:00:00Z');
  PERFORM pg_temp.corrige('ret-2', 'cor-2', 'telefone', '20990000003', '2026-12-27T16:00:00Z');
  ev := pg_temp.corrige('ret-2', 'cor-2', 'telefone', '20990000003', '2026-12-27T16:00:00Z');
  IF EXISTS (SELECT 1 FROM public.evento_inbox_erros WHERE evento_id = ev) THEN RAISE EXCEPTION 'correção repetida virou erro'; END IF;
  PERFORM pg_temp.corrige('ret-2', 'cor-0', 'telefone', '20990000009', '2026-12-27T14:30:00Z');
  IF (SELECT array_agg(correcao_id || ':' || situacao || ':' || valor_novo ORDER BY correcao_id) FROM public.lead_correcoes WHERE lead_id = l)
     IS DISTINCT FROM ARRAY['cor-0:substituida:20990000009', 'cor-1:substituida:20990000002', 'cor-2:a_confirmar:20990000003'] THEN RAISE EXCEPTION 'vale a mais nova'; END IF;
  IF (SELECT count(*) FROM public.contact_phones WHERE contact_id = ct) <> 1 THEN RAISE EXCEPTION 'o cadastro mudou sozinho'; END IF;
  -- quem recebeu o lead sem ser dono do contato vê a correção, mas não confirma
  UPDATE public.leads SET owner_id = o WHERE id = l;
  PERFORM pg_temp.quem(o); SET LOCAL ROLE authenticated;
  SELECT count(*) INTO n FROM public.lead_correcoes WHERE lead_id = l;
  RESET ROLE; PERFORM pg_temp.quem(NULL);
  IF n <> 3 THEN RAISE EXCEPTION 'quem atende o lead não vê a correção: %', n; END IF;
  t := pg_temp.como(o, 'UPDATE public.lead_correcoes SET situacao = ''confirmada'' WHERE correcao_id = ''cor-2''');
  IF t NOT IN ('0', '42501') THEN RAISE EXCEPTION 'quem não cuida do contato confirmou: %', t; END IF;
  t := pg_temp.como(o, 'UPDATE public.lead_correcoes SET situacao = ''recusada'' WHERE correcao_id = ''cor-2''');
  IF t <> '0' THEN RAISE EXCEPTION 'quem não cuida do contato recusou: %', t; END IF;
  UPDATE public.leads SET owner_id = v WHERE id = l;
  t := pg_temp.como(v, 'UPDATE public.lead_correcoes SET situacao = ''confirmada'' WHERE correcao_id = ''cor-1''');
  IF t <> '22023' THEN RAISE EXCEPTION 'confirmou a correção substituída: %', t; END IF;
  t := pg_temp.como(v, 'UPDATE public.lead_correcoes SET situacao = ''confirmada'' WHERE correcao_id = ''cor-2''');
  IF t <> '1' THEN RAISE EXCEPTION 'dono do contato não confirmou: %', t; END IF;
  IF (SELECT array_agg(numero_normalizado || ':' || is_primary ORDER BY numero_normalizado) FROM public.contact_phones WHERE contact_id = ct)
     IS DISTINCT FROM ARRAY['20990000001:false', '20990000003:true'] THEN RAISE EXCEPTION 'telefone confirmado: %', (SELECT array_agg(numero_normalizado || ':' || is_primary) FROM public.contact_phones WHERE contact_id = ct); END IF;
  IF (SELECT decidido_por FROM public.lead_correcoes WHERE correcao_id = 'cor-2') IS DISTINCT FROM v THEN RAISE EXCEPTION 'sem autor da decisão'; END IF;
  PERFORM pg_temp.corrige('ret-2', 'cor-3', 'email', 'Certa@Retira.example.invalid', '2026-12-27T16:00:00Z');
  PERFORM pg_temp.corrige('ret-2', 'cor-4', 'nome', 'Joana  da Silva', '2026-12-27T16:00:00Z');
  t := pg_temp.como(v, 'UPDATE public.lead_correcoes SET situacao = ''confirmada'' WHERE correcao_id IN (''cor-3'', ''cor-4'')');
  IF t <> '2' OR (SELECT first_name || '|' || last_name FROM public.contacts WHERE id = ct) <> 'Joana|da Silva'
     OR (SELECT array_agg(lower(email::text) || ':' || is_primary ORDER BY lower(email::text)) FROM public.contact_emails WHERE contact_id = ct)
        IS DISTINCT FROM ARRAY['antiga@retira.example.invalid:false', 'certa@retira.example.invalid:true'] THEN RAISE EXCEPTION 'nome e e-mail confirmados: %', t; END IF;
  t := pg_temp.como(v, 'UPDATE public.lead_correcoes SET situacao = ''recusada'' WHERE correcao_id = ''cor-3''');
  IF t <> '22023' THEN RAISE EXCEPTION 'decisão trocada depois: %', t; END IF;

  -- 7. antes do lead, repetida e inválida
  PERFORM pg_temp.corrige('ret-7', 'cor-7', 'empresa', 'Loja Certa', '2026-12-27T16:00:00Z');
  l := pg_temp.lead('ret-7', 'setima@retira.example.invalid');
  IF NOT EXISTS (SELECT 1 FROM public.lead_correcoes WHERE lead_id = l AND correcao_id = 'cor-7' AND situacao = 'a_confirmar') THEN RAISE EXCEPTION 'a correção que chegou antes se perdeu'; END IF;
  ev := pg_temp.corrige('ret-7', 'cor-8', 'telefone', '123', '2026-12-27T16:00:00Z');
  IF (SELECT erro FROM public.evento_inbox_erros WHERE evento_id = ev AND resolvido_em IS NULL) IS DISTINCT FROM 'CORRECAO_INVALIDA' THEN RAISE EXCEPTION 'correção inválida sumiu'; END IF;

  -- 8. o bloqueio segue o contato para onde ele for
  SELECT contact_id INTO c FROM public.leads WHERE id = (SELECT lead_id FROM public.lead_entradas WHERE lead_captado_id = 'ret-1');
  INSERT INTO public.contacts(user_id, first_name) VALUES (v, 'Fica') RETURNING id INTO ct2;
  UPDATE public.contato_nao_contatar SET contact_id = ct2 WHERE referencia = 'ret-1';
  IF NOT public.fn_contato_nao_contatar(ct2) OR pg_temp.avisos(ct2) IS DISTINCT FROM ARRAY['recusado:cliente'] THEN RAISE EXCEPTION 'a junção perdeu o aviso: %', pg_temp.avisos(ct2); END IF;

  IF has_table_privilege('authenticated', 'public.lead_correcoes', 'INSERT') OR has_column_privilege('authenticated', 'public.lead_correcoes', 'valor_novo', 'UPDATE')
     OR has_table_privilege('anon', 'public.lead_correcoes', 'SELECT') OR has_function_privilege('authenticated', 'public.fn_evento_inbox_aplicar_retirada(public.evento_inbox)', 'EXECUTE') THEN
    RAISE EXCEPTION 'correção do lead aberta à API';
  END IF;
END $prova$;
SELECT 'retirada_e_correcao_do_lead: OK' AS result;
ROLLBACK;
