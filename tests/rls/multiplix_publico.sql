-- Público do Multiplix (migration 20270101110000): busca, contagem e destinatários por escopo.
--   1. vendedor recebe inteira a empresa da carteira dele;
--   2. empresa de outra carteira sai só com company_id e 'fora_do_escopo', sem dizer se está inativa; pedida pelo contato,
--      nem o company_id volta;
--   3. empresa inativa do próprio escopo sai só com company_id e 'destino_invalido', até para admin;
--   4. admin, "todos os clientes" e "fornecedores" seguem recebendo o que é do escopo deles;
--   5. escopo sem assinatura, com assinatura de outro escopo ou vencida é recusado;
--   6. anon e usuário logado não executam as funções; só o service_role; a função de destino é interna;
--   7. a busca devolve só as empresas ativas do escopo, com nome, uma linha por empresa, e a contagem bate com ela;
--   8. quem pediu para sair (no site, por SMS ou com PARAR), tem restrição ou só tem celular pessoal não sai como apto;
--   9. carteira arquivada e empresa reprovada pela IC ficam fora; marcador nulo não vira apto;
--  10. páginas com nomes iguais não pulam nem repetem empresa;
--  11. o destino sai em +55 com nono dígito.
BEGIN;
CREATE TEMP TABLE mx(k text PRIMARY KEY, v uuid) ON COMMIT DROP;
GRANT SELECT ON mx TO service_role;
DELETE FROM vault.secrets WHERE name = 'MULTIPLIX_SCOPE_HMAC_SECRET';
SELECT vault.create_secret('segredo-de-prova', 'MULTIPLIX_SCOPE_HMAC_SECRET');

DO $dados$
DECLARE
  v1 integer; v2 integer; e uuid; c uuid; x record; dono uuid := gen_random_uuid();
BEGIN
  INSERT INTO public.config_regras_negocio (chave, valor) VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'mx.example.invalid')
  ON CONFLICT (chave) DO UPDATE SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'mx.example.invalid');
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES (dono, dono || '@mx.example.invalid', '{"first_name":"Prova","last_name":"Mx"}');
  SELECT coalesce(max(id), 0) + 900001 INTO v1 FROM public.users; v2 := v1 + 1;
  INSERT INTO public.users(id, name, email, is_vendedor, is_active) VALUES
    (v1, 'Vendedor Um', 'um@mx.example.invalid', true, true), (v2, 'Vendedor Dois', 'dois@mx.example.invalid', true, true);
  FOR x IN SELECT * FROM (VALUES ('minha', v1, true, false, 'ativo'), ('alheia', v2, true, false, 'ativo'),
                                 ('inativa', v1, true, false, 'inativo'), ('inativa_alheia', v2, true, false, 'inativo'), ('fornecedor', NULL, false, true, 'ativo')) t(k, vend, cli, forn, st) LOOP
    INSERT INTO public.companies(nome_crm, is_customer, is_supplier, status) VALUES ('Prova Mx ' || x.k, x.cli, x.forn, x.st::public.company_status) RETURNING id INTO e;
    IF x.vend IS NOT NULL THEN INSERT INTO public.customers(company_id, vendedor_id) VALUES (e, x.vend); END IF;
    INSERT INTO public.contacts(user_id, company_id, first_name, last_name, whatsapp, last_interaction_at)
    VALUES (dono, e, 'Contato', x.k, '+5520911100' || (10 + ascii(x.k) % 80), now()) RETURNING id INTO c;
    INSERT INTO mx VALUES (x.k, e), (x.k || '_contato', c);
  END LOOP;
END $dados$;

-- Assina o escopo como a edge do Zapp e consulta como service_role.
CREATE FUNCTION pg_temp.assinar(p text[], email text, validade interval DEFAULT '5 min') RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.headers', jsonb_build_object('x-multiplix-scope-exp', ex::text, 'x-multiplix-scope-hmac',
    encode(extensions.hmac('v1|' || (SELECT string_agg(q, ',' ORDER BY q COLLATE "C") FROM unnest(p) q) || '|' || coalesce(email, '') || '|' || ex,
      'segredo-de-prova', 'sha256'), 'hex'))::text, true)
    FROM (SELECT extract(epoch FROM now() + validade)::bigint AS ex) z
$$;
CREATE FUNCTION pg_temp.esperar(caso text, k text, p text[], email text, elegib text, inteira boolean, por_contato boolean DEFAULT false)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE r record; e uuid := (SELECT v FROM mx WHERE mx.k = esperar.k); c uuid := (SELECT v FROM mx WHERE mx.k = esperar.k || '_contato'); n integer;
  volta uuid := CASE WHEN por_contato AND elegib = 'fora_do_escopo' THEN NULL ELSE e END;
