-- Junção de cadastros repetidos: a volta devolve tudo e o lote respeita o que pessoa decidiu (20261231210500).
--   A. desfazer reabre os papéis da arquivada e fecha só os que a junção abriu; ligar um papel não mexe nos outros;
--   B. par desfeito, recusado ou à espera na fila nunca mais entra no lote nem volta para a fila;
--   C. o que não tem coluna id também é registrado e devolvido, e os vínculos voltam;
--   D. desfazer fora de ordem é recusado, dizendo qual junção desfazer antes;
--   E. carteira arquivada na empresa que fica assume a viva da repetida, e volta ao que era;
--   F. o que alguém mudou depois da junção não é arrastado, e a volta avisa;
--   G. vínculo principal que a junção desmarcou aparece no aviso da volta.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'volta.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'volta.example.invalid'), updated_at = now();
CREATE FUNCTION pg_temp.id(p text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$ SELECT md5('volta-' || p)::uuid $$;
INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
  (pg_temp.id('dono'), 'dono@volta.example.invalid', '{"first_name":"Prova","last_name":"Dono"}'),
  (pg_temp.id('gestor'), 'gestor@volta.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}');
INSERT INTO public.user_roles(user_id, role) VALUES (pg_temp.id('gestor'), 'manager') ON CONFLICT DO NOTHING;
INSERT INTO public.users(id, name) VALUES (987654321, 'Prova volta vendedor');
ALTER TABLE public.companies DISABLE TRIGGER trg_companies_cnpj_unico;
INSERT INTO public.companies(id, nome_crm, cnpj, user_id, is_customer, is_supplier, created_at) VALUES
  (pg_temp.id('fica'), 'Prova Volta Fica', '11222333000181', pg_temp.id('dono'), true, false, now() - interval '3 days'),
  (pg_temp.id('arquiva'), 'Prova Volta Arquiva', '11222333000181', pg_temp.id('dono'), true, true, now() - interval '2 days'),
  (pg_temp.id('terceira'), 'Prova Volta Terceira', '11222333000181', pg_temp.id('dono'), true, false, now() - interval '1 day');
ALTER TABLE public.companies ENABLE TRIGGER trg_companies_cnpj_unico;
INSERT INTO public.contacts(id, user_id, first_name, company_id) VALUES
  (pg_temp.id('contato'), pg_temp.id('dono'), 'Prova Volta', pg_temp.id('arquiva')),
  (pg_temp.id('contato2'), pg_temp.id('dono'), 'Prova Volta Dois', pg_temp.id('fica'));
-- Cada bloco se desfaz no fim (PV002): um caso não contamina o outro.

-- A
DO $a$
DECLARE r jsonb; abertos text[];
BEGIN
  BEGIN
    PERFORM public.empresa_papel_definir(pg_temp.id('arquiva'), 'parceiro', true);
    r := public.empresa_juntar_duplicada(pg_temp.id('fica'), pg_temp.id('arquiva'), 'prova papeis');
    SELECT array_agg(papel ORDER BY papel) INTO abertos FROM public.company_roles WHERE company_id = pg_temp.id('fica') AND encerrado_em IS NULL;
    IF abertos IS DISTINCT FROM ARRAY['cliente', 'fornecedor', 'parceiro'] THEN RAISE EXCEPTION 'A: a que fica não somou os papéis: %', abertos; END IF;
    PERFORM public.empresa_fusao_desfazer((r->>'fusao_id')::uuid);
    SELECT array_agg(papel ORDER BY papel) INTO abertos FROM public.company_roles WHERE company_id = pg_temp.id('arquiva') AND encerrado_em IS NULL;
    IF abertos IS DISTINCT FROM ARRAY['cliente', 'fornecedor', 'parceiro'] THEN RAISE EXCEPTION 'A: desfazer não reabriu os papéis da arquivada: %', abertos; END IF;
    SELECT array_agg(papel ORDER BY papel) INTO abertos FROM public.company_roles WHERE company_id = pg_temp.id('fica') AND encerrado_em IS NULL;
    IF abertos IS DISTINCT FROM ARRAY['cliente'] OR (SELECT is_supplier FROM public.companies WHERE id = pg_temp.id('fica')) THEN
      RAISE EXCEPTION 'A: a que ficou continuou com papel da junção: %', abertos;
    END IF;
    PERFORM public.empresa_papel_definir(pg_temp.id('arquiva'), 'transportadora', true);
    IF NOT (SELECT is_customer AND is_supplier AND is_carrier FROM public.companies WHERE id = pg_temp.id('arquiva')) THEN
      RAISE EXCEPTION 'A: ligar outro papel depois de desfazer derrubou um marcador';
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $a$;
DO $a2$
BEGIN
  BEGIN
    -- marcador sem papel aberto correspondente (cadastro antigo): ligar parceiro não pode mexer nele
    UPDATE public.company_roles SET encerrado_em = now() WHERE company_id = pg_temp.id('fica') AND papel = 'cliente' AND encerrado_em IS NULL;
    PERFORM public.empresa_papel_definir(pg_temp.id('fica'), 'parceiro', true);
    IF NOT (SELECT is_customer FROM public.companies WHERE id = pg_temp.id('fica')) THEN RAISE EXCEPTION 'A: ligar parceiro tirou o cliente'; END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $a2$;

DO $a3$
DECLARE antes jsonb; depois jsonb; via text;
BEGIN
  BEGIN
    -- cliente que também vira fornecedor ou transportadora (tela ou carga): o papel de cliente fica exatamente como estava
    SELECT to_jsonb(r) INTO antes FROM public.company_roles r WHERE r.company_id = pg_temp.id('fica') AND r.papel = 'cliente' AND r.encerrado_em IS NULL;
    FOREACH via IN ARRAY ARRAY['tela', 'carga', 'repetida'] LOOP
      IF via = 'tela' THEN
        IF public.empresa_papel_definir(pg_temp.id('fica'), 'fornecedor', true, 'revenda')->>'status' <> 'success' THEN RAISE EXCEPTION 'A: papel de fornecedor recusado'; END IF;
      ELSIF via = 'carga' THEN
        UPDATE public.companies SET is_carrier = true WHERE id = pg_temp.id('fica');
      ELSE
        PERFORM public.empresa_papel_definir(pg_temp.id('fica'), 'fornecedor', true), public.empresa_papel_definir(pg_temp.id('fica'), 'transportadora', true);
      END IF;
      SELECT to_jsonb(r) INTO depois FROM public.company_roles r WHERE r.company_id = pg_temp.id('fica') AND r.papel = 'cliente' AND r.encerrado_em IS NULL;
      IF antes IS NULL OR depois IS DISTINCT FROM antes OR NOT (SELECT is_customer FROM public.companies WHERE id = pg_temp.id('fica')) THEN
        RAISE EXCEPTION 'A: dar outro papel (%) mexeu no de cliente: % -> %', via, antes, depois;
      END IF;
    END LOOP;
    IF (SELECT count(*) FROM public.company_roles WHERE company_id = pg_temp.id('fica') AND encerrado_em IS NULL) <> 3
       OR (SELECT subtipo FROM public.company_roles WHERE company_id = pg_temp.id('fica') AND papel = 'fornecedor') <> 'revenda' THEN
      RAISE EXCEPTION 'A: papéis simultâneos errados ou repetidos';
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $a3$;

-- B
DO $b$
DECLARE n integer; caso uuid; r jsonb;
BEGIN
  BEGIN
    UPDATE public.companies SET deleted_at = now() WHERE id = pg_temp.id('terceira');
    UPDATE public.companies SET nome_crm = 'Prova Volta Fica' WHERE id = pg_temp.id('arquiva');
    PERFORM 1 FROM public.cnpj_repetido_juntar_claros(1000, false);
    IF (SELECT count(*) FROM public.companies WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva')) AND deleted_at IS NULL) <> 1 THEN RAISE EXCEPTION 'B: o par claro não foi juntado'; END IF;
    PERFORM public.empresa_fusao_desfazer(f.id) FROM public.empresa_fusoes f WHERE f.cnpj = '11222333000181' AND f.desfeita_em IS NULL;
    PERFORM 1 FROM public.cnpj_repetido_juntar_claros(1000, false);
    SELECT count(*) INTO n FROM public.companies WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva')) AND deleted_at IS NULL;
    IF n <> 2 THEN RAISE EXCEPTION 'B: o lote juntou de novo um par que alguém desfez'; END IF;
    PERFORM public.cnpj_repetido_enfileirar();
    IF EXISTS (SELECT 1 FROM public.fila_revisao WHERE chave_origem LIKE '11222333000181:%') THEN RAISE EXCEPTION 'B: par já decidido voltou para a fila'; END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $b$;
DO $b2$
DECLARE caso uuid; r jsonb;
BEGIN
  BEGIN
    UPDATE public.companies SET deleted_at = now() WHERE id = pg_temp.id('terceira');
    UPDATE public.companies SET nome_crm = 'Loja Norte' WHERE id = pg_temp.id('fica');
    UPDATE public.companies SET nome_crm = 'Padaria Sul' WHERE id = pg_temp.id('arquiva');
    PERFORM public.cnpj_repetido_enfileirar();
    SELECT id INTO caso FROM public.fila_revisao WHERE tipo = 'cnpj_repetido' AND chave_origem LIKE '11222333000181:%';
    -- à espera de decisão: nem corrigindo o nome o lote passa na frente da pessoa
    UPDATE public.companies SET nome_crm = 'Padaria Sul Loja Norte' WHERE id = pg_temp.id('arquiva');
    PERFORM 1 FROM public.cnpj_repetido_juntar_claros(1000, false);
    IF (SELECT count(*) FROM public.companies WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva')) AND deleted_at IS NULL) <> 2 THEN RAISE EXCEPTION 'B: o lote juntou um par à espera na fila'; END IF;
    PERFORM set_config('request.jwt.claim.sub', pg_temp.id('gestor')::text, true);
    PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.id('gestor'), 'role', 'authenticated', 'aal', 'aal1')::text, true);
    r := public.revisao_decidir(caso, 'recusada', 'São empresas diferentes');
    PERFORM set_config('request.jwt.claim.sub', '', true);
    PERFORM set_config('request.jwt.claims', '', true);
    IF r->>'status' <> 'success' THEN RAISE EXCEPTION 'B: recusa falhou: %', r; END IF;
    -- inverte quem ficaria (a repetida ganha contatos): continua sendo o mesmo par
    UPDATE public.contacts SET company_id = pg_temp.id('arquiva') WHERE id = pg_temp.id('contato2');
    PERFORM 1 FROM public.cnpj_repetido_juntar_claros(1000, false);
    PERFORM public.cnpj_repetido_enfileirar();
    IF (SELECT count(*) FROM public.companies WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva')) AND deleted_at IS NULL) <> 2
       OR (SELECT count(*) FROM public.fila_revisao WHERE chave_origem LIKE '11222333000181:%') <> 1 THEN
      RAISE EXCEPTION 'B: par recusado voltou ao lote ou à fila';
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $b2$;

-- C
DO $c$
DECLARE r jsonb; v uuid; nota jsonb;
BEGIN
  BEGIN
    INSERT INTO public.interactions(contact_id, company_id, channel, direction, user_id, type, data_interacao)
    VALUES (pg_temp.id('contato'), pg_temp.id('arquiva'), 'email', 'inbound', pg_temp.id('dono'), 'email', now());
    UPDATE public.companies SET updated_at = now() WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva'));
    SELECT jsonb_object_agg(id, lead_score) INTO nota FROM public.companies WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva'));
    INSERT INTO public.cadastro_triagem(contact_id, company_id, status, papel) VALUES (pg_temp.id('contato'), pg_temp.id('arquiva'), 'aplicado', 'cliente')
    ON CONFLICT (contact_id) DO UPDATE SET company_id = EXCLUDED.company_id;
    INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by)
    VALUES ('contact', pg_temp.id('contato2'), 'company', pg_temp.id('arquiva'), 'buyer', pg_temp.id('dono')) RETURNING id INTO v;
    r := public.empresa_juntar_duplicada(pg_temp.id('fica'), pg_temp.id('arquiva'), 'prova registro');
    IF (SELECT company_id FROM public.cadastro_triagem WHERE contact_id = pg_temp.id('contato')) <> pg_temp.id('fica')
       OR NOT EXISTS (SELECT 1 FROM public.empresa_fusoes f, jsonb_array_elements(f.movidos) m
                       WHERE f.id = (r->>'fusao_id')::uuid AND m->>'tabela' = 'cadastro_triagem' AND m->'ids' ? pg_temp.id('contato')::text) THEN
      RAISE EXCEPTION 'C: a triagem mudou sem registro';
    END IF;
    IF (SELECT to_id FROM public.entity_relationships WHERE id = v) <> pg_temp.id('fica') THEN RAISE EXCEPTION 'C: o vínculo não acompanhou a junção'; END IF;
    r := public.empresa_fusao_desfazer((r->>'fusao_id')::uuid);
    IF (SELECT company_id FROM public.cadastro_triagem WHERE contact_id = pg_temp.id('contato')) <> pg_temp.id('arquiva') THEN RAISE EXCEPTION 'C: desfazer não devolveu a triagem'; END IF;
    IF NOT EXISTS (SELECT 1 FROM public.entity_relationships WHERE id = v AND to_id = pg_temp.id('arquiva') AND ended_at IS NULL) THEN RAISE EXCEPTION 'C: desfazer não devolveu o vínculo'; END IF;
    IF (SELECT jsonb_object_agg(id, lead_score) FROM public.companies WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva'))) <> nota THEN RAISE EXCEPTION 'C: a pontuação não voltou'; END IF;
    IF r->'nao_devolvidos' <> '[]'::jsonb THEN RAISE EXCEPTION 'C: volta completa acusou falta: %', r; END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $c$;

-- D
DO $d$
DECLARE f1 uuid; f2 uuid; msg text;
BEGIN
  BEGIN
    f1 := (public.empresa_juntar_duplicada(pg_temp.id('fica'), pg_temp.id('arquiva'), 'primeira')->>'fusao_id')::uuid;
    f2 := (public.empresa_juntar_duplicada(pg_temp.id('terceira'), pg_temp.id('fica'), 'segunda')->>'fusao_id')::uuid;
    BEGIN
      PERFORM public.empresa_fusao_desfazer(f1);
    EXCEPTION WHEN object_not_in_prerequisite_state THEN msg := SQLERRM;
    END;
    IF msg IS NULL OR position(f2::text IN msg) = 0 THEN RAISE EXCEPTION 'D: desfez fora de ordem ou não disse qual vem antes: %', msg; END IF;
    IF (SELECT deleted_at FROM public.companies WHERE id = pg_temp.id('arquiva')) IS NULL OR (SELECT desfeita_em FROM public.empresa_fusoes WHERE id = f1) IS NOT NULL THEN
      RAISE EXCEPTION 'D: a recusa deixou mudança pela metade';
    END IF;
    PERFORM public.empresa_fusao_desfazer(f2);
    PERFORM public.empresa_fusao_desfazer(f1);
    IF (SELECT company_id FROM public.contacts WHERE id = pg_temp.id('contato')) <> pg_temp.id('arquiva')
       OR (SELECT count(*) FROM public.companies WHERE id IN (pg_temp.id('fica'), pg_temp.id('arquiva'), pg_temp.id('terceira')) AND deleted_at IS NULL) <> 3 THEN
      RAISE EXCEPTION 'D: na ordem certa, o contato não voltou para a primeira empresa';
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $d$;

-- E
DO $e$
DECLARE r jsonb;
BEGIN
  BEGIN
    INSERT INTO public.customers(company_id, vendedor_id, deleted_at) VALUES (pg_temp.id('fica'), NULL, now() - interval '1 day'), (pg_temp.id('arquiva'), 987654321, NULL)
    ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id, deleted_at = EXCLUDED.deleted_at;
    r := public.empresa_juntar_duplicada(pg_temp.id('fica'), pg_temp.id('arquiva'), 'prova carteira');
    IF NOT EXISTS (SELECT 1 FROM public.customers WHERE company_id = pg_temp.id('fica') AND vendedor_id = 987654321 AND deleted_at IS NULL) THEN
      RAISE EXCEPTION 'E: a empresa que ficou perdeu a carteira';
    END IF;
    PERFORM public.empresa_fusao_desfazer((r->>'fusao_id')::uuid);
    IF NOT EXISTS (SELECT 1 FROM public.customers WHERE company_id = pg_temp.id('fica') AND vendedor_id IS NULL AND deleted_at IS NOT NULL)
       OR NOT EXISTS (SELECT 1 FROM public.customers WHERE company_id = pg_temp.id('arquiva') AND vendedor_id = 987654321 AND deleted_at IS NULL) THEN
      RAISE EXCEPTION 'E: desfazer não devolveu a carteira';
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $e$;

-- F
DO $f$
DECLARE r jsonb;
BEGIN
  BEGIN
    r := public.empresa_juntar_duplicada(pg_temp.id('fica'), pg_temp.id('arquiva'), 'prova mudança');
    UPDATE public.contacts SET company_id = pg_temp.id('terceira') WHERE id = pg_temp.id('contato');
    r := public.empresa_fusao_desfazer((r->>'fusao_id')::uuid);
    IF (SELECT company_id FROM public.contacts WHERE id = pg_temp.id('contato')) <> pg_temp.id('terceira')
       OR NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r->'nao_devolvidos') x WHERE x->>'tabela' = 'contacts') THEN
      RAISE EXCEPTION 'F: arrastou o que alguém mudou, ou calou: %', r;
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $f$;

