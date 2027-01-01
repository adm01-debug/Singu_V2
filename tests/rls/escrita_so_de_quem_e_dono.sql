-- Quem altera o quê (migration 20261231146000). Uma linha de outra pessoa em cada tabela; cada papel tenta ler, alterar, apagar e
-- criar. Sem papel e vendedor alheio não mexem; dono e gestão seguem trabalhando; ninguém apaga pela tela.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'escrita.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'escrita.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text, p_aal text DEFAULT 'aal2') RETURNS text LANGUAGE plpgsql AS $$
DECLARE n bigint; v text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_uid::text, true), set_config('request.jwt.claims', jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', p_aal)::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := n::text; EXCEPTION WHEN insufficient_privilege THEN v := 'nega'; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;
-- ler / alterar / apagar a linha p_id
CREATE FUNCTION pg_temp.faz(p_uid uuid, p_tabela text, p_coluna text, p_id uuid, p_aal text DEFAULT 'aal2') RETURNS text LANGUAGE sql AS $$
  SELECT concat_ws('/', pg_temp.como(p_uid, format('SELECT 1 FROM public.%I WHERE id = %L', p_tabela, p_id), p_aal),
    pg_temp.como(p_uid, format('UPDATE public.%I SET %I = %I WHERE id = %L', p_tabela, p_coluna, p_coluna, p_id), p_aal),
    pg_temp.como(p_uid, format('DELETE FROM public.%I WHERE id = %L', p_tabela, p_id), p_aal)) $$;

DO $prova$
DECLARE
  nada uuid := gen_random_uuid(); va uuid := gen_random_uuid(); vb uuid := gen_random_uuid(); vc uuid := gen_random_uuid(); g uuid := gen_random_uuid(); adm uuid := gen_random_uuid();
  sp uuid; sa uuid; cli2 uuid; co uuid; ct uuid; neg uuid; cli uuid; tar uuid; conc uuid; id_ uuid; t record;
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@escrita.example.invalid' FROM unnest(ARRAY[nada, va, vb, vc, g, adm]) u;
  INSERT INTO public.profiles(id, email, is_active) SELECT u, u || '@escrita.example.invalid', true FROM unnest(ARRAY[nada, va, vb, vc, g, adm]) u ON CONFLICT (id) DO UPDATE SET is_active = true;
  DELETE FROM public.user_roles WHERE user_id IN (nada, va, vb, vc, g, adm);
  INSERT INTO public.user_roles(user_id, role) VALUES (va, 'salesperson'), (vb, 'salesperson'), (vc, 'salesperson'), (g, 'manager'), (adm, 'admin');
  INSERT INTO public.salespeople(name, auth_user_id) VALUES ('B', vb) RETURNING id INTO sp;
  INSERT INTO public.salespeople(name, auth_user_id) VALUES ('A', va) RETURNING id INTO sa;
  INSERT INTO public.companies(nome_crm, user_id) VALUES ('Escrita', va) RETURNING id INTO co;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (va, co, 'Contato', 'De A') RETURNING id INTO ct;
  INSERT INTO public.deals(user_id, company_id, titulo) VALUES (va, co, 'Negócio de A') RETURNING id INTO neg;
  INSERT INTO public.clients(name, created_by) VALUES ('Avulso de A', va) RETURNING id INTO cli;
  INSERT INTO public.clients(name, created_by) VALUES ('Outro de A', va) RETURNING id INTO cli2;
  INSERT INTO public.sales_tasks(title, created_by) VALUES ('Tarefa de A', va) RETURNING id INTO tar;
  INSERT INTO public.competitors(name, created_by) VALUES ('Concorrente de A', va) RETURNING id INTO conc;

  -- com dono: A / B / sem papel / gestor / administrador com e sem segundo fator
  FOR t IN SELECT * FROM (VALUES ('sales_tasks', 'title', tar, '0'), ('clients', 'name', cli, '0'), ('competitors', 'name', conc, '1')) x(tab, col, linha, le_alheio) LOOP
    PERFORM pg_temp.confere(t.tab || ' dono', pg_temp.faz(va, t.tab, t.col, t.linha), '1/1/nega');
    PERFORM pg_temp.confere(t.tab || ' colega', pg_temp.faz(vb, t.tab, t.col, t.linha), t.le_alheio || '/0/nega');
    PERFORM pg_temp.confere(t.tab || ' sem papel', pg_temp.faz(nada, t.tab, t.col, t.linha), t.le_alheio || '/0/nega');
    PERFORM pg_temp.confere(t.tab || ' gestor', pg_temp.faz(g, t.tab, t.col, t.linha, 'aal1'), '1/1/nega');
    PERFORM pg_temp.confere(t.tab || ' administrador', pg_temp.faz(adm, t.tab, t.col, t.linha), '1/1/nega');
    PERFORM pg_temp.confere(t.tab || ' administrador sem segundo fator', pg_temp.faz(adm, t.tab, t.col, t.linha, 'aal1'), t.le_alheio || '/0/nega');
    PERFORM pg_temp.confere(t.tab || ' sem papel cria', pg_temp.como(nada, format('INSERT INTO public.%I(%I) VALUES (''x'')', t.tab, t.col)), 'nega');
    PERFORM pg_temp.confere(t.tab || ' cria em nome de outro', pg_temp.como(vb, format('INSERT INTO public.%I(%I, created_by) VALUES (''x'', %L)', t.tab, t.col, va)), 'nega');
    PERFORM pg_temp.confere(t.tab || ' cria a sua', pg_temp.como(vb, format('INSERT INTO public.%I(%I) VALUES (''x'')', t.tab, t.col)), '1');
    PERFORM pg_temp.confere(t.tab || ' marca excluída', pg_temp.como(va, format('UPDATE public.%I SET created_by = created_by WHERE id = %L', t.tab, t.linha)), '1');
  END LOOP;
  -- a gestão entrega uma tarefa ao B, que passa a ver a tarefa e o cliente dela
  PERFORM pg_temp.confere('B dá tarefa a outro vendedor', pg_temp.como(va, format('INSERT INTO public.sales_tasks(title, salesperson_id) VALUES (''x'', %L)', sp)), 'nega');
  PERFORM pg_temp.confere('gestor entrega', pg_temp.como(g, format('UPDATE public.sales_tasks SET salesperson_id = %L, client_id = %L WHERE id = %L', sp, cli, tar)), '1');
  PERFORM pg_temp.confere('B trabalha na tarefa', pg_temp.faz(vb, 'sales_tasks', 'title', tar), '1/1/nega');
  PERFORM pg_temp.confere('B não passa adiante', pg_temp.como(vb, format('UPDATE public.sales_tasks SET salesperson_id = %L WHERE id = %L', sa, tar)), 'nega');
  PERFORM pg_temp.confere('B não vira o autor', pg_temp.como(vb, format('UPDATE public.sales_tasks SET created_by = %L WHERE id = %L', vb, tar)), 'nega');
  PERFORM pg_temp.confere('B conclui a tarefa de um cliente que não é dele', pg_temp.como(vb, format('UPDATE public.sales_tasks SET status = ''completed'', client_id = client_id, salesperson_id = salesperson_id, created_by = created_by WHERE id = %L', tar)), '1');
  -- apontar para o cliente de outro abriria a leitura dele
  PERFORM pg_temp.confere('tarefa nova com cliente alheio', pg_temp.como(vb, format('INSERT INTO public.sales_tasks(title, client_id) VALUES (''x'', %L)', cli2)), 'nega');
  PERFORM pg_temp.confere('trocar para cliente alheio', pg_temp.como(vb, format('UPDATE public.sales_tasks SET client_id = %L WHERE id = %L', cli2, tar)), 'nega');
  PERFORM pg_temp.confere('e continua sem ver', pg_temp.como(vb, format('SELECT 1 FROM public.clients WHERE id = %L', cli2)), '0');
  PERFORM pg_temp.confere('tarefa com cliente próprio', pg_temp.como(va, format('INSERT INTO public.sales_tasks(title, client_id) VALUES (''x'', %L)', cli2)), '1');
  PERFORM pg_temp.confere('a gestão troca tudo', pg_temp.como(g, format('UPDATE public.sales_tasks SET salesperson_id = %L, client_id = %L WHERE id = %L', sa, cli2, tar)), '1');
  PERFORM pg_temp.confere('e devolve', pg_temp.como(g, format('UPDATE public.sales_tasks SET salesperson_id = %L, client_id = %L WHERE id = %L', sp, cli, tar)), '1');
  PERFORM pg_temp.confere('B vê o cliente da tarefa, sem alterar', pg_temp.faz(vb, 'clients', 'name', cli), '1/0/nega');

  -- desafios, conquistas e selos: todos leem, só a gestão altera
  INSERT INTO public.badges(code, name) VALUES ('escrita-prova', 'x') RETURNING id INTO id_;
  PERFORM pg_temp.confere('selo, vendedor', pg_temp.faz(va, 'badges', 'name', id_), '1/0/nega');
  PERFORM pg_temp.confere('selo, gestor', pg_temp.faz(g, 'badges', 'name', id_), '1/1/nega');
  PERFORM pg_temp.confere('selo, administrador sem segundo fator', pg_temp.faz(adm, 'badges', 'name', id_, 'aal1'), '1/0/nega');
  PERFORM pg_temp.confere('selo, vendedor cria', pg_temp.como(va, 'INSERT INTO public.badges(code, name) VALUES (''y'', ''y'')'), 'nega');
  FOR t IN SELECT * FROM (VALUES ('daily_challenges', 'INSERT INTO public.daily_challenges(title, challenge_type, target_value) VALUES (''x'', (SELECT challenge_type FROM public.daily_challenges LIMIT 1), 1)'),
      ('weekly_challenges', 'INSERT INTO public.weekly_challenges(title, challenge_type, target_value, end_date) VALUES (''x'', (SELECT challenge_type FROM public.weekly_challenges LIMIT 1), 1, CURRENT_DATE)'),
      ('achievements', 'INSERT INTO public.achievements(salesperson_id, achievement_type, achievement_date) VALUES (gen_random_uuid(), ''x'', CURRENT_DATE)')) x(tab, sql) LOOP
    PERFORM pg_temp.confere(t.tab || ' vendedor altera', pg_temp.como(va, format('UPDATE public.%I SET created_at = created_at', t.tab)), '0');
    PERFORM pg_temp.confere(t.tab || ' vendedor apaga', pg_temp.como(va, format('DELETE FROM public.%I', t.tab)), 'nega');
  END LOOP;
  PERFORM pg_temp.confere('conquista, vendedor cria', pg_temp.como(va, format('INSERT INTO public.achievements(salesperson_id, achievement_type, achievement_date) VALUES (%L, ''x'', CURRENT_DATE)', sp)), 'nega');

  -- seguem o negócio e o contato
  INSERT INTO public.deal_competitors(deal_id, competitor_id) VALUES (neg, conc) RETURNING id INTO id_;
  PERFORM pg_temp.confere('concorrente do negócio, dono', pg_temp.faz(va, 'deal_competitors', 'notes', id_), '1/1/nega');
  PERFORM pg_temp.confere('concorrente do negócio, colega', pg_temp.faz(vb, 'deal_competitors', 'notes', id_), '0/0/nega');
  PERFORM pg_temp.confere('concorrente do negócio alheio', pg_temp.como(vb, format('INSERT INTO public.deal_competitors(deal_id, competitor_id) VALUES (%L, %L)', neg, conc)), 'nega');
  INSERT INTO public.contact_report_overrides(contact_id) VALUES (ct) RETURNING id INTO id_;
  PERFORM pg_temp.confere('relatório, dono', pg_temp.faz(va, 'contact_report_overrides', 'insights_data', id_), '1/1/nega');
  PERFORM pg_temp.confere('relatório, colega', pg_temp.faz(vb, 'contact_report_overrides', 'insights_data', id_), '0/0/nega');
  DELETE FROM public.contact_report_overrides WHERE id = id_;
  PERFORM pg_temp.confere('relatório alheio', pg_temp.como(vb, format('INSERT INTO public.contact_report_overrides(contact_id) VALUES (%L)', ct)), 'nega');
  PERFORM pg_temp.confere('salva como a tela salva', pg_temp.como(va, format('INSERT INTO public.contact_report_overrides(contact_id, custom_scripts) VALUES (%L, ''[]'') ON CONFLICT (contact_id) DO UPDATE SET custom_scripts = EXCLUDED.custom_scripts', ct)), '1');
  PERFORM pg_temp.confere('e salva de novo', pg_temp.como(va, format('INSERT INTO public.contact_report_overrides(contact_id, custom_scripts) VALUES (%L, ''[]'') ON CONFLICT (contact_id) DO UPDATE SET custom_scripts = EXCLUDED.custom_scripts', ct)), '1');
  INSERT INTO public.inactivity_alerts(alert_type, contact_id) VALUES ('x', ct) RETURNING id INTO id_;
  PERFORM pg_temp.confere('inatividade, dono', pg_temp.faz(va, 'inactivity_alerts', 'status', id_), '1/1/nega');
  PERFORM pg_temp.confere('inatividade, colega', pg_temp.faz(vb, 'inactivity_alerts', 'status', id_), '0/0/nega');
  PERFORM pg_temp.confere('inatividade, gestor', pg_temp.faz(g, 'inactivity_alerts', 'status', id_), '1/1/nega');
  -- quem recebeu o contato para ver lê o alerta e o relatório, sem alterar; com permissão de editar, altera
  INSERT INTO public.user_contacts_link(user_id, contact_id, shared_by, permission) VALUES (vb, ct, va, 'view');
  PERFORM pg_temp.confere('inatividade, recebeu para ver', pg_temp.faz(vb, 'inactivity_alerts', 'status', id_), '1/0/nega');
  PERFORM pg_temp.confere('relatório, recebeu para ver', pg_temp.faz(vb, 'contact_report_overrides', 'insights_data', (SELECT o.id FROM public.contact_report_overrides o WHERE o.contact_id = ct)), '1/0/nega');
  UPDATE public.user_contacts_link SET permission = 'edit' WHERE contact_id = ct AND user_id = vb;
  PERFORM pg_temp.confere('relatório, recebeu para editar', pg_temp.faz(vb, 'contact_report_overrides', 'insights_data', (SELECT o.id FROM public.contact_report_overrides o WHERE o.contact_id = ct)), '1/1/nega');
  -- o contato passou a C: o que A compartilhou não vale mais; vale o que C compartilhar (20261231144000)
  UPDATE public.contacts SET user_id = vc WHERE id = ct;
  PERFORM pg_temp.confere('relatório, recebeu do dono anterior', pg_temp.faz(vb, 'contact_report_overrides', 'insights_data', (SELECT o.id FROM public.contact_report_overrides o WHERE o.contact_id = ct)), '0/0/nega');
  INSERT INTO public.user_contacts_link(user_id, contact_id, shared_by, permission) VALUES (vb, ct, vc, 'view');
  PERFORM pg_temp.confere('relatório, editar do dono anterior e ver do atual', pg_temp.faz(vb, 'contact_report_overrides', 'insights_data', (SELECT o.id FROM public.contact_report_overrides o WHERE o.contact_id = ct)), '1/0/nega');
  PERFORM pg_temp.confere('inatividade, editar do dono anterior e ver do atual', pg_temp.faz(vb, 'inactivity_alerts', 'status', id_), '1/0/nega');
  UPDATE public.user_contacts_link SET permission = 'edit' WHERE contact_id = ct AND user_id = vb AND shared_by = vc;
  PERFORM pg_temp.confere('relatório, recebeu do dono atual para editar', pg_temp.faz(vb, 'contact_report_overrides', 'insights_data', (SELECT o.id FROM public.contact_report_overrides o WHERE o.contact_id = ct)), '1/1/nega');
  INSERT INTO public.duplicate_candidates(entity_type, entity_1_id, entity_2_id) VALUES ('company', co, gen_random_uuid()) RETURNING id INTO id_;
  PERFORM pg_temp.confere('duplicado, vendedor', pg_temp.faz(va, 'duplicate_candidates', 'status', id_), '0/0/nega');
  PERFORM pg_temp.confere('duplicado, gestor', pg_temp.faz(g, 'duplicate_candidates', 'status', id_), '1/1/nega');

  -- registros técnicos
  FOR t IN SELECT unnest(ARRAY['email_logs', 'sync_log', 'guardrail_ml_logs', 'nlp_extractions', 'ragas_scores']) AS tab LOOP
    IF has_table_privilege('authenticated', 'public.' || t.tab, 'INSERT') OR has_table_privilege('authenticated', 'public.' || t.tab, 'UPDATE') OR has_table_privilege('authenticated', 'public.' || t.tab, 'DELETE')
       OR NOT has_table_privilege('service_role', 'public.' || t.tab, 'INSERT') THEN RAISE EXCEPTION 'permissão errada em %', t.tab; END IF;
  END LOOP;
  INSERT INTO public.sync_log(sync_type, direction, status) SELECT 'x', 'inbound', 'success' WHERE false;
  INSERT INTO public.email_logs(function_name, recipient_email, status) VALUES ('escrita-prova', 'x@escrita.example.invalid', 'sent');
  PERFORM pg_temp.confere('e-mails, vendedor lê', pg_temp.como(va, 'SELECT 1 FROM public.email_logs WHERE function_name = ''escrita-prova'''), '0');
  PERFORM pg_temp.confere('e-mails, gestor lê', pg_temp.como(g, 'SELECT 1 FROM public.email_logs WHERE function_name = ''escrita-prova'''), '1');
  -- o servidor segue apagando o que ele mesmo gera
  IF NOT has_table_privilege('service_role', 'public.inactivity_alerts', 'DELETE') THEN RAISE EXCEPTION 'o servidor perdeu a limpeza dos alertas'; END IF;
END $prova$;
SELECT 'escrita_so_de_quem_e_dono: OK' AS result;
ROLLBACK;
