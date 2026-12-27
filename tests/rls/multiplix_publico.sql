-- Público do Multiplix (migration 20261231220000): busca e destinatários por escopo.
--   1. vendedor recebe inteira a empresa da carteira dele;
--   2. empresa de outra carteira sai só com company_id e 'fora_do_escopo', mesmo pedindo pelo contato;
--   3. empresa inativa sai só com company_id e 'destino_invalido', até para admin;
--   4. admin, "todos os clientes" e "fornecedores" seguem recebendo o que é do escopo deles;
--   5. escopo sem assinatura, com assinatura de outro escopo ou vencida é recusado;
--   6. anon e usuário logado não executam as funções; só o service_role;
--   7. a busca responde e devolve só as empresas ativas do escopo, com nome.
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
                                 ('inativa', v1, true, false, 'inativo'), ('fornecedor', NULL, false, true, 'ativo')) t(k, vend, cli, forn, st) LOOP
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
BEGIN
  PERFORM pg_temp.assinar(p, email);
  SET LOCAL ROLE service_role;
  SELECT count(*) OVER () AS n, f.* INTO r FROM public.multiplix_resolve_recipients(
    CASE WHEN por_contato THEN '{}'::uuid[] ELSE ARRAY[e] END, CASE WHEN por_contato THEN ARRAY[c] ELSE '{}'::uuid[] END, p, email) f;
  RESET ROLE;
  IF r.n IS DISTINCT FROM 1 OR r.company_id IS DISTINCT FROM e OR r.elegibilidade IS DISTINCT FROM elegib THEN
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
       OR has_function_privilege(papel, 'public.multiplix_search_audience(text[],text,text,text,text[],text,integer,integer)', 'EXECUTE') THEN
      RAISE EXCEPTION '6: % executa função de público do Multiplix', papel;
    END IF;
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
ROLLBACK;
