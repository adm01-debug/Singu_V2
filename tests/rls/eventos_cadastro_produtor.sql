-- SI-02 · Produtor dos eventos de cadastro (migration 20261209190000).
-- Prova, com dado de teste revertido no fim:
--   * empresa nova publica empresa.criada; carga do Bitrix (importacao_bitrix) nao publica;
--   * enriquecimento (lead_score, porte_rf, situacao_rf) nao publica nada;
--   * mudanca de identidade publica empresa.atualizada com campos_alterados;
--   * troca de responsavel publica responsavel.alterado com o nome de quem sai e de quem entra;
--   * soft delete chega como empresa.atualizada com removida_em;
--   * app.bulk_import_mode = true cala o produtor (carga em massa);
--   * contato novo publica contato.criado com os dois ids; contato do Bitrix nao publica;
--   * payload nao leva lead_score, notes, CPF, nascimento nem nota pessoal;
--   * sem rota em evento_destinos o evento nasce sem entrega (kit 0.15.5: nem entra na outbox,
--     fica em evento_publicacao_falha); com rota, nasce uma pendente;
--   * a sessao do app (authenticated) nao chama eventos_publicar, mas o gatilho publica por ela.
BEGIN;

DO $teste$
DECLARE
  v_empresa uuid;
  v_contato uuid;
  v_a       uuid;
  v_b       uuid;
  v_nome_a  text;
  v_nome_b  text;
  v_n       int;
  v_tipo    text;
  v_dados   jsonb;
  v_ids     jsonb;
  v_chave   text;