BEGIN
  PERFORM pg_temp.assinar(p, email);
  SET LOCAL ROLE service_role;
  SELECT count(*) OVER () AS n, f.* INTO r FROM public.multiplix_resolve_recipients(
    CASE WHEN por_contato THEN '{}'::uuid[] ELSE ARRAY[e] END, CASE WHEN por_contato THEN ARRAY[c] ELSE '{}'::uuid[] END, p, email) f;
  RESET ROLE;
  IF r.n IS DISTINCT FROM 1 OR r.company_id IS DISTINCT FROM volta OR r.elegibilidade IS DISTINCT FROM elegib THEN
    RAISE EXCEPTION '%: esperava 1 linha %, veio %', caso, elegib, to_jsonb(r);
  END IF;
  n := num_nonnulls(r.contact_id, r.company_name, r.destino_e164, r.destino_origem, r.empresa_papeis, r.last_interaction_at);
  IF n <> (CASE WHEN inteira THEN 6 ELSE 0 END) THEN
    RAISE EXCEPTION '%: esperava % campos preenchidos, vieram %: %', caso, CASE WHEN inteira THEN 6 ELSE 0 END, n, to_jsonb(r);
  END IF;
END $$;

SELECT pg_temp.esperar('1 carteira própria', 'minha', ARRAY['customers_own'], 'um@mx.example.invalid', 'apto', true);
SELECT pg_temp.esperar('1 e-mail com maiúsculas', 'minha', ARRAY['customers_own'], 'UM@mx.example.invalid', 'apto', true);
SELECT pg_temp.esperar('2 carteira alheia', 'alheia', ARRAY['customers_own'], 'um@mx.example.invalid', 'fora_do_escopo', false);
SELECT pg_temp.esperar('2 alheia pelo contato', 'alheia', ARRAY['customers_own'], 'um@mx.example.invalid', 'fora_do_escopo', false, true);
SELECT pg_temp.esperar('2 fornecedor para vendedor', 'fornecedor', ARRAY['customers_own'], 'um@mx.example.invalid', 'fora_do_escopo', false);
SELECT pg_temp.esperar('3 inativa', 'inativa', ARRAY['customers_own'], 'um@mx.example.invalid', 'destino_invalido', false);
SELECT pg_temp.esperar('3 inativa para admin', 'inativa', ARRAY['admin'], NULL, 'destino_invalido', false);
SELECT pg_temp.esperar('2 inativa alheia', 'inativa_alheia', ARRAY['customers_own'], 'um@mx.example.invalid', 'fora_do_escopo', false);
SELECT pg_temp.esperar('2 inativa alheia pelo contato', 'inativa_alheia', ARRAY['customers_own'], 'um@mx.example.invalid', 'fora_do_escopo', false, true);
SELECT pg_temp.esperar('4 admin', 'alheia', ARRAY['admin'], NULL, 'apto', true);
SELECT pg_temp.esperar('4 todos os clientes', 'alheia', ARRAY['customers_all'], NULL, 'apto', true);
SELECT pg_temp.esperar('4 fornecedores', 'fornecedor', ARRAY['suppliers'], NULL, 'apto', true);
SELECT pg_temp.esperar('4 fornecedores não veem cliente', 'minha', ARRAY['suppliers'], NULL, 'fora_do_escopo', false);

DO $recusas$
DECLARE i integer; papel text;
BEGIN
  FOR i IN 1..3 LOOP
    CASE i WHEN 1 THEN PERFORM set_config('request.headers', '{}', true);
           WHEN 2 THEN PERFORM pg_temp.assinar(ARRAY['customers_own'], 'um@mx.example.invalid');
           ELSE PERFORM pg_temp.assinar(ARRAY['admin'], NULL, '-1 min'); END CASE;
    BEGIN
      SET LOCAL ROLE service_role;
      PERFORM * FROM public.multiplix_resolve_recipients(ARRAY[(SELECT v FROM mx WHERE k = 'alheia')], '{}', ARRAY['admin'], NULL);
      RAISE EXCEPTION '5: escopo de admin aceito sem assinatura válida (caso %)', i USING ERRCODE = 'P0001';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    RESET ROLE;
  END LOOP;
  FOREACH papel IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_function_privilege(papel, 'public.multiplix_resolve_recipients(uuid[],uuid[],text[],text)', 'EXECUTE')
       OR has_function_privilege(papel, 'public.multiplix_search_audience(text[],text,text,text,text[],text,integer,integer)', 'EXECUTE')
       OR has_function_privilege(papel, 'public.multiplix_count_audience(text[],text,text,text,text[],text)', 'EXECUTE') THEN
      RAISE EXCEPTION '6: % executa função de público do Multiplix', papel;
    END IF;
  END LOOP;
  FOREACH papel IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_function_privilege(papel, 'public.multiplix_destino(uuid,uuid,boolean)', 'EXECUTE') THEN RAISE EXCEPTION '6: % executa a função interna de destino', papel; END IF;
  END LOOP;
  IF NOT has_function_privilege('service_role', 'public.multiplix_resolve_recipients(uuid[],uuid[],text[],text)', 'EXECUTE') THEN
    RAISE EXCEPTION '6: service_role perdeu a função';
  END IF;
