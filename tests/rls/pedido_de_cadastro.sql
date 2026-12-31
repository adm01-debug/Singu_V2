-- Pedido de cadastro de empresa (migration 20270101100000), com SET ROLE por papel, em sessão igual à da API:
--   1. quem pode pedir e quem não pode;  2. CNPJ já cadastrado, já pedido ou errado é avisado na hora;
--   3. só admin, gestor e Inteligência Comercial veem o caso, as parecidas e decidem;
--   4. aprovar cria a empresa com o papel; havendo parecida, exige o motivo; recusar exige o motivo;
--   5. quem pediu é avisado nos dois casos e só vê os próprios pedidos;  6. os outros tipos da fila não mudam.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'pedido.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'pedido.example.invalid'), updated_at = now();

CREATE TEMP TABLE gente ON COMMIT DROP AS SELECT papel, gen_random_uuid() AS id
  FROM unnest(ARRAY['financeiro', 'compras', 'salesperson', 'admin', 'manager', 'inteligencia_comercial', 'sem_papel', 'inativo']) papel;
-- Executa como a pessoa; devolve o jsonb da função, ou {"erro": sqlstate, "msg": ...}.
CREATE FUNCTION pg_temp.como(p_papel text, p_sql text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v jsonb; m text; u uuid := (SELECT id FROM gente WHERE papel = p_papel);
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(u::text, ''), true),
    set_config('request.jwt.claims', jsonb_build_object('sub', u, 'role', CASE WHEN u IS NULL THEN 'anon' ELSE 'authenticated' END, 'aal', 'aal1')::text, true);
  IF u IS NULL THEN SET LOCAL ROLE anon; ELSE SET LOCAL ROLE authenticated; END IF;
  BEGIN EXECUTE 'SELECT to_jsonb(x) FROM (' || p_sql || ') x(r)' INTO v; v := v->'r';
  EXCEPTION WHEN OTHERS THEN GET STACKED DIAGNOSTICS m = MESSAGE_TEXT; v := jsonb_build_object('erro', SQLSTATE, 'msg', m); END;
  RESET ROLE; PERFORM set_config('request.jwt.claim.sub', '', true), set_config('request.jwt.claims', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.pede(p_papel text, p_nome text, p_como text, p_cnpj text DEFAULT NULL, p_email text DEFAULT NULL) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.como(p_papel, format('SELECT public.cadastro_pedir(%L, %L, %L, %L, %L)', p_nome, p_como, p_cnpj, p_email, 'pagar a primeira compra'))
$$;
CREATE FUNCTION pg_temp.decide(p_papel text, p_id text, p_decisao text, p_motivo text DEFAULT NULL) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.como(p_papel, format('SELECT public.revisao_decidir(%L, %L, %L)', p_id, p_decisao, p_motivo))
$$;

DO $pedido$
DECLARE
  q record; r jsonb; a text; b text; c text; co uuid; n int; antes int; outro uuid;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) SELECT id, papel || '@pedido.example.invalid', jsonb_build_object('first_name', 'Prova', 'last_name', papel) FROM gente;
  INSERT INTO public.profiles(id, email, full_name, is_active) SELECT id, papel || '@pedido.example.invalid', 'Prova ' || papel, papel <> 'inativo' FROM gente
  ON CONFLICT (id) DO UPDATE SET is_active = EXCLUDED.is_active, full_name = EXCLUDED.full_name;
  INSERT INTO public.user_roles(user_id, role) SELECT id, papel::public.app_role FROM gente WHERE papel NOT IN ('sem_papel', 'inativo') ON CONFLICT DO NOTHING;
  INSERT INTO public.companies(nome_crm, cnpj) VALUES ('Prova Pedido Gráfica Central', '11.444.777/0001-61') RETURNING id INTO co;
  INSERT INTO public.company_emails(company_id, email) VALUES (co, 'contato@graficacentral.example.invalid');
  INSERT INTO public.fila_revisao(tipo, chave_origem, origem, payload) VALUES ('prova_outro_tipo', 'x', 'prova', '{"titulo":"x"}') RETURNING id INTO outro;
  SELECT count(*) INTO antes FROM public.companies;

  -- 1. pede quem tem acesso ativo; sem conta ou com conta inativa, não
  r := pg_temp.pede('financeiro', 'Metalúrgica Boreal Zeta', 'fornecedor', '45.723.174/0001-10', 'fiscal@borealzeta.example.invalid');
  a := r->>'id';
  IF r->>'status' <> 'success' OR (SELECT count(*) FROM public.companies) <> antes THEN RAISE EXCEPTION 'pedido do financeiro: %', r; END IF;
  FOR q IN SELECT papel FROM gente WHERE papel IN ('compras', 'salesperson', 'sem_papel') LOOP
    IF pg_temp.pede(q.papel, 'Prova de ' || q.papel, 'prestador')->>'status' IS DISTINCT FROM 'success' THEN RAISE EXCEPTION '% não conseguiu pedir', q.papel; END IF;
  END LOOP;
  IF pg_temp.pede('inativo', 'Prova inativo', 'fornecedor')->>'erro' IS DISTINCT FROM '42501' OR pg_temp.pede('ninguem', 'Prova anon', 'fornecedor')->>'erro' IS DISTINCT FROM '42501' THEN
    RAISE EXCEPTION 'pediu sem conta ativa'; END IF;
  -- 2. avisado na hora
  IF pg_temp.pede('compras', 'Outra', 'fornecedor', '11444777000161')->>'code' IS DISTINCT FROM 'JA_CADASTRADA' OR pg_temp.pede('compras', 'Outra', 'fornecedor', '45723174000110')->>'code' IS DISTINCT FROM 'JA_PEDIDA'
     OR pg_temp.pede('compras', 'prova DE compras', 'prestador')->>'code' IS DISTINCT FROM 'JA_PEDIDA' OR pg_temp.pede('compras', 'Outra', 'fornecedor', '123')->>'code' IS DISTINCT FROM 'CNPJ_INVALIDO'
     OR pg_temp.pede('compras', 'Outra', 'dono')->>'code' IS DISTINCT FROM 'PAPEL_INVALIDO' OR pg_temp.pede('compras', ' ', 'fornecedor')->>'code' IS DISTINCT FROM 'NOME_INVALIDO'
     OR pg_temp.pede('compras', 'Outra', 'fornecedor', NULL, 'nao-e-email')->>'code' IS DISTINCT FROM 'EMAIL_INVALIDO' THEN RAISE EXCEPTION 'pedido errado aceito'; END IF;

  -- 3. quem vê, quem compara e quem decide
  FOR q IN SELECT papel, papel IN ('admin', 'manager', 'inteligencia_comercial') AS pode FROM gente WHERE papel <> 'inativo' LOOP
    IF (pg_temp.como(q.papel, format('SELECT count(*) FROM public.fila_revisao WHERE id = %L', a)))::int <> q.pode::int THEN RAISE EXCEPTION '% e a fila', q.papel; END IF;
    r := pg_temp.como(q.papel, format('SELECT count(*) FROM public.cadastro_pedido_parecidas(%L)', a));
    IF (r->>'erro' IS NOT DISTINCT FROM '42501') = q.pode THEN RAISE EXCEPTION '% e as parecidas: %', q.papel, r; END IF;
    IF NOT q.pode AND pg_temp.decide(q.papel, a, 'aprovada')->>'code' IS DISTINCT FROM 'SEM_PERMISSAO' THEN RAISE EXCEPTION '% decidiu', q.papel; END IF;
    IF pg_temp.como(q.papel, format('UPDATE public.fila_revisao SET status = ''aprovada'' WHERE id = %L RETURNING 1', a))->>'erro' IS NULL THEN RAISE EXCEPTION '% escreveu direto na fila', q.papel; END IF;
  END LOOP;
  IF (SELECT count(*) FROM public.companies) <> antes THEN RAISE EXCEPTION 'empresa nasceu sem decisão'; END IF;

  -- 4a. sem parecida: aprovar cria com o papel, e avisa quem pediu
  r := pg_temp.decide('inteligencia_comercial', a, 'aprovada');
  SELECT f.resultado_id INTO co FROM public.fila_revisao f WHERE f.id = a::uuid;
  IF r->>'status' <> 'success' OR NOT EXISTS (SELECT 1 FROM public.companies x WHERE x.id = co AND x.nome_crm = 'Metalúrgica Boreal Zeta' AND x.cnpj = '45723174000110' AND x.is_supplier AND NOT coalesce(x.is_customer, false) AND x.user_id IS NULL)
     OR NOT EXISTS (SELECT 1 FROM public.company_roles WHERE company_id = co AND papel = 'fornecedor' AND encerrado_em IS NULL)
     OR NOT EXISTS (SELECT 1 FROM public.company_emails WHERE company_id = co AND email = 'fiscal@borealzeta.example.invalid')
     OR NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = a::uuid AND user_id = (SELECT id FROM gente WHERE papel = 'financeiro') AND title = 'Empresa cadastrada') THEN
    RAISE EXCEPTION 'aprovação: %', r; END IF;
  IF pg_temp.decide('admin', a, 'recusada', 'de novo')->>'code' IS DISTINCT FROM 'JA_DECIDIDO' THEN RAISE EXCEPTION 'decidiu duas vezes'; END IF;
  -- 4b. parecida por nome, domínio do e-mail e raiz do CNPJ: aprovar sem dizer o motivo não cria nada
  b := pg_temp.pede('compras', 'Prova Pedido Grafica Central Ltda', 'fornecedor', '11.444.777/0002-42', 'vendas@graficacentral.example.invalid')->>'id';
  r := pg_temp.como('manager', format('SELECT jsonb_agg(p.por) FROM public.cadastro_pedido_parecidas(%L) p WHERE p.nome = ''Prova Pedido Gráfica Central''', b));
  IF r IS DISTINCT FROM '[["domínio do e-mail", "mesma raiz de CNPJ", "nome"]]'::jsonb THEN RAISE EXCEPTION 'parecidas: %', r; END IF;
  SELECT count(*) INTO n FROM public.companies;
  r := pg_temp.decide('manager', b, 'aprovada');
  IF r->>'erro' IS DISTINCT FROM '22023' OR r->>'msg' NOT LIKE '%parecida%' OR (SELECT count(*) FROM public.companies) <> n OR (SELECT status FROM public.fila_revisao WHERE id = b::uuid) <> 'pendente' THEN RAISE EXCEPTION 'aprovou sem olhar a parecida: %', r; END IF;
  r := pg_temp.decide('manager', b, 'aprovada', 'É a filial de Curitiba');
  IF r->>'status' IS DISTINCT FROM 'success' OR (SELECT count(*) FROM public.companies) <> n + 1 THEN RAISE EXCEPTION 'filial não foi criada: %', r; END IF;
  -- 4c. o CNPJ entrou por outro caminho enquanto o pedido esperava: não nasce duplicada
  c := pg_temp.pede('compras', 'Prova Corrida', 'transportadora', '19.131.243/0001-97')->>'id';
  -- A matriz já existe (entrou por outro caminho) com o mesmo CNPJ do pedido: o gatilho de unicidade
  -- barra o UPDATE (23505), então ela nasce pelo INSERT já com o CNPJ, que é o caminho de produção.
  INSERT INTO public.companies (nome_crm, cnpj) VALUES ('Prova Corrida Matriz', '19.131.243/0001-97');
  r := pg_temp.decide('admin', c, 'aprovada', 'não é a mesma');
  IF r->>'erro' IS DISTINCT FROM '23505' OR (SELECT status FROM public.fila_revisao WHERE id = c::uuid) <> 'pendente' THEN RAISE EXCEPTION 'CNPJ repetido nasceu: %', r; END IF;
  -- 4d. recusa: motivo obrigat?rio (e recusa sem motivo n?o fica gravada) e CNPJ que n?o ? a matriz, mas ainda sem dono.
  -- Quem recusa recebe o pedido de volta para dizer o motivo; recusado, quem pediu ? avisado.
  SELECT count(*) INTO n FROM public.companies;
  r := pg_temp.decide('admin', c, 'recusada');
  IF r->>'code' IS DISTINCT FROM 'MOTIVO_OBRIGATORIO' OR (SELECT status FROM public.fila_revisao WHERE id = c::uuid) <> 'pendente' THEN RAISE EXCEPTION 'recusa sem motivo ficou gravada: %', r; END IF;
  r := pg_temp.decide('admin', c, 'recusada', 'CNPJ já cadastrado em outra empresa: confira com o gestor');
  IF r->>'status' IS DISTINCT FROM 'success' OR (SELECT status FROM public.fila_revisao WHERE id = c::uuid) <> 'recusada'
     OR (SELECT count(*) FROM public.companies) <> n
     OR NOT EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = c::uuid AND user_id = (SELECT id FROM gente WHERE papel = 'compras')
                    AND title = 'Pedido de cadastro recusado' AND message LIKE 'Prova Corrida: CNPJ já cadastrado%') THEN
    RAISE EXCEPTION 'recusa: %', r; END IF;
  -- recusado pode ser pedido de novo; prestador nasce prestador, e não fornecedor
  SELECT f.id::text INTO a FROM public.fila_revisao f WHERE f.payload->'dados'->>'nome' = 'Prova de sem_papel';
  r := pg_temp.decide('admin', a, 'aprovada', 'conferi, é nova');
  IF (SELECT array_agg(papel) FROM public.company_roles WHERE encerrado_em IS NULL AND company_id = (SELECT resultado_id FROM public.fila_revisao WHERE id = a::uuid)) IS DISTINCT FROM ARRAY['prestador'] THEN RAISE EXCEPTION 'papel de prestador: %', r; END IF;

  -- 5. cada um vê só os seus, com a situação e o motivo
  r := pg_temp.como('compras', 'SELECT jsonb_agg(p.status ORDER BY p.nome) FROM public.cadastro_meus_pedidos() p');
  IF r IS DISTINCT FROM '["recusada", "pendente", "aprovada"]'::jsonb THEN RAISE EXCEPTION 'meus pedidos: %', r; END IF;
  IF pg_temp.como('ninguem', 'SELECT count(*) FROM public.cadastro_meus_pedidos()')->>'erro' IS DISTINCT FROM '42501' THEN RAISE EXCEPTION 'anônimo leu pedidos'; END IF;
  -- 6. tipo que já existia: aprovar só registra
  SELECT count(*) INTO n FROM public.companies;
  IF pg_temp.decide('admin', outro::text, 'aprovada')->>'status' <> 'success' OR (SELECT count(*) FROM public.companies) <> n OR (SELECT resultado_id FROM public.fila_revisao WHERE id = outro) IS NOT NULL THEN RAISE EXCEPTION 'mudou outro tipo da fila'; END IF;
END $pedido$;
SELECT 'pedido_de_cadastro: OK' AS result;
ROLLBACK;
