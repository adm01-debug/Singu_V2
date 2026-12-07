BEGIN;
-- Empresa reprovada pela Inteligência Comercial: os contatos dela e os dados pessoais ligados a eles
-- somem para o vendedor (leitura e escrita); admin, gestor e IC continuam vendo
-- (regras.md, seção 4; migration 20261206231000).
-- Libera o domínio de prova só nesta transação (trg_valida_dominio_signup em auth.users).
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'reprovada.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'reprovada.example.invalid'),
      updated_at = now();

SELECT set_config('rls.repr.vend', gen_random_uuid()::text, true);
SELECT set_config('rls.repr.admin', gen_random_uuid()::text, true);
SELECT set_config('rls.repr.gestor', gen_random_uuid()::text, true);
SELECT set_config('rls.repr.ic', gen_random_uuid()::text, true);
SELECT set_config('rls.repr.co_ok', gen_random_uuid()::text, true);
SELECT set_config('rls.repr.co_rep', gen_random_uuid()::text, true);
SELECT set_config('rls.repr.tem_ic', 'nao', true);

CREATE TEMP TABLE repr_contato (perfil text PRIMARY KEY, dono uuid, empresa uuid, contato uuid) ON COMMIT DROP;
GRANT SELECT ON repr_contato TO authenticated;

DO $fixture$
DECLARE
  v_vend uuid := current_setting('rls.repr.vend')::uuid;
  v_admin uuid := current_setting('rls.repr.admin')::uuid;
  v_gestor uuid := current_setting('rls.repr.gestor')::uuid;
  v_ic uuid := current_setting('rls.repr.ic')::uuid;
  co_ok uuid := current_setting('rls.repr.co_ok')::uuid;
  co_rep uuid := current_setting('rls.repr.co_rep')::uuid;
  ct uuid;
  r record;
  i integer := 0;
BEGIN
  INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
    (v_vend, v_vend::text || '@reprovada.example.invalid', '{"first_name":"Prova","last_name":"Vendedor"}'),
    (v_admin, v_admin::text || '@reprovada.example.invalid', '{"first_name":"Prova","last_name":"Admin"}'),
    (v_gestor, v_gestor::text || '@reprovada.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}'),
    (v_ic, v_ic::text || '@reprovada.example.invalid', '{"first_name":"Prova","last_name":"IC"}');
  INSERT INTO public.user_roles (user_id, role) VALUES
    (v_vend, 'salesperson'), (v_admin, 'admin'), (v_gestor, 'manager')
  ON CONFLICT DO NOTHING;
  -- O valor 'inteligencia_comercial' nasce em 20261206210400; se ela foi aplicada nesta mesma
  -- transação (migration pendente no gate), o Postgres não deixa usá-lo ainda: a parte da IC é pulada.
  BEGIN
    EXECUTE 'INSERT INTO public.user_roles (user_id, role) VALUES ($1, ''inteligencia_comercial'')' USING v_ic;
    PERFORM set_config('rls.repr.tem_ic', 'sim', true);
  EXCEPTION WHEN others THEN
    RAISE NOTICE 'papel inteligencia_comercial indisponível nesta transação (%): parte da IC pulada', SQLERRM;
  END;

  -- empresa ok e empresa reprovada; na reprovada cada perfil tem um contato PRÓPRIO (dono da linha),
  -- para provar que a restrição só barra quem não pode ver reprovadas
  INSERT INTO public.companies (id, nome_crm, user_id) VALUES
    (co_ok, 'QA Reprovada OK', v_vend),
    (co_rep, 'QA Reprovada IC', v_vend);
  INSERT INTO repr_contato VALUES ('vendedor_ok', v_vend, co_ok), ('vendedor', v_vend, co_rep),
    ('admin', v_admin, co_rep), ('gestor', v_gestor, co_rep);
  IF current_setting('rls.repr.tem_ic') = 'sim' THEN
    INSERT INTO repr_contato VALUES ('ic', v_ic, co_rep);
  END IF;
  FOR r IN SELECT * FROM repr_contato LOOP
    INSERT INTO public.contacts (first_name, last_name, user_id, company_id)
      VALUES ('QA Reprovada', r.perfil, r.dono, r.empresa) RETURNING id INTO ct;
    UPDATE repr_contato SET contato = ct WHERE perfil = r.perfil;
    i := i + 1;
    INSERT INTO public.contact_phones (contact_id, numero, numero_normalizado)
      VALUES (ct, '119999900' || lpad(i::text, 2, '0'), '55119999900' || lpad(i::text, 2, '0'));
    INSERT INTO public.contact_emails (contact_id, email) VALUES (ct, ct::text || '@reprovada.example.invalid');
    INSERT INTO public.contact_addresses (contact_id, tipo) VALUES (ct, 'profissional');
    INSERT INTO public.contact_social_media (contact_id, plataforma) VALUES (ct, 'linkedin');
    INSERT INTO public.contact_relatives (user_id, contact_id, name, relationship_type)
      VALUES (r.dono, ct, 'QA Parente', 'outro');
  END LOOP;

  UPDATE public.companies
  SET ic_reprovada_em = now(), ic_reprovada_motivo = 'QA fora do perfil', ic_reprovada_por = v_admin
  WHERE id = co_rep;
