-- Dar ou mudar papel pede o segundo fator (migration 20261231149000). Quem não é administrador continua sem poder, com ou sem ele.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'papel.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'papel.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.como(p_uid uuid, p_aal text, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE n bigint; v text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_uid::text, true), set_config('request.jwt.claims', jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', p_aal)::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := n::text; EXCEPTION WHEN insufficient_privilege THEN v := CASE WHEN SQLERRM LIKE '%segundo fator%' THEN 'pede o segundo fator' ELSE 'nega' END; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  adm uuid := gen_random_uuid(); vend uuid := gen_random_uuid(); novo uuid := gen_random_uuid();
  dar text := 'INSERT INTO public.user_roles(user_id, role) VALUES (%L, ''%s'')'; mudar text := 'UPDATE public.user_roles SET role = ''manager'' WHERE user_id = %L';
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@papel.example.invalid' FROM unnest(ARRAY[adm, vend, novo]) u;
  DELETE FROM public.user_roles WHERE user_id IN (adm, vend, novo);
  INSERT INTO public.user_roles(user_id, role) VALUES (adm, 'admin'), (vend, 'salesperson');  -- o servidor segue igual

  PERFORM pg_temp.confere('dar administrador sem segundo fator', pg_temp.como(adm, 'aal1', format(dar, novo, 'admin')), 'pede o segundo fator');
  PERFORM pg_temp.confere('mudar papel sem segundo fator', pg_temp.como(adm, 'aal1', format(mudar, vend)), 'pede o segundo fator');
  PERFORM pg_temp.confere('mudar permissão sem segundo fator', pg_temp.como(adm, 'aal1', 'UPDATE public.role_permissions SET role = role'), 'pede o segundo fator');
  PERFORM pg_temp.confere('mudar a lista de permissões', pg_temp.como(adm, 'aal1', 'UPDATE public.permissions SET id = id'), 'pede o segundo fator');
  PERFORM pg_temp.confere('nada mudou', (SELECT string_agg(role::text, ',' ORDER BY role::text) FROM public.user_roles WHERE user_id IN (vend, novo)), 'salesperson');
  PERFORM pg_temp.confere('com segundo fator dá', pg_temp.como(adm, 'aal2', format(dar, novo, 'salesperson')), '1');
  PERFORM pg_temp.confere('com segundo fator muda', pg_temp.como(adm, 'aal2', format(mudar, vend)), '1');
  PERFORM pg_temp.confere('vendedor com segundo fator não dá papel', pg_temp.como(novo, 'aal2', format(dar, novo, 'admin')), 'nega');
  PERFORM pg_temp.confere('nem muda', pg_temp.como(novo, 'aal2', format(mudar, novo)), '0');
  PERFORM pg_temp.confere('ler papel não pede nada', pg_temp.como(adm, 'aal1', format('SELECT 1 FROM public.user_roles WHERE user_id = %L', vend)), '1');
END $prova$;
SELECT 'papel_exige_segundo_fator: OK' AS result;
ROLLBACK;