END $recusas$;

CREATE FUNCTION pg_temp.buscar(caso text, p text[], email text, esperado text[]) RETURNS void LANGUAGE plpgsql AS $$
DECLARE achou text[]; sem_nome integer;
BEGIN
  PERFORM pg_temp.assinar(p, email);
  SET LOCAL ROLE service_role;
  SELECT coalesce(array_agg(mx.k ORDER BY mx.k), '{}'), count(*) FILTER (WHERE f.company_name IS DISTINCT FROM c.nome_crm)
    INTO achou, sem_nome
    FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => email, p_page_size => 200000) f
    JOIN mx ON mx.v = f.company_id JOIN public.companies c ON c.id = f.company_id;
  RESET ROLE;
  IF achou IS DISTINCT FROM esperado OR sem_nome <> 0 THEN
    RAISE EXCEPTION '7 %: esperava %, veio % (% sem nome)', caso, esperado, achou, sem_nome;
  END IF;
END $$;
SELECT pg_temp.buscar('vendedor', ARRAY['customers_own'], 'um@mx.example.invalid', ARRAY['minha']);
SELECT pg_temp.buscar('todos os clientes', ARRAY['customers_all'], NULL, ARRAY['alheia', 'minha']);
SELECT pg_temp.buscar('fornecedores', ARRAY['suppliers'], NULL, ARRAY['fornecedor']);
SELECT pg_temp.buscar('admin', ARRAY['admin'], NULL, ARRAY['alheia', 'fornecedor', 'minha']);

-- Casos da conferência de 27/12: cada empresa nasce apta, na carteira do vendedor Um, e muda uma coisa só.
CREATE FUNCTION pg_temp.criar(k text, fone text, nome text DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
DECLARE e uuid; c uuid;
BEGIN
  INSERT INTO public.companies(nome_crm, is_customer, status, ramo_atividade) VALUES (coalesce(nome, 'Prova Mx ' || k), true, 'ativo', 'Ramo Mx') RETURNING id INTO e;
  INSERT INTO public.customers(company_id, vendedor_id) SELECT e, id FROM public.users WHERE email = 'um@mx.example.invalid';
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name, last_interaction_at)
  SELECT user_id, e, 'Contato', k, now() FROM public.contacts WHERE id = (SELECT v FROM mx WHERE mx.k = 'minha_contato') RETURNING id INTO c;
  IF fone IS NOT NULL THEN
    INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado, is_primary, is_whatsapp) VALUES (c, fone, fone, true, true);
  END IF;
  INSERT INTO mx VALUES (k, e), (k || '_contato', c);
END $$;
SELECT pg_temp.criar('livre', '14991000001'), pg_temp.criar('saiu_contato', '14991000002'), pg_temp.criar('saiu_numero', '1491000003'),
       pg_temp.criar('saiu_legado', '14991000004'), pg_temp.criar('restricao', '14991000005'), pg_temp.criar('pessoal', '14991000006'),
       pg_temp.criar('arquivada', '14991000007'), pg_temp.criar('reprovada', '14991000008'), pg_temp.criar('dois_enderecos', '14991000009'),
       pg_temp.criar('sem_fone', NULL), pg_temp.criar('sem_nove', '1481000010'), pg_temp.criar('igual1', '14991000011', 'Prova Mx Igual'),
       pg_temp.criar('igual2', '14991000012', 'Prova Mx Igual'), pg_temp.criar('igual3', '14991000013', 'Prova Mx Igual'),
       pg_temp.criar('site_pediu', '14991000014'), pg_temp.criar('site_a_confirmar', '14991000015'),
       pg_temp.criar('disse_parar', '14991000016'), pg_temp.criar('voltou_atras', '14991000017');

