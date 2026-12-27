-- O administrador confirma o par entre login e ficha (migration 20270101200000):
--   1. só ele, com segundo fator;  2. a sugestão: e-mail, nome completo, e a ficha com clientes primeiro;
--   3. confirmar liga sem ativar, com trilha, e um login fica com uma ficha só;  4. desfazer pede motivo;  5. nada muda sozinho.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'par.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'par.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text, p_aal text DEFAULT 'aal2') RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_uid::text, true), set_config('request.jwt.claims', jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', p_aal)::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql INTO v; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  adm uuid := gen_random_uuid(); g uuid := gen_random_uuid(); ana uuid := gen_random_uuid(); bia uuid := gen_random_uuid(); so uuid := gen_random_uuid();
  f_ana integer; co uuid;
  lista text := 'SELECT concat_ws(''/'', ficha_id, sugestao, clientes) FROM public.equipe_logins_sem_ficha() WHERE perfil_id = %L';
  confirma text := 'SELECT ''foi'' FROM public.equipe_confirmar_par(%L, %s)';
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, n || '@par.example.invalid' FROM (VALUES (adm, 'adm'), (g, 'g'), (ana, 'ana'), (bia, 'bia'), (so, 'so')) t(u, n);
  UPDATE public.profiles SET is_active = true, full_name = CASE id WHEN bia THEN 'Bia Par Souza' WHEN so THEN 'So' END WHERE id IN (adm, g, ana, bia, so);
  DELETE FROM public.user_roles WHERE user_id IN (adm, g, ana, bia, so);
  INSERT INTO public.user_roles(user_id, role) VALUES (adm, 'admin'), (g, 'manager'), (bia, 'salesperson');
  SELECT id INTO f_ana FROM public.users WHERE email = 'ana@par.example.invalid';
  IF f_ana IS NULL THEN RAISE EXCEPTION 'a cena não montou: o login novo devia ter ficha'; END IF;
  -- a ficha antiga da Bia, com cliente e outro e-mail; uma ficha só com o primeiro nome
  INSERT INTO public.users(id, name, email, is_vendedor, is_active) VALUES (987702001, 'BÍA par souza', 'antigo@par.example.invalid', true, true), (987702002, 'So', NULL, false, false);
  INSERT INTO public.companies(nome_crm, is_customer) VALUES ('Par Cliente', true) RETURNING id INTO co;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (co, 987702001) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;

  -- 1. quem pode
  PERFORM pg_temp.confere('gestor lista', pg_temp.como(g, format(lista, ana)), '42501');
  PERFORM pg_temp.confere('administrador sem segundo fator lista', pg_temp.como(adm, format(lista, ana), 'aal1'), '42501');
  PERFORM pg_temp.confere('a própria pessoa confirma', pg_temp.como(ana, format(confirma, ana, f_ana)), '42501');
  PERFORM pg_temp.confere('administrador sem segundo fator confirma', pg_temp.como(adm, format(confirma, ana, f_ana), 'aal1'), '42501');
  PERFORM pg_temp.confere('gestor desfaz', pg_temp.como(g, format('SELECT ''foi'' FROM public.equipe_desfazer_par(%L, ''errado'')', ana)), '42501');

  -- 2. sugestão
  PERFORM pg_temp.confere('pelo e-mail', pg_temp.como(adm, format(lista, ana)), f_ana || '/mesmo e-mail/0');
  PERFORM pg_temp.confere('a com clientes vence a vazia', pg_temp.como(adm, format(lista, bia)), '987702001/mesmo nome/1');
  PERFORM pg_temp.confere('primeiro nome não basta', pg_temp.como(adm, 'SELECT sugestao FROM public.equipe_logins_sem_ficha() WHERE nome = ''So'''), 'mesmo e-mail');

  -- 5. nada muda sozinho
  PERFORM pg_temp.confere('ver não liga', (SELECT count(*)::text FROM public.profiles WHERE id IN (ana, bia, so) AND bitrix_user_id IS NOT NULL), '0');

  -- 3. confirmar
  PERFORM pg_temp.confere('ficha que não existe', pg_temp.como(adm, format(confirma, ana, 987702999)), '22023');
  PERFORM pg_temp.confere('confirma', pg_temp.como(adm, format(confirma, bia, 987702001)), 'foi');
  PERFORM pg_temp.confere('ligada, sem mudar a ficha', (SELECT concat_ws('/', p.bitrix_user_id, u.is_vendedor, u.is_active) FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id WHERE p.id = bia), '987702001/t/t');
  PERFORM pg_temp.confere('confirma a da Ana', pg_temp.como(adm, format(confirma, ana, f_ana)), 'foi');
  PERFORM pg_temp.confere('ligar não ativa nem torna vendedora', (SELECT concat_ws('/', is_active, is_vendedor) FROM public.users WHERE id = f_ana), 'f/f');
  PERFORM pg_temp.confere('sai da lista', pg_temp.como(adm, format(lista, bia)), NULL);
  PERFORM pg_temp.confere('trilha com autor', (SELECT (motivo LIKE '%' || adm)::text FROM public.equipe_trilha WHERE origem = 'par_confirmado' AND registro = bia::text), 'true');
  PERFORM pg_temp.confere('login já ligado', pg_temp.como(adm, format(confirma, bia, f_ana)), '55000');
  PERFORM pg_temp.confere('ficha de outro', pg_temp.como(adm, format(confirma, so, 987702001)), '55000');
  PERFORM pg_temp.confere('a carteira aparece para a Bia', pg_temp.como(bia, 'SELECT count(*)::text FROM public.carteira_minha_listar(''Par Cliente'')'), '1');

  -- 4. desfazer
  PERFORM pg_temp.confere('sem motivo', pg_temp.como(adm, format('SELECT ''foi'' FROM public.equipe_desfazer_par(%L, '' '')', bia)), '22023');
  PERFORM pg_temp.confere('desfaz', pg_temp.como(adm, format('SELECT ''foi'' FROM public.equipe_desfazer_par(%L, ''era outra pessoa'')', bia)), 'foi');
  PERFORM pg_temp.confere('desligada, com o valor de antes na trilha', (SELECT concat_ws('/', p.bitrix_user_id IS NULL, t.antes->>'bitrix_user_id') FROM public.profiles p JOIN public.equipe_trilha t ON t.registro = p.id::text AND t.origem = 'par_desfeito' WHERE p.id = bia), 't/987702001');
  PERFORM pg_temp.confere('desfazer de novo', pg_temp.como(adm, format('SELECT ''foi'' FROM public.equipe_desfazer_par(%L, ''de novo'')', bia)), '55000');
  PERFORM pg_temp.confere('volta à lista', (SELECT pg_temp.como(adm, format(lista, bia)) IS NOT NULL)::text, 'true');
END $prova$;
SELECT 'par_entre_login_e_ficha: OK' AS result;
ROLLBACK;
