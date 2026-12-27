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
--      8a sair do e-mail não bloqueia o WhatsApp; revogar dados pessoais bloqueia tudo;
--      8b o pedido segue o número: outro cadastro, telefone de fornecedor, número que já saiu da ficha;
--      8c só autorização do WhatsApp mais nova e com origem reabre; no empate de horário o pedido vence;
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
       pg_temp.criar('disse_parar', '14991000016'), pg_temp.criar('voltou_atras', '14991000017'), pg_temp.criar('empatou', '14991000018'),
       pg_temp.criar('parou', '14991000019'), pg_temp.criar('mesmo_numero', '1491000019'), pg_temp.criar('fone_empresa', NULL),
       pg_temp.criar('fone_empresa_livre', NULL), pg_temp.criar('trocou_numero', '14991000022'), pg_temp.criar('telefone_antigo', '14991000021'),
       pg_temp.criar('saiu_email', '14991000023'), pg_temp.criar('revogou_dados', '14991000024'), pg_temp.criar('dados_de_novo', '14991000025'),
       pg_temp.criar('site_autorizou', '14991000026'), pg_temp.criar('site_so_email', '14991000027'), pg_temp.criar('sem_origem', '14991000028'),
       pg_temp.criar('sms_autorizou', '14991000029'), pg_temp.criar('gravacao', '14991000031'), pg_temp.criar('parou_antes', '14991000032'),
       pg_temp.criar('numero_autorizado', '14991000032');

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
    (d, (SELECT v FROM mx WHERE k = 'voltou_atras_contato'), 'marketing_whatsapp', 'granted', 'prova', now() - interval '1 day'),
    (d, (SELECT v FROM mx WHERE k = 'empatou_contato'), 'marketing_whatsapp', 'revoked', 'prova', now()),
    (d, (SELECT v FROM mx WHERE k = 'empatou_contato'), 'marketing_whatsapp', 'granted', 'prova', now());
  -- 8a a 8c: dias atrás de cada evento; o mais novo é o que está mais perto de hoje.
  INSERT INTO public.crm_consent_audit_logs(user_id, contact_id, consent_type, status, source, created_at, metadata)
  SELECT d, mx.v, t.tipo, t.st, t.origem, now() - t.dias * interval '1 day', t.meta::jsonb
    FROM (VALUES ('parou', 'marketing_whatsapp', 'revoked', 'whatsapp_optout', 2, '{}'), ('fone_empresa', 'marketing_whatsapp', 'granted', 'prova', 1, '{}'),
                 ('trocou_numero', 'marketing_whatsapp', 'revoked', 'whatsapp_optout', 2, '{"telefone": "5514991000021"}'),
                 ('saiu_email', 'marketing_email', 'revoked', 'prova', 1, '{}'), ('gravacao', 'gravacao_ligacao', 'revoked', 'prova', 1, '{}'),
                 ('revogou_dados', 'dados_pessoais', 'revoked', 'prova', 2, '{}'), ('revogou_dados', 'marketing_whatsapp', 'granted', 'prova', 1, '{}'),
                 ('dados_de_novo', 'dados_pessoais', 'revoked', 'prova', 2, '{}'), ('dados_de_novo', 'dados_pessoais', 'granted', 'prova', 1, '{}'),
                 ('site_autorizou', 'marketing_whatsapp', 'granted', 'prova', 1, '{}'), ('site_so_email', 'marketing_email', 'granted', 'prova', 1, '{}'),
                 ('sem_origem', 'marketing_whatsapp', 'revoked', 'prova', 2, '{}'), ('sem_origem', 'marketing_whatsapp', 'granted', NULL, 1, '{}'),
                 ('sms_autorizou', 'marketing_whatsapp', 'granted', 'prova', 1, '{}'),
                 ('parou_antes', 'marketing_whatsapp', 'revoked', 'prova', 2, '{}'), ('numero_autorizado', 'marketing_whatsapp', 'granted', 'prova', 1, '{}')
         ) t(k, tipo, st, origem, dias, meta) JOIN mx ON mx.k = t.k || '_contato';
  INSERT INTO public.contato_nao_contatar(contact_id, origem, referencia, pedido_em, situacao)
  SELECT v, 'prova', k, now() - interval '2 days', 'valendo' FROM mx WHERE k IN ('site_autorizou_contato', 'site_so_email_contato');
  INSERT INTO public.sms_opt_outs(user_id, phone_number, opted_out_at) VALUES (d, '+5514991000029', now() - interval '2 days');
  UPDATE public.companies SET is_supplier = true WHERE id IN (SELECT v FROM mx WHERE k IN ('fone_empresa', 'fone_empresa_livre'));
  INSERT INTO public.company_phones(company_id, numero, numero_normalizado, is_primary, is_whatsapp)
  SELECT v, f, f, true, true FROM mx JOIN (VALUES ('fone_empresa', '14991000019'), ('fone_empresa_livre', '14991000030')) t(c, f) ON t.c = mx.k;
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
SELECT pg_temp.esperar('8 ' || caso, k, ARRAY['customers_own'], 'um@mx.example.invalid', 'apto', true) FROM (VALUES
  ('a saiu só do e-mail', 'saiu_email'), ('a gravação de ligação não é comercial', 'gravacao'), ('b telefone de fornecedor sem pedido', 'fone_empresa_livre'),
  ('c dados pessoais autorizados de novo', 'dados_de_novo'), ('c pediu no site e depois autorizou o WhatsApp', 'site_autorizou'),
  ('c saiu por SMS e depois autorizou o WhatsApp', 'sms_autorizou'), ('c quem recebe autorizou depois', 'numero_autorizado')) t(caso, k);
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
  ('site_pediu', 'suprimido'), ('disse_parar', 'suprimido'), ('empatou', 'suprimido'), ('saiu_contato', 'suprimido'), ('saiu_numero', 'suprimido'), ('saiu_legado', 'suprimido'), ('restricao', 'suprimido'),
  ('parou', 'suprimido'), ('mesmo_numero', 'suprimido'), ('fone_empresa', 'suprimido'), ('trocou_numero', 'suprimido'), ('telefone_antigo', 'suprimido'),
  ('revogou_dados', 'suprimido'), ('site_so_email', 'suprimido'), ('sem_origem', 'suprimido'), ('parou_antes', 'suprimido'),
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
  IF r.linhas <> 34 OR r.empresas <> 34 OR n <> 34 THEN RAISE EXCEPTION '7 uma linha por empresa: esperava 34, busca % (% empresas), contagem %', r.linhas, r.empresas, n; END IF;
  IF r.nomes ~ 'arquivada|reprovada' THEN RAISE EXCEPTION '9 público com carteira arquivada ou reprovada: %', r.nomes; END IF;

  FOR r IN SELECT uf FROM (VALUES ('SP'), ('RJ')) t(uf) LOOP
    IF (SELECT array_agg(f.uf) FROM public.multiplix_search_audience(p_uf => r.uf, p_scope_permissions => p, p_scope_vendedor_email => um) f) IS DISTINCT FROM ARRAY[r.uf]
       OR public.multiplix_count_audience(p_uf => r.uf, p_scope_permissions => p, p_scope_vendedor_email => um) <> 1 THEN
      RAISE EXCEPTION '7 filtro por UF % não achou a empresa de dois endereços uma vez', r.uf;
    END IF;
  END LOOP;

  FOR i IN 0..33 LOOP
    paginas := paginas || ARRAY(SELECT f.company_id FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => um, p_page => i, p_page_size => 1) f);
  END LOOP;
  IF (SELECT count(DISTINCT x) FROM unnest(paginas) x) <> 34 THEN RAISE EXCEPTION '10 páginas de 1 pularam ou repetiram empresa: %', paginas; END IF;
  IF ARRAY(SELECT f.company_id FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => um) f WHERE f.company_name = 'Prova Mx Igual')
     IS DISTINCT FROM ARRAY(SELECT v FROM mx WHERE k LIKE 'igual_' ORDER BY v) THEN RAISE EXCEPTION '10 nomes iguais sem ordem fixa pelo id'; END IF;

  FOR r IN SELECT mx.k, f.destino_e164, f.destino_origem FROM public.multiplix_search_audience(p_scope_permissions => p, p_scope_vendedor_email => um) f JOIN mx ON mx.v = f.company_id LOOP
    IF r.k IN ('site_pediu', 'disse_parar', 'empatou', 'saiu_contato', 'saiu_numero', 'saiu_legado', 'restricao', 'pessoal', 'sem_fone', 'parou', 'mesmo_numero',
               'fone_empresa', 'trocou_numero', 'telefone_antigo', 'revogou_dados', 'site_so_email', 'sem_origem', 'parou_antes') AND (r.destino_e164 IS NOT NULL OR r.destino_origem <> 'sem_destino') THEN
      RAISE EXCEPTION '8 a busca mostra número de %: %', r.k, to_jsonb(r);
    END IF;
    IF r.k = 'sem_nove' AND r.destino_e164 IS DISTINCT FROM '+5514981000010' OR r.k = 'livre' AND r.destino_e164 IS DISTINCT FROM '+5514991000001' THEN
      RAISE EXCEPTION '11 número fora do formato em %: %', r.k, r.destino_e164;
    END IF;
  END LOOP;
  RESET ROLE;
END $busca$;
ROLLBACK;
