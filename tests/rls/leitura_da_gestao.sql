-- A gestão lê; vendedor e quem não tem papel não ganham nada; gestor não passa a gravar (migration 20261231148000).
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'leitura.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'leitura.example.invalid'), updated_at = now();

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

DO $prova$
DECLARE
  nada uuid := gen_random_uuid(); va uuid := gen_random_uuid(); vb uuid := gen_random_uuid(); g uuid := gen_random_uuid(); adm uuid := gen_random_uuid();
  co uuid; ct uuid; t record; ler text; gravar text;
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@leitura.example.invalid' FROM unnest(ARRAY[nada, va, vb, g, adm]) u;
  INSERT INTO public.profiles(id, email, is_active) SELECT u, u || '@leitura.example.invalid', true FROM unnest(ARRAY[nada, va, vb, g, adm]) u ON CONFLICT (id) DO UPDATE SET is_active = true;
  DELETE FROM public.user_roles WHERE user_id IN (nada, va, vb, g, adm);
  INSERT INTO public.user_roles(user_id, role) VALUES (va, 'salesperson'), (vb, 'salesperson'), (g, 'manager'), (adm, 'admin');
  INSERT INTO public.companies(nome_crm, user_id) VALUES ('Leitura', va) RETURNING id INTO co;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (va, co, 'Contato', 'De A') RETURNING id INTO ct;
  INSERT INTO public.company_phones(company_id, numero, numero_normalizado) VALUES (co, '20990000001', '20990000001');
  INSERT INTO public.company_emails(company_id, email) VALUES (co, 'e@leitura.example.invalid');
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES (ct, '20990000002', '20990000002');
  INSERT INTO public.contact_emails(contact_id, email) VALUES (ct, 'c@leitura.example.invalid');
  INSERT INTO public.deals(user_id, company_id, titulo) VALUES (va, co, 'Negócio de A');
  INSERT INTO public.interactions(user_id, contact_id, type, title) VALUES (va, ct, 'note', 'de A');

  -- tabela, filtro, coluna que se tenta gravar, administrador sem segundo fator lê?
  FOR t IN SELECT * FROM (VALUES ('company_phones', 'company_id = %L', co, 'observacao', '1'), ('company_emails', 'company_id = %L', co, 'observacao', '1'),
      ('contact_phones', 'contact_id = %L', ct, 'observacao', '0'), ('contact_emails', 'contact_id = %L', ct, 'contexto', '0'),
      ('contacts', 'id = %L', ct, 'notes', '0'), ('deals', 'company_id = %L', co, 'titulo', '0'), ('interactions', 'contact_id = %L', ct, 'title', '0')) x(tab, filtro, id, col, adm1) LOOP
    ler := format('SELECT 1 FROM public.%I WHERE ' || t.filtro, t.tab, t.id);
    gravar := format('UPDATE public.%I SET %I = %I WHERE ' || t.filtro, t.tab, t.col, t.col, t.id);
    PERFORM pg_temp.confere(t.tab || ', gestor lê', pg_temp.como(g, ler, 'aal1'), '1');
    PERFORM pg_temp.confere(t.tab || ', administrador lê', pg_temp.como(adm, ler), '1');
    PERFORM pg_temp.confere(t.tab || ', administrador sem segundo fator', pg_temp.como(adm, ler, 'aal1'), t.adm1);
    PERFORM pg_temp.confere(t.tab || ', dono lê', pg_temp.como(va, ler, 'aal1'), '1');
    PERFORM pg_temp.confere(t.tab || ', colega', pg_temp.como(vb, ler), '0');
    PERFORM pg_temp.confere(t.tab || ', sem papel', pg_temp.como(nada, ler), '0');
    PERFORM pg_temp.confere(t.tab || ', gestor não grava', regexp_replace(pg_temp.como(g, gravar), 'nega', '0'), '0');
    PERFORM pg_temp.confere(t.tab || ', gestor não apaga', regexp_replace(pg_temp.como(g, format('DELETE FROM public.%I WHERE ' || t.filtro, t.tab, t.id)), 'nega', '0'), '0');
  END LOOP;
  PERFORM pg_temp.confere('gestor não cria telefone', pg_temp.como(g, format('INSERT INTO public.company_phones(company_id, numero, numero_normalizado) VALUES (%L, ''20990000009'', ''20990000009'')', co)), 'nega');
  FOR t IN SELECT * FROM (VALUES ('company_emails', 'company_id', co), ('contact_emails', 'contact_id', ct)) x(tab, col, id) LOOP
    PERFORM pg_temp.confere(t.tab || ', dono altera', pg_temp.como(va, format('UPDATE public.%I SET contexto = ''x'' WHERE %I = %L', t.tab, t.col, t.id), 'aal1'), '1');
    PERFORM pg_temp.confere(t.tab || ', colega não apaga', regexp_replace(pg_temp.como(vb, format('DELETE FROM public.%I WHERE %I = %L', t.tab, t.col, t.id)), 'nega', '0'), '0');
    PERFORM pg_temp.confere(t.tab || ', dono apaga', pg_temp.como(va, format('DELETE FROM public.%I WHERE %I = %L', t.tab, t.col, t.id), 'aal1'), '1');
  END LOOP;
  PERFORM pg_temp.confere('dono segue gravando', pg_temp.como(va, format('UPDATE public.contact_phones SET observacao = ''x'' WHERE contact_id = %L', ct), 'aal1'), '1');
END $prova$;
SELECT 'leitura_da_gestao: OK' AS result;
ROLLBACK;
