-- O que o vínculo abre do contato (20261226200000). Decisão: o vendedor da segunda empresa vê nome, cargo, empresa e
-- contato comercial; não vê CPF, nascimento, família nem anotações pessoais, nem nada que dependa da linha do contato.
--   A. a função entrega só os campos comerciais; a linha do contato e as tabelas que dependem dela seguem fechadas;
--   B. só cria vínculo quem tem acesso próprio ao contato (nem vínculo nem compartilhamento servem);
--   C. dono e admin encerram qualquer vínculo do contato, e o acesso acaba na hora;
--   D. vínculo encerrado não reabre, nem por quem criou;
--   E. telefone: sai o fixo de verdade; celular, e fixo com cara de celular antigo, só depois que alguém confirma que
--      é da empresa. Carga não confirma; trocar o número ou marcar como pessoal desfaz a confirmação.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'vinculo.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'vinculo.example.invalid'), updated_at = now();
CREATE FUNCTION pg_temp.id(p text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$ SELECT md5('vinculo-' || p)::uuid $$;
CREATE FUNCTION pg_temp.entrar(p text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', md5('vinculo-' || p)::uuid::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', md5('vinculo-' || p)::uuid, 'role', 'authenticated', 'aal', 'aal2')::text, true);
END $$;
INSERT INTO auth.users(id, email, raw_user_meta_data)
SELECT pg_temp.id(u), u || '@vinculo.example.invalid', jsonb_build_object('first_name', 'Prova', 'last_name', u) FROM unnest(ARRAY['dono', 'vendedor', 'convidado', 'admin']) u;
INSERT INTO public.profiles(id, email, is_active) SELECT u.id, u.email, true FROM auth.users u WHERE u.email LIKE '%@vinculo.example.invalid'
ON CONFLICT (id) DO UPDATE SET is_active = true;
INSERT INTO public.users(id, name) VALUES (987654322, 'Prova vinculo vendedor'), (987654323, 'Prova vinculo convidado');
UPDATE public.profiles SET bitrix_user_id = 987654322 WHERE id = pg_temp.id('vendedor');
UPDATE public.profiles SET bitrix_user_id = 987654323 WHERE id = pg_temp.id('convidado');
INSERT INTO public.user_roles(user_id, role) VALUES (pg_temp.id('vendedor'), 'salesperson'), (pg_temp.id('convidado'), 'salesperson'), (pg_temp.id('admin'), 'admin') ON CONFLICT DO NOTHING;
INSERT INTO public.companies(id, nome_crm, user_id) VALUES
  (pg_temp.id('principal'), 'Prova Vinculo Principal', pg_temp.id('dono')), (pg_temp.id('segunda'), 'Prova Vinculo Segunda', pg_temp.id('dono')),
  (pg_temp.id('terceira'), 'Prova Vinculo Terceira', pg_temp.id('admin')), (pg_temp.id('do_convidado'), 'Prova Vinculo Convidado', pg_temp.id('admin'));
INSERT INTO public.customers(company_id, vendedor_id) VALUES (pg_temp.id('segunda'), 987654322), (pg_temp.id('terceira'), 987654322), (pg_temp.id('do_convidado'), 987654323)
ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
INSERT INTO public.contacts(id, user_id, first_name, last_name, company_id, role_title, cpf, data_nascimento, personal_notes, family_info)
VALUES (pg_temp.id('contato'), pg_temp.id('dono'), 'Ana', 'Prova', pg_temp.id('principal'), 'Compradora', '11122233344', '1980-01-01', 'anotação pessoal', 'dois filhos');
INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado, phone_type, is_primary) VALUES
  (pg_temp.id('contato'), '14988880000', '14988880000', 'celular_pessoal', true), (pg_temp.id('contato'), '1433330000', '1433330000', 'fixo_comercial', false);
INSERT INTO public.contact_emails(contact_id, email, email_type, is_primary) VALUES
  (pg_temp.id('contato'), 'ana.prova@gmail.com', 'pessoal', true), (pg_temp.id('contato'), 'ana@empresa.invalid', 'corporativo', false);