BEGIN
  IF to_regclass('public.outbox') IS NULL THEN
    RAISE NOTICE 'SKIP: a fila do kit promo-tarefas (public.outbox) nao existe neste banco';
    RETURN;
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'public' AND p.proname = 'trg_companies_eventos_cadastro'
  ) THEN
    RAISE NOTICE 'SKIP: migration 20261209190000 ausente (produtor de cadastro nao instalado)';
    RETURN;
  END IF;

  SELECT id, full_name INTO v_a, v_nome_a FROM public.profiles ORDER BY id LIMIT 1;
  SELECT id, full_name INTO v_b, v_nome_b FROM public.profiles WHERE id <> v_a ORDER BY id LIMIT 1;
  IF v_a IS NULL OR v_b IS NULL THEN
    RAISE NOTICE 'SKIP: este banco nao tem dois perfis para trocar o responsavel';
    RETURN;
  END IF;

  -- Kit 0.15.5 (20261213231500): sem destino ativo que assine o tipo, eventos_publicar nao grava
  -- na outbox. A prova precisa de uma rota que assine tudo; a transacao e revertida no fim.
  INSERT INTO public.evento_destinos (nome, url, tipos, segredo_env)
  VALUES ('prova.si02.todos', 'https://prova-si02.example.invalid/todos', ARRAY['*'],
          'PROMO_EVENTOS_WEBHOOK_SECRET_PROVA')
  ON CONFLICT (nome) DO UPDATE SET ativo = true, tipos = EXCLUDED.tipos;

  -- 1. Empresa nova publica empresa.criada, so com identidade no payload.
  INSERT INTO public.companies (nome_crm, razao_social, cnpj, user_id, lead_score, notes)
  VALUES ('Prova SI-02', 'Prova SI-02 Ltda', '12.345.678/0001-95', v_a, 70, 'nota interna do vendedor')
  RETURNING id INTO v_empresa;

  SELECT count(*) INTO v_n FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_n <> 1 THEN RAISE EXCEPTION 'empresa.criada: esperava 1 evento, veio %', v_n; END IF;
  SELECT tipo, dados, chave_unica INTO v_tipo, v_dados, v_chave
    FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_tipo <> 'empresa.criada' THEN RAISE EXCEPTION 'tipo publicado: %', v_tipo; END IF;
  IF v_chave <> 'empresa:' || v_empresa::text || ':criada' THEN RAISE EXCEPTION 'chave_unica: %', v_chave; END IF;
  IF v_dados ->> 'cnpj' <> '12345678000195' THEN RAISE EXCEPTION 'cnpj do evento: %', v_dados ->> 'cnpj'; END IF;
  IF v_dados ? 'lead_score' OR v_dados ? 'notes' THEN RAISE EXCEPTION 'payload levou dado interno: %', v_dados; END IF;
  IF v_dados ->> 'responsavel_id' <> v_a::text THEN RAISE EXCEPTION 'responsavel do evento: %', v_dados; END IF;

  -- 2. Carga do Bitrix nao e empresa nova.
  DELETE FROM public.outbox_entregas WHERE evento_id IN
    (SELECT evento_id FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text);
  DELETE FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  INSERT INTO public.companies (nome_crm, razao_social, importacao_bitrix)
  VALUES ('Prova SI-02 importada', 'Prova SI-02 importada Ltda', '{"lote": 7}'::jsonb);
  SELECT count(*) INTO v_n FROM public.outbox WHERE dados ->> 'nome_crm' = 'Prova SI-02 importada';
  IF v_n <> 0 THEN RAISE EXCEPTION 'carga do Bitrix publicou % evento(s)', v_n; END IF;

  -- 3. Enriquecimento nao publica.
  UPDATE public.companies SET lead_score = 95, porte_rf = 'DEMAIS', situacao_rf = 'ATIVA' WHERE id = v_empresa;
  SELECT count(*) INTO v_n FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_n <> 0 THEN RAISE EXCEPTION 'enriquecimento publicou % evento(s)', v_n; END IF;

  -- 4. Identidade mudou: empresa.atualizada com campos_alterados.
  UPDATE public.companies SET razao_social = 'Prova SI-02 S/A', is_customer = true WHERE id = v_empresa;
  SELECT tipo, dados INTO v_tipo, v_dados
    FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_tipo <> 'empresa.atualizada' THEN RAISE EXCEPTION 'tipo depois da identidade: %', v_tipo; END IF;
  IF v_dados -> 'campos_alterados' <> '["is_customer","razao_social"]'::jsonb THEN
    RAISE EXCEPTION 'campos_alterados: %', v_dados -> 'campos_alterados';
  END IF;
  DELETE FROM public.outbox_entregas WHERE evento_id IN
    (SELECT evento_id FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text);
  DELETE FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;

  -- 5. Troca de responsavel: evento proprio, com os dois nomes, e sem empresa.atualizada.
  UPDATE public.companies SET user_id = v_b WHERE id = v_empresa;
  SELECT count(*) INTO v_n FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_n <> 1 THEN RAISE EXCEPTION 'troca de responsavel: % evento(s)', v_n; END IF;
  SELECT tipo, dados INTO v_tipo, v_dados
    FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_tipo <> 'responsavel.alterado' THEN RAISE EXCEPTION 'tipo da troca: %', v_tipo; END IF;
  IF v_dados ->> 'responsavel_anterior_id' <> v_a::text OR v_dados ->> 'responsavel_id' <> v_b::text THEN
    RAISE EXCEPTION 'ids da troca: %', v_dados;
  END IF;
  IF v_nome_a IS NOT NULL AND v_dados ->> 'responsavel_anterior_nome' IS DISTINCT FROM v_nome_a THEN
    RAISE EXCEPTION 'nome de quem sai: %', v_dados ->> 'responsavel_anterior_nome';
  END IF;
  IF v_nome_b IS NOT NULL AND v_dados ->> 'responsavel_nome' IS DISTINCT FROM v_nome_b THEN
    RAISE EXCEPTION 'nome de quem entra: %', v_dados ->> 'responsavel_nome';
  END IF;
  DELETE FROM public.outbox_entregas WHERE evento_id IN
    (SELECT evento_id FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text);
  DELETE FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;

  -- 6. Carga em massa cala o produtor.
  PERFORM set_config('app.bulk_import_mode', 'true', true);
  UPDATE public.companies SET razao_social = 'Prova SI-02 em carga' WHERE id = v_empresa;
  SELECT count(*) INTO v_n FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_n <> 0 THEN RAISE EXCEPTION 'carga em massa publicou % evento(s)', v_n; END IF;
  PERFORM set_config('app.bulk_import_mode', 'false', true);

  -- 7. Sem rota ativa o evento nasce sem entrega.
  UPDATE public.evento_destinos SET ativo = false WHERE nome = 'prova.si02.todos';
  UPDATE public.companies SET nome_fantasia = 'Prova SI-02' WHERE id = v_empresa;
  SELECT count(*) INTO v_n FROM public.outbox_entregas e
    JOIN public.outbox o ON o.evento_id = e.evento_id
   WHERE o.ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_n <> 0 THEN RAISE EXCEPTION 'sem rota, criou % entrega(s)', v_n; END IF;
  DELETE FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  UPDATE public.evento_destinos SET ativo = true WHERE nome = 'prova.si02.todos';

  -- 8. Com rota que assina o tipo, nasce uma entrega pendente.
  INSERT INTO public.evento_destinos (nome, url, tipos, segredo_env)
  VALUES ('prova.si02', 'https://prova-si02.example.invalid/eventos',
          ARRAY['empresa.atualizada'], 'PROMO_EVENTOS_WEBHOOK_SECRET_PROVA');
  UPDATE public.companies SET ramo_atividade = 'Cooperativa de credito' WHERE id = v_empresa;
  SELECT count(*) INTO v_n FROM public.outbox_entregas e
    JOIN public.outbox o ON o.evento_id = e.evento_id
   WHERE o.ids ->> 'singu_empresa_id' = v_empresa::text AND e.status = 'pendente' AND e.destino = 'prova.si02';
  IF v_n <> 1 THEN RAISE EXCEPTION 'com rota, % entrega(s) pendente(s)', v_n; END IF;

  -- 9. Idempotencia: a mesma chave_unica nao duplica.
  SELECT chave_unica INTO v_chave
    FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text AND tipo = 'empresa.atualizada';
  PERFORM public.eventos_publicar('empresa.atualizada', 'singu', '{}'::jsonb,
                                  jsonb_build_object('singu_empresa_id', v_empresa::text), v_chave);
  SELECT count(*) INTO v_n FROM public.outbox WHERE chave_unica = v_chave;
  IF v_n <> 1 THEN RAISE EXCEPTION 'chave repetida gerou % evento(s)', v_n; END IF;
  DELETE FROM public.outbox_entregas WHERE evento_id IN
    (SELECT evento_id FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text);
  DELETE FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;

  -- 10. Soft delete chega como empresa.atualizada com removida_em.
  UPDATE public.companies SET deleted_at = now() WHERE id = v_empresa;
  SELECT tipo, dados INTO v_tipo, v_dados
    FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;
  IF v_tipo <> 'empresa.atualizada' OR v_dados -> 'campos_alterados' <> '["deleted_at"]'::jsonb
     OR NOT (v_dados ? 'removida_em') THEN
    RAISE EXCEPTION 'soft delete publicou %, %', v_tipo, v_dados;
  END IF;

  -- 11. Contato novo: contato.criado com os dois ids e sem dado pessoal sensivel.
  INSERT INTO public.contacts (company_id, first_name, last_name, email, phone, cpf, personal_notes, user_id)
  VALUES (v_empresa, 'Prova', 'SI-02', 'prova.si02@example.invalid', '+5544999990000',
          '123.456.789-09', 'gosta de vinho', v_b)
  RETURNING id INTO v_contato;
  SELECT tipo, dados, ids INTO v_tipo, v_dados, v_ids
    FROM public.outbox WHERE ids ->> 'singu_contato_id' = v_contato::text
   ORDER BY ocorrido_em, tipo
   LIMIT 1;
  IF v_tipo <> 'contato.criado' THEN RAISE EXCEPTION 'tipo do contato: %', v_tipo; END IF;
  IF v_ids ->> 'singu_empresa_id' <> v_empresa::text THEN RAISE EXCEPTION 'ids do contato: %', v_ids; END IF;
  IF v_dados ? 'cpf' OR v_dados ? 'personal_notes' OR v_dados ? 'data_nascimento' THEN
    RAISE EXCEPTION 'payload do contato levou dado pessoal: %', v_dados;
  END IF;
  IF v_dados ->> 'telefone' <> '+5544999990000' THEN RAISE EXCEPTION 'telefone do contato: %', v_dados; END IF;
  DELETE FROM public.outbox_entregas WHERE evento_id IN
    (SELECT evento_id FROM public.outbox WHERE ids ->> 'singu_contato_id' = v_contato::text);
  DELETE FROM public.outbox WHERE ids ->> 'singu_contato_id' = v_contato::text;

  -- 12. Contato do sincronismo do Bitrix nao publica.
  INSERT INTO public.contacts (company_id, first_name, bitrix_contact_id, user_id)
  VALUES (v_empresa, 'Prova Bitrix SI-02', 424242, v_a);
  SELECT count(*) INTO v_n FROM public.outbox WHERE dados ->> 'primeiro_nome' = 'Prova Bitrix SI-02';
  IF v_n <> 0 THEN RAISE EXCEPTION 'contato do Bitrix publicou % evento(s)', v_n; END IF;

  -- 13. Mudanca de canal publica contato.atualizado; nota pessoal nao publica.
  UPDATE public.contacts SET whatsapp = '+5544988887777' WHERE id = v_contato;
  SELECT tipo, dados INTO v_tipo, v_dados
    FROM public.outbox WHERE ids ->> 'singu_contato_id' = v_contato::text
   ORDER BY ocorrido_em, tipo
   LIMIT 1;
  IF v_tipo <> 'contato.atualizado' OR v_dados -> 'campos_alterados' <> '["whatsapp"]'::jsonb THEN
    RAISE EXCEPTION 'contato.atualizado: %, %', v_tipo, v_dados;
  END IF;
  DELETE FROM public.outbox_entregas WHERE evento_id IN
    (SELECT evento_id FROM public.outbox WHERE ids ->> 'singu_contato_id' = v_contato::text);
  DELETE FROM public.outbox WHERE ids ->> 'singu_contato_id' = v_contato::text;
  UPDATE public.contacts SET personal_notes = 'anotacao do vendedor' WHERE id = v_contato;
  SELECT count(*) INTO v_n FROM public.outbox WHERE ids ->> 'singu_contato_id' = v_contato::text;
  IF v_n <> 0 THEN RAISE EXCEPTION 'nota pessoal publicou % evento(s)', v_n; END IF;

  RAISE NOTICE 'OK — produtor SI-02: 5 tipos, carga calada, identidade filtrada, rota e idempotencia';