END
$fixture$;

CREATE TEMP TABLE repr_prova (perfil text, tabela text, linhas bigint) ON COMMIT DROP;
GRANT ALL ON repr_prova TO authenticated;
-- Conta, para o contato próprio do perfil, a linha em contacts e em cada filha com dado pessoal.
CREATE FUNCTION pg_temp.contar(p_perfil text) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE
  ct uuid := (SELECT contato FROM repr_contato WHERE perfil = p_perfil);
  t text;
  col text;
  n bigint;
BEGIN
  FOREACH t IN ARRAY ARRAY['contacts', 'contact_phones', 'contact_emails', 'contact_addresses',
                           'contact_social_media', 'contact_relatives'] LOOP
    col := 'contact_id';
    IF t = 'contacts' THEN col := 'id'; END IF;
    EXECUTE format('SELECT count(*) FROM public.%I WHERE %I = $1', t, col) INTO n USING ct;
    INSERT INTO repr_prova VALUES (p_perfil, t, n);
  END LOOP;
END
$f$;
GRANT EXECUTE ON FUNCTION pg_temp.contar(text) TO authenticated;

\echo 'TEST: vendedor dono não vê o contato da empresa reprovada; vê o da outra empresa'
SELECT set_config('request.jwt.claim.sub', current_setting('rls.repr.vend'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.repr.vend'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SET LOCAL ROLE authenticated;
SELECT pg_temp.contar('vendedor');
SELECT pg_temp.contar('vendedor_ok');

\echo 'TEST: admin vê o próprio contato na empresa reprovada'
SELECT set_config('request.jwt.claim.sub', current_setting('rls.repr.admin'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.repr.admin'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SELECT pg_temp.contar('admin');

\echo 'TEST: gestor (manager) e Inteligência Comercial veem o próprio contato na empresa reprovada'
SELECT set_config('request.jwt.claim.sub', current_setting('rls.repr.gestor'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.repr.gestor'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SELECT pg_temp.contar('gestor');
SELECT set_config('request.jwt.claim.sub', current_setting('rls.repr.ic'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.repr.ic'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SELECT pg_temp.contar('ic') WHERE current_setting('rls.repr.tem_ic') = 'sim';
RESET ROLE;

\echo 'RESULTADO: linhas visíveis do contato próprio de cada perfil (vendedor = na empresa reprovada)'
SELECT perfil, tabela, linhas FROM repr_prova ORDER BY perfil, tabela;

\echo 'TEST: vendedor dono não altera, não apaga e não cria contato/dado pessoal na empresa reprovada'
SELECT set_config('request.jwt.claim.sub', current_setting('rls.repr.vend'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.repr.vend'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE n integer;
BEGIN
  UPDATE public.contacts SET last_name = 'QA alterado'
    WHERE id = (SELECT contato FROM repr_contato WHERE perfil = 'vendedor');
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor alterou contato de empresa reprovada'; END IF;
  DELETE FROM public.contact_phones WHERE contact_id = (SELECT contato FROM repr_contato WHERE perfil = 'vendedor');
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor apagou telefone de contato de empresa reprovada'; END IF;
  BEGIN
    INSERT INTO public.contacts (first_name, last_name, user_id, company_id)
    VALUES ('QA Reprovada', 'Novo', current_setting('rls.repr.vend')::uuid, current_setting('rls.repr.co_rep')::uuid);
    RAISE EXCEPTION 'vendedor criou contato em empresa reprovada';
  EXCEPTION WHEN insufficient_privilege THEN NULL; -- new row violates row-level security policy
  END;
END $$;
RESET ROLE;

DO $$
DECLARE
  r record;
  esperado bigint;
BEGIN
  IF (SELECT count(*) FROM repr_prova) < 24 THEN
    RAISE EXCEPTION 'contagem incompleta: % linhas', (SELECT count(*) FROM repr_prova);
  END IF;
  FOR r IN SELECT * FROM repr_prova LOOP
    esperado := 1;
    IF r.perfil = 'vendedor' THEN esperado := 0; END IF;
    IF r.linhas <> esperado THEN
      RAISE EXCEPTION '% vê % linha(s) em % (esperado %)', r.perfil, r.linhas, r.tabela, esperado;
    END IF;
  END LOOP;
END $$;

ROLLBACK;