INSERT INTO public.suggested_rapport_intel(contact_id, user_id, type, value, source, status) VALUES (pg_temp.id('contato'), pg_temp.id('dono'), 'hobby', 'pesca', 'x', 'pending');
INSERT INTO public.cadastro_triagem(contact_id, company_id, status, papel) VALUES (pg_temp.id('contato'), pg_temp.id('principal'), 'aplicado', 'cliente') ON CONFLICT (contact_id) DO NOTHING;
SELECT pg_temp.entrar('dono');
SET LOCAL ROLE authenticated;
INSERT INTO public.entity_relationships(id, from_type, from_id, to_type, to_id, role, created_by)
VALUES (pg_temp.id('vinculo'), 'contact', pg_temp.id('contato'), 'company', pg_temp.id('segunda'), 'employee_of', pg_temp.id('dono'));
RESET ROLE;
-- Cada bloco se desfaz no fim (PV002): um caso não contamina o outro.

-- A
DO $a$
DECLARE l jsonb; n integer; barrado boolean; autor text;
BEGIN
  BEGIN
    PERFORM pg_temp.entrar('vendedor');
    EXECUTE 'SET LOCAL ROLE authenticated';
    SELECT count(*) INTO n FROM public.contacts WHERE id = pg_temp.id('contato');
    IF n <> 0 THEN RAISE EXCEPTION 'A: o vínculo abriu a linha inteira do contato'; END IF;
    SELECT (SELECT count(*) FROM public.suggested_rapport_intel WHERE contact_id = pg_temp.id('contato')) + (SELECT count(*) FROM public.cadastro_triagem WHERE contact_id = pg_temp.id('contato'))
         + (SELECT count(*) FROM public.contact_phones WHERE contact_id = pg_temp.id('contato')) + (SELECT count(*) FROM public.contact_emails WHERE contact_id = pg_temp.id('contato')) INTO n;
    IF n <> 0 THEN RAISE EXCEPTION 'A: o vínculo abriu % linha(s) de tabelas ligadas ao contato', n; END IF;
    UPDATE public.suggested_rapport_intel SET value = 'trocado' WHERE contact_id = pg_temp.id('contato');
    GET DIAGNOSTICS n = ROW_COUNT;
    IF n <> 0 THEN RAISE EXCEPTION 'A: o vínculo deixou alterar a sugestão de rapport'; END IF;
    FOREACH autor IN ARRAY ARRAY['dono', 'vendedor'] LOOP
      barrado := false;
      BEGIN
        INSERT INTO public.suggested_rapport_intel(contact_id, user_id, type, value, source, status) VALUES (pg_temp.id('contato'), pg_temp.id(autor), 'hobby', 'b', 'c', 'pending');
      EXCEPTION WHEN insufficient_privilege THEN barrado := true;
      END;
      IF NOT barrado THEN RAISE EXCEPTION 'A: incluiu sugestão de rapport, em nome de %, para contato que não enxerga', autor; END IF;
    END LOOP;
    SELECT count(*), max(to_jsonb(x)::text)::jsonb INTO n, l FROM public.empresa_contatos_vinculados(pg_temp.id('segunda')) x;
    EXECUTE 'RESET ROLE';
    IF n <> 1 OR l->>'nome' <> 'Ana Prova' OR l->>'cargo' <> 'Compradora' OR l->>'empresa' <> 'Prova Vinculo Principal'
       OR l->>'telefone' <> '1433330000' OR l->>'email' <> 'ana@empresa.invalid' OR (l->>'abre_ficha')::boolean THEN
      RAISE EXCEPTION 'A: campos comerciais errados: %', l;
    END IF;
    IF l::text ~ '11122233344|1980|pessoal|filhos|14988880000|gmail' OR (SELECT count(*) FROM jsonb_object_keys(l)) <> 10 THEN RAISE EXCEPTION 'A: saiu dado pessoal: %', l; END IF;
    -- quem enxerga o contato continua podendo sugerir
    PERFORM pg_temp.entrar('dono');
    EXECUTE 'SET LOCAL ROLE authenticated';
    INSERT INTO public.suggested_rapport_intel(contact_id, user_id, type, value, source, status) VALUES (pg_temp.id('contato'), pg_temp.id('dono'), 'hobby', 'xadrez', 'x', 'pending');
    EXECUTE 'RESET ROLE';
    -- quem não enxerga a segunda empresa não recebe nada
    PERFORM pg_temp.entrar('convidado');
    EXECUTE 'SET LOCAL ROLE authenticated';
    SELECT count(*) INTO n FROM public.empresa_contatos_vinculados(pg_temp.id('segunda'));
    EXECUTE 'RESET ROLE';
    IF n <> 0 THEN RAISE EXCEPTION 'A: vendedor de outra carteira recebeu o contato'; END IF;
    IF has_function_privilege('anon', 'public.empresa_contatos_vinculados(uuid)', 'EXECUTE') THEN RAISE EXCEPTION 'A: anon executa a função'; END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $a$;