DO $casos$
DECLARE d uuid := (SELECT user_id FROM public.contacts WHERE id = (SELECT v FROM mx WHERE k = 'minha_contato'));
BEGIN
  INSERT INTO public.sms_opt_outs(user_id, phone_number, contact_id, opted_out_at) VALUES
    (d, '+5514900000000', (SELECT v FROM mx WHERE k = 'saiu_contato_contato'), now()), (d, '+55 (14) 99100-0003', NULL, now());
  INSERT INTO public.sms_opt_outs(user_id, phone_number, phone, opted_out_at) VALUES (d, 'legado', '1491000004', now());
  INSERT INTO public.contato_nao_contatar(contact_id, origem, referencia, pedido_em, situacao) VALUES
    ((SELECT v FROM mx WHERE k = 'site_pediu_contato'), 'prova', 'mx-1', now(), 'valendo'),
    ((SELECT v FROM mx WHERE k = 'site_a_confirmar_contato'), 'prova', 'mx-2', now(), 'a_confirmar');
  INSERT INTO public.crm_consent_audit_logs(user_id, contact_id, consent_type, status, source, created_at) VALUES
    (d, (SELECT v FROM mx WHERE k = 'disse_parar_contato'), 'marketing_whatsapp', 'granted', 'prova', now() - interval '2 days'),
    (d, (SELECT v FROM mx WHERE k = 'disse_parar_contato'), 'marketing_whatsapp', 'revoked', 'prova', now() - interval '1 day'),
    (d, (SELECT v FROM mx WHERE k = 'voltou_atras_contato'), 'marketing_whatsapp', 'revoked', 'prova', now() - interval '2 days'),
    (d, (SELECT v FROM mx WHERE k = 'voltou_atras_contato'), 'marketing_whatsapp', 'granted', 'prova', now() - interval '1 day');
  INSERT INTO public.contact_preferences(user_id, contact_id, restrictions) VALUES (d, (SELECT v FROM mx WHERE k = 'restricao_contato'), 'Não contatar');
  UPDATE public.contact_phones SET phone_type = 'celular_pessoal' WHERE contact_id = (SELECT v FROM mx WHERE k = 'pessoal_contato');
  UPDATE public.contacts SET whatsapp = '14991000006' WHERE id = (SELECT v FROM mx WHERE k = 'pessoal_contato');
  UPDATE public.customers SET deleted_at = now() WHERE company_id = (SELECT v FROM mx WHERE k = 'arquivada');
  UPDATE public.companies SET ic_reprovada_em = now(), ic_reprovada_motivo = 'prova' WHERE id = (SELECT v FROM mx WHERE k = 'reprovada');
  UPDATE public.companies SET is_supplier = NULL, is_carrier = NULL WHERE id = (SELECT v FROM mx WHERE k = 'alheia');
  INSERT INTO public.company_addresses(company_id, cidade, estado, is_primary) SELECT v, 'X', uf, true FROM mx, (VALUES ('SP'), ('RJ')) u(uf) WHERE k = 'dois_enderecos';
END $casos$;

SELECT pg_temp.esperar('8 pedido ainda não confirmado', 'site_a_confirmar', ARRAY['customers_own'], 'um@mx.example.invalid', 'apto', true);
SELECT pg_temp.esperar('8 autorizou de novo', 'voltou_atras', ARRAY['customers_own'], 'um@mx.example.invalid', 'apto', true);
SELECT pg_temp.esperar('8 livre', 'livre', ARRAY['customers_own'], 'um@mx.example.invalid', 'apto', true);
CREATE FUNCTION pg_temp.sem_destino(caso text, k text, p text[], email text, elegib text) RETURNS void LANGUAGE plpgsql AS $$
DECLARE r record; e uuid := (SELECT v FROM mx WHERE mx.k = sem_destino.k);
BEGIN
  PERFORM pg_temp.assinar(p, email);
  SET LOCAL ROLE service_role;
  SELECT * INTO r FROM public.multiplix_resolve_recipients(ARRAY[e], '{}', p, email);
  RESET ROLE;
  IF r.elegibilidade IS DISTINCT FROM elegib OR r.destino_e164 IS NOT NULL THEN RAISE EXCEPTION '%: esperava % sem número, veio %', caso, elegib, to_jsonb(r); END IF;
END $$;
SELECT pg_temp.sem_destino('8 ' || k, k, ARRAY['customers_own'], 'um@mx.example.invalid', el) FROM (VALUES
  ('site_pediu', 'suprimido'), ('disse_parar', 'suprimido'), ('saiu_contato', 'suprimido'), ('saiu_numero', 'suprimido'), ('saiu_legado', 'suprimido'), ('restricao', 'suprimido'),
  ('pessoal', 'destino_invalido'), ('sem_fone', 'destino_invalido')) t(k, el);