END $teste$;

-- 14. A sessao do app nao chama eventos_publicar na mao, mas o gatilho publica por ela.
DO $app$
DECLARE
  v_empresa uuid;
  v_n       int;
BEGIN
  IF to_regclass('public.outbox') IS NULL OR NOT EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'public' AND p.proname = 'trg_companies_eventos_cadastro'
  ) THEN
    RAISE NOTICE 'SKIP: produtor de cadastro nao instalado';
    RETURN;
  END IF;

  INSERT INTO public.companies (nome_crm, razao_social, user_id)
  VALUES ('Prova SI-02 app', 'Prova SI-02 app Ltda', (SELECT id FROM public.profiles ORDER BY id LIMIT 1))
  RETURNING id INTO v_empresa;
  DELETE FROM public.outbox_entregas WHERE evento_id IN
    (SELECT evento_id FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text);
  DELETE FROM public.outbox WHERE ids ->> 'singu_empresa_id' = v_empresa::text;

  EXECUTE 'SET LOCAL ROLE authenticated';
  BEGIN
    PERFORM public.eventos_publicar('empresa.atualizada', 'singu', '{}'::jsonb, '{}'::jsonb, 'prova-na-mao');
    RAISE EXCEPTION 'authenticated conseguiu chamar eventos_publicar';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  EXECUTE 'RESET ROLE';

  RAISE NOTICE 'OK — authenticated nao publica na mao (a porta e o gatilho SECURITY DEFINER)';
END $app$;

ROLLBACK;