-- G
DO $g$
DECLARE r jsonb; da_fica uuid;
BEGIN
  BEGIN
    INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, is_primary, created_by)
    VALUES ('company', pg_temp.id('fica'), 'contact', pg_temp.id('contato'), 'buyer', true, pg_temp.id('dono')) RETURNING id INTO da_fica;
    INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, is_primary, created_by)
    VALUES ('company', pg_temp.id('arquiva'), 'contact', pg_temp.id('contato2'), 'buyer', true, pg_temp.id('dono'));
    r := public.empresa_juntar_duplicada(pg_temp.id('fica'), pg_temp.id('arquiva'), 'prova principal');
    r := public.empresa_fusao_desfazer((r->>'fusao_id')::uuid);
    IF NOT (SELECT is_primary FROM public.entity_relationships WHERE id = da_fica)
       AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r->'nao_devolvidos') x WHERE x->>'coluna' = 'is_primary' AND x->'ids' ? da_fica::text) THEN
      RAISE EXCEPTION 'G: o vínculo principal foi desmarcado e a volta não avisou: %', r;
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PV002', MESSAGE = 'desfaz o bloco';
  EXCEPTION WHEN SQLSTATE 'PV002' THEN NULL;
  END;
END $g$;
SELECT 'juncao_volta_e_lote: OK' AS result;
ROLLBACK;