SELECT pg_temp.sem_destino('8 admin também não envia', 'saiu_numero', ARRAY['admin'], NULL, 'suprimido');
SELECT pg_temp.sem_destino('9 carteira arquivada', 'arquivada', ARRAY['customers_own'], 'um@mx.example.invalid', 'fora_do_escopo');
SELECT pg_temp.sem_destino('9 reprovada', 'reprovada', ARRAY['customers_own'], 'um@mx.example.invalid', 'destino_invalido');
SELECT pg_temp.sem_destino('9 reprovada para admin', 'reprovada', ARRAY['admin'], NULL, 'destino_invalido');
SELECT pg_temp.sem_destino('9 marcador nulo', 'alheia', ARRAY['customers_own'], 'um@mx.example.invalid', 'fora_do_escopo');
SELECT pg_temp.sem_destino('9 marcador nulo, fornecedores', 'alheia', ARRAY['suppliers'], NULL, 'fora_do_escopo');

DO $busca$
DECLARE r record; n bigint; paginas uuid[] := '{}'; i integer; um text := 'um@mx.example.invalid'; p text[] := ARRAY['customers_own'];
BEGIN
  PERFORM pg_temp.assinar(p, um);
  SET LOCAL ROLE service_role;
  SELECT count(*) AS linhas, count(DISTINCT f.company_id) AS empresas, string_agg(f.company_name, ',') AS nomes INTO r
    FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => um, p_page_size => 200000) f;
  n := public.multiplix_count_audience(p_scope_permissions => p, p_scope_vendedor_email => um);
  IF r.linhas <> 17 OR r.empresas <> 17 OR n <> 17 THEN RAISE EXCEPTION '7 uma linha por empresa: esperava 17, busca % (% empresas), contagem %', r.linhas, r.empresas, n; END IF;
  IF r.nomes ~ 'arquivada|reprovada' THEN RAISE EXCEPTION '9 público com carteira arquivada ou reprovada: %', r.nomes; END IF;

  FOR r IN SELECT uf FROM (VALUES ('SP'), ('RJ')) t(uf) LOOP
    IF (SELECT array_agg(f.uf) FROM public.multiplix_search_audience(p_uf => r.uf, p_scope_permissions => p, p_scope_vendedor_email => um) f) IS DISTINCT FROM ARRAY[r.uf]
       OR public.multiplix_count_audience(p_uf => r.uf, p_scope_permissions => p, p_scope_vendedor_email => um) <> 1 THEN
      RAISE EXCEPTION '7 filtro por UF % não achou a empresa de dois endereços uma vez', r.uf;
    END IF;
  END LOOP;

  FOR i IN 0..16 LOOP
    paginas := paginas || ARRAY(SELECT f.company_id FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => um, p_page => i, p_page_size => 1) f);
  END LOOP;
  IF (SELECT count(DISTINCT x) FROM unnest(paginas) x) <> 17 THEN RAISE EXCEPTION '10 páginas de 1 pularam ou repetiram empresa: %', paginas; END IF;
  IF ARRAY(SELECT f.company_id FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => um) f WHERE f.company_name = 'Prova Mx Igual')
     IS DISTINCT FROM ARRAY(SELECT v FROM mx WHERE k LIKE 'igual_' ORDER BY v) THEN RAISE EXCEPTION '10 nomes iguais sem ordem fixa pelo id'; END IF;

  FOR r IN SELECT mx.k, f.destino_e164, f.destino_origem FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => um) f JOIN mx ON mx.v = f.company_id LOOP
    IF r.k IN ('site_pediu', 'disse_parar', 'saiu_contato', 'saiu_numero', 'saiu_legado', 'restricao', 'pessoal', 'sem_fone') AND (r.destino_e164 IS NOT NULL OR r.destino_origem <> 'sem_destino') THEN
      RAISE EXCEPTION '8 a busca mostra número de %: %', r.k, to_jsonb(r);
    END IF;
    IF r.k = 'sem_nove' AND r.destino_e164 IS DISTINCT FROM '+5514981000010' OR r.k = 'livre' AND r.destino_e164 IS DISTINCT FROM '+5514991000001' THEN
      RAISE EXCEPTION '11 número fora do formato em %: %', r.k, r.destino_e164;
    END IF;
  END LOOP;
  RESET ROLE;
END $busca$;
ROLLBACK;
