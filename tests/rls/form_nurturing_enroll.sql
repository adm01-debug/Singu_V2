-- MARK-044 (migration 20261222110000): o formulario publico inscreve o contato no
-- fluxo de nutricao escolhido em forms.nurturing_workflow_id.
-- Prova, com dado de teste revertido no fim:
--   * submissao pelo caminho real (submit_public_form) cria/liga contato, inscreve em
--     nurturing_executions e nurturing_enrollments e sobe os dois contadores do fluxo;
--   * reenviar o mesmo formulario com o mesmo e-mail nao duplica inscricao nem contador;
--   * fluxo pausado (is_active=false) nao recebe inscricao;
--   * fluxo que pertence a outro dono nao recebe inscricao;
--   * formulario sem fluxo nao inscreve ninguem;
--   * inscricao cancelada e retomada por nova submissao; fluxo concluido nao recomeca;
--   * anon e authenticated nao executam a funcao de trigger.
BEGIN;

-- Fixture: o trigger gate_dominio_signup recusa e-mail fora da lista (fail-closed).
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'example.test')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'example.test'),
      updated_at = now();

DO $teste$
DECLARE
  v_dono uuid;
  v_outro uuid;
  v_wf uuid;
  v_wf_pausado uuid;
  v_wf_alheio uuid;
  v_form uuid;
  v_form_pausado uuid;
  v_form_alheio uuid;
  v_form_sem uuid;
  v_slug text := 'mark044-a-' || replace(gen_random_uuid()::text, '-', '');
  v_slug_pausado text := 'mark044-p-' || replace(gen_random_uuid()::text, '-', '');
  v_slug_alheio text := 'mark044-o-' || replace(gen_random_uuid()::text, '-', '');
  v_slug_sem text := 'mark044-s-' || replace(gen_random_uuid()::text, '-', '');
  v_email text;
  v_contact uuid;
  v_contact_sem uuid;
  v_exec uuid;
  v_exec_status text;
  v_enr_status text;
  v_n int;
  v_tot_antes int;
  v_tot_depois int;
  v_enc_antes int;
  v_enc_depois int;
