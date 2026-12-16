-- Lote 2 da auditoria do banco (16/12/2026). Trava:
--   1. as rotinas de aviso (carteira, diário, VIP) e o gatilho de histórico de lead não quebram;
--   2. o cadastro pendente vindo do Zapp cria contato, telefone e tarefa;
--   3. create_notification com os argumentos da tela resolve para UMA função;
--   4. vendedor não altera cadastros de configuração; admin altera;
--   5. activity_feed: vendedor vê só o seu; gestor vê todos;
--   6. as views de avisos leem public.notifications e os painéis de KPI têm rotina diária.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'lote2.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'lote2.example.invalid'),
      updated_at = now();

DO $lote2$
DECLARE
  vend uuid := gen_random_uuid();
  outro uuid := gen_random_uuid();
  gestor uuid := gen_random_uuid();
  adm uuid := gen_random_uuid();
  v_pipe uuid; v_st1 uuid; v_st2 uuid; v_lead uuid; v_grupo uuid;
  n integer; r jsonb; v_cont uuid;
  fone text := '11' || lpad((floor(random() * 1e8))::bigint::text, 9, '9');
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (vend, vend || '@lote2.example.invalid', '{"first_name":"Prova","last_name":"Vendedor"}'),
    (outro, outro || '@lote2.example.invalid', '{"first_name":"Prova","last_name":"Outro"}'),
    (gestor, gestor || '@lote2.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}'),
    (adm, adm || '@lote2.example.invalid', '{"first_name":"Prova","last_name":"Admin"}');
  -- em produção o gatilho de auth.users cria o profile; no banco montado do zero o gatilho pode não existir
  INSERT INTO public.profiles(id, email, is_active)
  SELECT u.id, u.email, true FROM auth.users u WHERE u.id IN (vend, outro, gestor, adm)
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.user_roles(user_id, role) VALUES
    (vend, 'salesperson'), (outro, 'salesperson'), (gestor, 'manager'), (adm, 'admin');

  -- 1. rotinas de aviso rodam sem erro (como o cron: sem JWT)
  PERFORM public.carteira_gerar_alertas();
  PERFORM public.generate_daily_alerts();
  PERFORM public.generate_auto_alerts();
  RAISE NOTICE 'OK rotinas de aviso';

  -- 1b. histórico de lead: mudar etapa grava em public.lead_history
  INSERT INTO public.pipelines(name) VALUES ('Prova lote2') RETURNING id INTO v_pipe;
  INSERT INTO public.pipeline_stages(pipeline_id, name, order_index) VALUES (v_pipe, 'A', 1) RETURNING id INTO v_st1;
  INSERT INTO public.pipeline_stages(pipeline_id, name, order_index) VALUES (v_pipe, 'B', 2) RETURNING id INTO v_st2;
  INSERT INTO public.leads(pipeline_id, stage_id, owner_id, created_by_id) VALUES (v_pipe, v_st1, vend, vend) RETURNING id INTO v_lead;
  PERFORM set_config('request.jwt.claim.sub', vend::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', vend, 'role', 'authenticated')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  UPDATE public.leads SET stage_id = v_st2 WHERE id = v_lead;
  SELECT count(*) INTO n FROM public.lead_history WHERE lead_id = v_lead AND campo = 'stage_id' AND changed_by = vend;
  IF n <> 1 THEN RAISE EXCEPTION 'dono do lead deveria ver 1 linha de histórico, viu %', n; END IF;
  PERFORM set_config('request.jwt.claim.sub', outro::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', outro, 'role', 'authenticated')::text, true);
  SELECT count(*) INTO n FROM public.lead_history WHERE lead_id = v_lead;
  IF n <> 0 THEN RAISE EXCEPTION 'outro vendedor viu % linha(s) do histórico alheio', n; END IF;
  EXECUTE 'RESET ROLE';
  RAISE NOTICE 'OK historico de lead';

  -- 2. cadastro pendente do Zapp (telefone desconhecido)
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', '', true);
  r := public.sync_interaction_from_zapp(fone, 'whatsapp', 'inbound', 'Prova', 'resumo', 'conteudo',
                                         'neutral', 3, 60, 'Agente', 'conv-prova-lote2', 'Fulano Prova');
  IF NOT coalesce((r->>'contact_pending')::boolean, false) THEN
    RAISE EXCEPTION 'cadastro pendente não foi criado: %', r;
  END IF;
  v_cont := (r->>'contact_id')::uuid;
  IF NOT EXISTS (SELECT 1 FROM public.contacts WHERE id = v_cont AND 'cadastro_pendente' = ANY(tags)) THEN
    RAISE EXCEPTION 'contato pendente sem a tag';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.contact_phones WHERE contact_id = v_cont) THEN
    RAISE EXCEPTION 'telefone do contato pendente não foi gravado';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.tasks WHERE id = (r->>'triage_task_id')::uuid) THEN
    RAISE EXCEPTION 'tarefa de triagem não foi criada';
  END IF;
  RAISE NOTICE 'OK cadastro pendente do Zapp';

  -- 3. create_notification com os argumentos nomeados da tela (useAgendaDocumentos)
  PERFORM public.create_notification(p_user_id => vend, p_type => 'info', p_title => 'Prova',
                                     p_message => 'mensagem', p_action_url => '/agenda');
  RAISE NOTICE 'OK create_notification sem ambiguidade';

  -- 4. cadastros de configuração: vendedor não altera nem apaga; admin altera
  INSERT INTO public.grupos_economicos(nome) VALUES ('Grupo prova lote2') RETURNING id INTO v_grupo;
  PERFORM set_config('request.jwt.claim.sub', vend::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', vend, 'role', 'authenticated')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  UPDATE public.grupos_economicos SET nome = 'alterado' WHERE id = v_grupo;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor alterou grupo econômico'; END IF;
  DELETE FROM public.grupos_economicos WHERE id = v_grupo;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor apagou grupo econômico'; END IF;
  SELECT count(*) INTO n FROM public.grupos_economicos WHERE id = v_grupo;
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor perdeu a leitura de grupos econômicos'; END IF;
  PERFORM set_config('request.jwt.claim.sub', adm::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', adm, 'role', 'authenticated')::text, true);
  UPDATE public.grupos_economicos SET nome = 'alterado pelo admin' WHERE id = v_grupo;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'admin não conseguiu alterar grupo econômico'; END IF;
  EXECUTE 'RESET ROLE';
  -- estrutural: nenhuma policy de escrita "qualquer logado" sobrou nas tabelas de configuração
  SELECT count(*) INTO n FROM pg_policies
   WHERE schemaname = 'public'
     AND tablename IN ('products','grupos_economicos','coop_sistemas','commission_rules','sla_rules',
                       'sales_cadences','smart_segments','embedding_configs','trigger_types')
     AND cmd IN ('ALL','INSERT','UPDATE','DELETE') AND permissive = 'PERMISSIVE'
     AND 'authenticated' = ANY(roles)
     AND (coalesce(qual, with_check) IN ('true', '(( SELECT auth.uid() AS uid) IS NOT NULL)', '(auth.uid() IS NOT NULL)'));
  IF n <> 0 THEN RAISE EXCEPTION '% policy(s) ainda liberam escrita a qualquer logado em configuração', n; END IF;
  RAISE NOTICE 'OK escrita de configuração so admin';

  -- 5. activity_feed
  INSERT INTO public.activity_feed(user_id, activity_type, entity_type, description)
  VALUES (vend, 'created', 'interaction', 'prova do vendedor');
  PERFORM set_config('request.jwt.claim.sub', outro::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', outro, 'role', 'authenticated')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.activity_feed WHERE user_id = vend;
  IF n <> 0 THEN RAISE EXCEPTION 'outro vendedor viu o feed alheio (% linha)', n; END IF;
  PERFORM set_config('request.jwt.claim.sub', gestor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', gestor, 'role', 'authenticated')::text, true);
  SELECT count(*) INTO n FROM public.activity_feed WHERE user_id = vend;
  IF n <> 1 THEN RAISE EXCEPTION 'gestor deveria ver o feed do vendedor, viu %', n; END IF;
  EXECUTE 'RESET ROLE';
  RAISE NOTICE 'OK activity_feed por dono e gestor';

  -- 6. views de avisos e painéis
  IF pg_get_viewdef('public.vw_pending_notifications'::regclass) ILIKE '%_dormant.%'
     OR pg_get_viewdef('public.vw_notification_dashboard'::regclass) ILIKE '%_dormant.%' THEN
    RAISE EXCEPTION 'views de avisos ainda leem o esquema arquivado';
  END IF;
  PERFORM set_config('request.jwt.claim.sub', vend::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', vend, 'role', 'authenticated')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.vw_pending_notifications WHERE user_id = vend;
  IF n < 1 THEN RAISE EXCEPTION 'aviso criado não aparece em vw_pending_notifications'; END IF;
  EXECUTE 'RESET ROLE';
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'singu-reporting-kpis-diario' AND active) THEN
    RAISE EXCEPTION 'rotina diária dos painéis de KPI ausente';
  END IF;
  IF has_function_privilege('authenticated', 'public.refresh_daily_kpis()', 'EXECUTE') THEN
    RAISE EXCEPTION 'logado não deve disparar a atualização dos painéis';
  END IF;
  RAISE NOTICE 'OK views de avisos e paineis';
END $lote2$;

ROLLBACK;