-- B
DO $b$
DECLARE q record; barrado boolean;
BEGIN
  BEGIN
    INSERT INTO public.user_contacts_link(user_id, contact_id, permission, shared_by) VALUES (pg_temp.id('convidado'), pg_temp.id('contato'), 'view', pg_temp.id('dono'));
    FOR q IN SELECT * FROM (VALUES ('vendedor', 'terceira'), ('vendedor', 'segunda'), ('convidado', 'do_convidado')) v(quem, empresa) LOOP
      barrado := false;
      PERFORM pg_temp.entrar(q.quem);
      EXECUTE 'SET LOCAL ROLE authenticated';
      BEGIN
        INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by)
        VALUES ('contact', md5('vinculo-contato')::uuid, 'company', md5('vinculo-' || q.empresa)::uuid, 'buyer', md5('vinculo-' || q.quem)::uuid);
      EXCEPTION WHEN insufficient_privilege OR raise_exception THEN barrado := true;
      END;
      EXECUTE 'RESET ROLE';
      IF NOT barrado THEN RAISE EXCEPTION 'B: % criou vínculo próprio sem acesso próprio ao contato', q.quem; END IF;
    END LOOP;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $b$;

-- C (encerram: o dono, mesmo sem enxergar a outra empresa; e o admin, que não lê contacts)
DO $c$
DECLARE quem text; n integer;
BEGIN
  BEGIN
    INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by)
    VALUES ('contact', pg_temp.id('contato'), 'company', pg_temp.id('terceira'), 'buyer', pg_temp.id('admin'));
    FOREACH quem IN ARRAY ARRAY['dono', 'admin'] LOOP
      PERFORM pg_temp.entrar(quem);
      EXECUTE 'SET LOCAL ROLE authenticated';
      SELECT count(*) INTO n FROM public.contato_empresas(md5('vinculo-contato')::uuid) WHERE vinculo_id IS NOT NULL;
      IF n <> 2 THEN RAISE EXCEPTION 'C: % enxerga % de 2 vínculos do contato', quem, n; END IF;
      BEGIN
        UPDATE public.entity_relationships SET ended_at = current_date WHERE from_id = md5('vinculo-contato')::uuid AND ended_at IS NULL;
        GET DIAGNOSTICS n = ROW_COUNT;
        EXECUTE 'RESET ROLE';
        IF n <> 2 THEN RAISE EXCEPTION 'C: % encerrou % de 2 vínculos', quem, n; END IF;
        PERFORM pg_temp.entrar('vendedor');
        EXECUTE 'SET LOCAL ROLE authenticated';
        SELECT (SELECT count(*) FROM public.empresa_contatos_vinculados(md5('vinculo-segunda')::uuid)) + (SELECT count(*) FROM public.empresa_contatos_vinculados(md5('vinculo-terceira')::uuid))
             + (SELECT count(*) FROM public.contacts WHERE id = md5('vinculo-contato')::uuid) INTO n;
        EXECUTE 'RESET ROLE';
        IF n <> 0 THEN RAISE EXCEPTION 'C: encerrado por %, o acesso continuou', quem; END IF;
        RAISE EXCEPTION USING ERRCODE = 'PV001', MESSAGE = 'desfaz a rodada';
      EXCEPTION WHEN SQLSTATE 'PV001' THEN NULL;
      END;
      EXECUTE 'RESET ROLE';
    END LOOP;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $c$;

-- D
DO $d$
DECLARE n integer; barrado boolean := false;
BEGIN
  BEGIN
    UPDATE public.entity_relationships SET ended_at = current_date WHERE id = pg_temp.id('vinculo');
    PERFORM pg_temp.entrar('dono');
    EXECUTE 'SET LOCAL ROLE authenticated';
    BEGIN
      UPDATE public.entity_relationships SET ended_at = NULL WHERE id = pg_temp.id('vinculo');
    EXCEPTION WHEN insufficient_privilege THEN barrado := true;
    END;
    IF NOT barrado THEN RAISE EXCEPTION 'D: vínculo encerrado foi reaberto por quem o criou'; END IF;
    -- religar é abrir outro, com acesso próprio
    INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by)
    VALUES ('contact', pg_temp.id('contato'), 'company', pg_temp.id('segunda'), 'employee_of', pg_temp.id('dono'));
    GET DIAGNOSTICS n = ROW_COUNT;
    EXECUTE 'RESET ROLE';
    IF n <> 1 THEN RAISE EXCEPTION 'D: o dono não conseguiu abrir vínculo novo'; END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $d$;

