-- Pedido de "não me contatar" (migration 20261231220000).
--   1. pedido 'valendo' bloqueia; 'a_confirmar' e 'revogado' não bloqueiam sozinhos;
--   2. consentimento de marketing revogado bloqueia, e um 'granted' posterior libera;
--   3. 'revoked' de consentimento que não é de marketing não bloqueia;
--   4. opt-out de SMS bloqueia;
--   5. contato sem nada disso não bloqueia e id nulo devolve false;
--   6. só o service_role executa fn_contato_nao_contatar;
--   7. a tabela tem RLS e o dono do contato só enxerga o próprio pedido.
BEGIN;
-- O gatilho de signup só aceita domínios autorizados.
INSERT INTO public.config_regras_negocio (chave, valor) VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'cnc.example.invalid')
ON CONFLICT (chave) DO UPDATE SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'cnc.example.invalid');

DO $dados$
DECLARE
  dono uuid := gen_random_uuid(); outro uuid := gen_random_uuid();
  k record; c record; v uuid;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (dono, dono || '@cnc.example.invalid', '{"first_name":"Dono","last_name":"Cnc"}'),
    (outro, outro || '@cnc.example.invalid', '{"first_name":"Outro","last_name":"Cnc"}');
  FOR k IN SELECT * FROM (VALUES ('valendo', dono), ('a_confirmar', dono), ('revogado', dono),
                                 ('consentido', dono), ('nao_marketing', dono), ('sms', dono), ('limpo', dono),
                                 ('do_outro', outro)) t(k, u) LOOP
    INSERT INTO public.contacts(user_id, first_name, last_name)
    VALUES (k.u, 'Prova', 'Cnc ' || k.k) RETURNING id INTO v;
    PERFORM set_config('cnc.' || k.k, v::text, true);
  END LOOP;
END $dados$;

INSERT INTO public.contato_nao_contatar(contact_id, origem, referencia, situacao, pedido_em) VALUES
  (current_setting('cnc.valendo')::uuid, 'site', 'a', 'valendo', now()),
  (current_setting('cnc.a_confirmar')::uuid, 'site', 'b', 'a_confirmar', now()),
  (current_setting('cnc.revogado')::uuid, 'site', 'c', 'revogado', now()),
  (current_setting('cnc.do_outro')::uuid, 'site', 'd', 'valendo', now());

INSERT INTO public.crm_consent_audit_logs(user_id, contact_id, consent_type, status, source) VALUES
  ((SELECT user_id FROM public.contacts WHERE id = current_setting('cnc.consentido')::uuid),
   current_setting('cnc.consentido')::uuid, 'marketing_email', 'revoked', 'email_unsubscribe'),
  ((SELECT user_id FROM public.contacts WHERE id = current_setting('cnc.nao_marketing')::uuid),
   current_setting('cnc.nao_marketing')::uuid, 'terms_of_use', 'revoked', 'prova');

INSERT INTO public.sms_opt_outs(user_id, contact_id, phone_number, opted_out_at)
  VALUES ((SELECT user_id FROM public.contacts WHERE id = current_setting('cnc.sms')::uuid),
          current_setting('cnc.sms')::uuid, '+5514999990000', now());

DO $casos$
DECLARE esperado record;
BEGIN
  FOR esperado IN SELECT * FROM (VALUES
      ('valendo', true), ('a_confirmar', false), ('revogado', false), ('consentido', true),
      ('nao_marketing', false), ('sms', true), ('limpo', false), ('do_outro', true)) t(k, bloq) LOOP
    IF public.fn_contato_nao_contatar(current_setting('cnc.' || esperado.k)::uuid) IS DISTINCT FROM esperado.bloq THEN
      RAISE EXCEPTION 'fn_contato_nao_contatar(%): esperava %, veio %', esperado.k, esperado.bloq,
        public.fn_contato_nao_contatar(current_setting('cnc.' || esperado.k)::uuid);
    END IF;
  END LOOP;
  IF public.fn_contato_nao_contatar(NULL) IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'id nulo deveria devolver false';
  END IF;
END $casos$;

-- Nova autorização depois da revogação libera.
INSERT INTO public.crm_consent_audit_logs(user_id, contact_id, consent_type, status, source)
  SELECT user_id, id, 'marketing_email', 'granted', 'prova' FROM public.contacts WHERE id = current_setting('cnc.consentido')::uuid;
DO $depois$
BEGIN
  IF public.fn_contato_nao_contatar(current_setting('cnc.consentido')::uuid) THEN
    RAISE EXCEPTION 'autorizacao nova deveria liberar o contato';
  END IF;
END $depois$;

-- Só o service_role executa.
DO $perm$
DECLARE ok record;
BEGIN
  FOR ok IN SELECT r, has_function_privilege(r, 'public.fn_contato_nao_contatar(uuid)', 'EXECUTE') AS pode
              FROM unnest(ARRAY['anon', 'authenticated']) r LOOP
    IF ok.pode THEN RAISE EXCEPTION '% nao pode executar fn_contato_nao_contatar', ok.r; END IF;
  END LOOP;
  IF NOT has_function_privilege('service_role', 'public.fn_contato_nao_contatar(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'service_role precisa executar fn_contato_nao_contatar';
  END IF;
END $perm$;

-- RLS: o dono do contato vê só o pedido do próprio contato.
DO $rls$
DECLARE dono uuid; n integer;
BEGIN
  SELECT user_id INTO dono FROM public.contacts WHERE id = current_setting('cnc.valendo')::uuid;
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid = 'public.contato_nao_contatar'::regclass) THEN
    RAISE EXCEPTION 'contato_nao_contatar sem RLS';
  END IF;
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', dono, 'role', 'authenticated')::text, true);
  SELECT count(*) INTO n FROM public.contato_nao_contatar;
  IF n <> 4 THEN RAISE EXCEPTION 'o dono deveria enxergar os 4 pedidos dele e mais o do outro contato dele, veio %', n; END IF;
  PERFORM set_config('role', 'postgres', true);
END $rls$;

SELECT 'contato_nao_contatar OK' AS resultado;
ROLLBACK;