BEGIN
  -- A4-016: contacts/interactions/companies/deals recusam user_id de conta inexistente
  -- (trigger user_id_existente). Os dois donos da prova nascem com conta em auth.users,
  -- como nas demais provas (carteira_visibilidade_vendedor.sql).
  v_dono := gen_random_uuid();
  v_outro := gen_random_uuid();
  INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
    (v_dono, 'mark044-dono-' || v_dono || '@example.test', '{}'::jsonb),
    (v_outro, 'mark044-outro-' || v_outro || '@example.test', '{}'::jsonb);
  INSERT INTO public.profiles (id, email, is_active)
  VALUES (v_dono, 'mark044-dono-' || v_dono || '@example.test', true),
         (v_outro, 'mark044-outro-' || v_outro || '@example.test', true)
  ON CONFLICT (id) DO UPDATE SET is_active = true;

  INSERT INTO public.nurturing_workflows (user_id, name, trigger_type, is_active)
  VALUES (v_dono, 'Prova MARK-044', 'manual', true) RETURNING id INTO v_wf;
  INSERT INTO public.nurturing_workflows (user_id, name, trigger_type, is_active)
  VALUES (v_dono, 'Prova MARK-044 pausado', 'manual', false) RETURNING id INTO v_wf_pausado;
  INSERT INTO public.nurturing_workflows (user_id, name, trigger_type, is_active)
  VALUES (v_outro, 'Prova MARK-044 alheio', 'manual', true) RETURNING id INTO v_wf_alheio;

  INSERT INTO public.forms (user_id, name, slug, nurturing_workflow_id, is_published)
  VALUES (v_dono, 'Prova MARK-044', v_slug, v_wf, true) RETURNING id INTO v_form;
  INSERT INTO public.forms (user_id, name, slug, nurturing_workflow_id, is_published)
  VALUES (v_dono, 'Prova MARK-044 pausado', v_slug_pausado, v_wf_pausado, true) RETURNING id INTO v_form_pausado;
  INSERT INTO public.forms (user_id, name, slug, nurturing_workflow_id, is_published)
  VALUES (v_dono, 'Prova MARK-044 alheio', v_slug_alheio, v_wf_alheio, true) RETURNING id INTO v_form_alheio;
  INSERT INTO public.forms (user_id, name, slug, nurturing_workflow_id, is_published)
  VALUES (v_dono, 'Prova MARK-044 sem fluxo', v_slug_sem, NULL, true) RETURNING id INTO v_form_sem;

  v_email := 'mark044-' || v_slug || '@example.test';
  SELECT total_enrolled, enrolled_count INTO v_tot_antes, v_enc_antes FROM public.nurturing_workflows WHERE id = v_wf;

  -- 1) submissao pelo caminho real do formulario publico
  PERFORM public.submit_public_form(v_slug, jsonb_build_object('name', 'Prova MARK044', 'email', v_email));

  SELECT contact_id INTO v_contact FROM public.form_submissions WHERE form_id = v_form ORDER BY created_at DESC LIMIT 1;
  IF v_contact IS NULL THEN
    RAISE EXCEPTION 'submissao do formulario nao criou/ligou contato';
  END IF;

  SELECT ex.id, ex.status INTO v_exec, v_exec_status
    FROM public.nurturing_executions ex
   WHERE ex.workflow_id = v_wf AND ex.contact_id = v_contact;
  IF v_exec IS NULL OR v_exec_status <> 'active' THEN
    RAISE EXCEPTION 'contato do formulario nao entrou em nurturing_executions (status %)', v_exec_status;
  END IF;

  SELECT status INTO v_enr_status
    FROM public.nurturing_enrollments
   WHERE workflow_id = v_wf AND contact_id = v_contact;
  IF v_enr_status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'contato do formulario nao entrou em nurturing_enrollments (status %)', v_enr_status;
  END IF;

  SELECT total_enrolled, enrolled_count INTO v_tot_depois, v_enc_depois FROM public.nurturing_workflows WHERE id = v_wf;
  IF v_tot_depois <> v_tot_antes + 1 OR v_enc_depois <> v_enc_antes + 1 THEN
    RAISE EXCEPTION 'contadores do fluxo nao subiram (total %->%, enrolled %->%)', v_tot_antes, v_tot_depois, v_enc_antes, v_enc_depois;
  END IF;

  -- 2) reenvio do mesmo formulario com o mesmo e-mail nao duplica nem infla contador
  PERFORM public.submit_public_form(v_slug, jsonb_build_object('name', 'Prova MARK044', 'email', v_email));
  SELECT count(*) INTO v_n FROM public.nurturing_executions WHERE workflow_id = v_wf AND contact_id = v_contact;
  IF v_n <> 1 THEN RAISE EXCEPTION 'reenvio duplicou nurturing_executions (%)', v_n; END IF;
  SELECT count(*) INTO v_n FROM public.nurturing_enrollments WHERE workflow_id = v_wf AND contact_id = v_contact;
  IF v_n <> 1 THEN RAISE EXCEPTION 'reenvio duplicou nurturing_enrollments (%)', v_n; END IF;
  SELECT total_enrolled, enrolled_count INTO v_tot_depois, v_enc_depois FROM public.nurturing_workflows WHERE id = v_wf;
  IF v_tot_depois <> v_tot_antes + 1 OR v_enc_depois <> v_enc_antes + 1 THEN
    RAISE EXCEPTION 'reenvio inflou contadores (total %, enrolled %)', v_tot_depois, v_enc_depois;
  END IF;

  -- 3) fluxo pausado nao recebe inscricao
  PERFORM public.submit_public_form(v_slug_pausado, jsonb_build_object('name', 'Prova Pausado', 'email', 'mark044-p-' || v_slug || '@example.test'));
  SELECT count(*) INTO v_n FROM public.nurturing_executions WHERE workflow_id = v_wf_pausado;
  IF v_n <> 0 THEN RAISE EXCEPTION 'fluxo pausado recebeu % inscricao(oes)', v_n; END IF;

  -- 4) fluxo de outro dono nao recebe inscricao
  PERFORM public.submit_public_form(v_slug_alheio, jsonb_build_object('name', 'Prova Alheio', 'email', 'mark044-o-' || v_slug || '@example.test'));
  SELECT count(*) INTO v_n FROM public.nurturing_executions WHERE workflow_id = v_wf_alheio;
  IF v_n <> 0 THEN RAISE EXCEPTION 'fluxo de outro dono recebeu % inscricao(oes)', v_n; END IF;

  -- 5) formulario sem fluxo nao inscreve ninguem
  PERFORM public.submit_public_form(v_slug_sem, jsonb_build_object('name', 'Prova Sem Fluxo', 'email', 'mark044-s-' || v_slug || '@example.test'));
  SELECT contact_id INTO v_contact_sem FROM public.form_submissions WHERE form_id = v_form_sem ORDER BY created_at DESC LIMIT 1;
  IF v_contact_sem IS NULL THEN RAISE EXCEPTION 'formulario sem fluxo nao criou contato'; END IF;
  SELECT count(*) INTO v_n FROM public.nurturing_executions WHERE contact_id = v_contact_sem;
  IF v_n <> 0 THEN RAISE EXCEPTION 'formulario sem fluxo inscreveu o contato'; END IF;

  -- 6) inscricao cancelada e retomada por nova submissao, sem mexer nos contadores
  UPDATE public.nurturing_executions SET status = 'cancelled' WHERE id = v_exec;
  UPDATE public.nurturing_enrollments SET status = 'cancelled' WHERE workflow_id = v_wf AND contact_id = v_contact;
  PERFORM public.submit_public_form(v_slug, jsonb_build_object('name', 'Prova MARK044', 'email', v_email));
  SELECT status INTO v_exec_status FROM public.nurturing_executions WHERE id = v_exec;
  IF v_exec_status <> 'active' THEN RAISE EXCEPTION 'inscricao cancelada nao foi retomada (status %)', v_exec_status; END IF;
  SELECT status INTO v_enr_status FROM public.nurturing_enrollments WHERE workflow_id = v_wf AND contact_id = v_contact;
  IF v_enr_status <> 'active' THEN RAISE EXCEPTION 'enrollment cancelado nao foi retomado (status %)', v_enr_status; END IF;

  -- 7) fluxo concluido nao recomeca (nao reenvia o mesmo conteudo)
  UPDATE public.nurturing_executions SET status = 'completed', completed_at = now() WHERE id = v_exec;
  UPDATE public.nurturing_enrollments SET status = 'completed', completed_at = now() WHERE workflow_id = v_wf AND contact_id = v_contact;
  PERFORM public.submit_public_form(v_slug, jsonb_build_object('name', 'Prova MARK044', 'email', v_email));
  SELECT status INTO v_exec_status FROM public.nurturing_executions WHERE id = v_exec;
  IF v_exec_status <> 'completed' THEN RAISE EXCEPTION 'fluxo concluido recomecou (status %)', v_exec_status; END IF;
  SELECT status INTO v_enr_status FROM public.nurturing_enrollments WHERE workflow_id = v_wf AND contact_id = v_contact;
  IF v_enr_status <> 'completed' THEN RAISE EXCEPTION 'enrollment concluido recomecou (status %)', v_enr_status; END IF;

  SELECT total_enrolled, enrolled_count INTO v_tot_depois, v_enc_depois FROM public.nurturing_workflows WHERE id = v_wf;
  IF v_tot_depois <> v_tot_antes + 1 OR v_enc_depois <> v_enc_antes + 1 THEN
    RAISE EXCEPTION 'retomada/concluido alterou contadores (total %, enrolled %)', v_tot_depois, v_enc_depois;
  END IF;

  RAISE NOTICE 'OK: formulario inscreve contato no nurturing';
END;
$teste$;

DO $anon$
BEGIN
  IF to_regprocedure('public.form_submissions_inscreve_nurturing()') IS NULL THEN RETURN; END IF;
  IF has_function_privilege('anon', 'public.form_submissions_inscreve_nurturing()', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon executa a funcao de trigger do formulario';
  END IF;
  IF has_function_privilege('authenticated', 'public.form_submissions_inscreve_nurturing()', 'EXECUTE') THEN
    RAISE EXCEPTION 'authenticated executa a funcao de trigger do formulario';
  END IF;
END;
$anon$;

ROLLBACK;