-- E
DO $e$
DECLARE q record; tel text; fone uuid; por uuid; em timestamptz;
BEGIN
  BEGIN
    DELETE FROM public.contact_phones WHERE contact_id = pg_temp.id('contato');
    FOR q IN SELECT * FROM (VALUES
        ('14999990001', false, 'celular'), ('1488880002', false, 'fixo com cara de celular antigo'), ('1433330003', true, 'fixo'), ('08001234567', true, '0800')) v(num, sai, nome) LOOP
      -- numero_da_empresa = true vindo de carga (sem usuário) não vale como confirmação
      PERFORM set_config('request.jwt.claim.sub', '', true);
      PERFORM set_config('request.jwt.claims', '', true);
      INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado, is_primary, numero_da_empresa) VALUES (pg_temp.id('contato'), q.num, q.num, true, true) RETURNING id INTO fone;
      PERFORM pg_temp.entrar('vendedor');
      EXECUTE 'SET LOCAL ROLE authenticated';
      SELECT x.telefone INTO tel FROM public.empresa_contatos_vinculados(pg_temp.id('segunda')) x;
      EXECUTE 'RESET ROLE';
      IF (tel IS NOT NULL) <> q.sai THEN RAISE EXCEPTION 'E: % sem confirmação: esperado sair=%, veio %', q.nome, q.sai, tel; END IF;

      -- quem não tem acesso ao contato não confirma; o dono confirma, e fica quem e quando
      PERFORM pg_temp.entrar('vendedor');
      EXECUTE 'SET LOCAL ROLE authenticated';
      UPDATE public.contact_phones SET numero_da_empresa = true WHERE id = fone;
      EXECUTE 'RESET ROLE';
      IF (SELECT numero_da_empresa FROM public.contact_phones WHERE id = fone) THEN RAISE EXCEPTION 'E: a segunda empresa confirmou o telefone'; END IF;
      PERFORM pg_temp.entrar('dono');
      EXECUTE 'SET LOCAL ROLE authenticated';
      UPDATE public.contact_phones SET numero_da_empresa = true, numero_da_empresa_por = pg_temp.id('vendedor'), numero_da_empresa_em = 'epoch' WHERE id = fone;
      EXECUTE 'RESET ROLE';
      SELECT numero_da_empresa_por, numero_da_empresa_em INTO por, em FROM public.contact_phones WHERE id = fone;
      IF por IS DISTINCT FROM pg_temp.id('dono') OR em IS DISTINCT FROM now() THEN RAISE EXCEPTION 'E: confirmação sem autor ou data de verdade: % %', por, em; END IF;
      PERFORM pg_temp.entrar('vendedor');
      EXECUTE 'SET LOCAL ROLE authenticated';
      SELECT x.telefone INTO tel FROM public.empresa_contatos_vinculados(pg_temp.id('segunda')) x;
      EXECUTE 'RESET ROLE';
      IF tel IS DISTINCT FROM q.num THEN RAISE EXCEPTION 'E: % confirmado não saiu: %', q.nome, tel; END IF;

      -- trocar o número ou marcar como pessoal desfaz
      UPDATE public.contact_phones SET numero = '14999990009' WHERE id = fone;
      IF (SELECT numero_da_empresa FROM public.contact_phones WHERE id = fone) THEN RAISE EXCEPTION 'E: número novo herdou a confirmação do antigo'; END IF;
      PERFORM pg_temp.entrar('dono');
      UPDATE public.contact_phones SET numero_da_empresa = true WHERE id = fone;
      UPDATE public.contact_phones SET phone_type = 'celular_pessoal' WHERE id = fone;
      IF (SELECT numero_da_empresa FROM public.contact_phones WHERE id = fone) THEN RAISE EXCEPTION 'E: telefone pessoal continuou confirmado como da empresa'; END IF;
      DELETE FROM public.contact_phones WHERE contact_id = pg_temp.id('contato');
    END LOOP;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $e$;
SELECT 'vinculo_acesso_ao_contato: OK' AS result;
ROLLBACK;
