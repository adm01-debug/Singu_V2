-- Cliente com problema na Receita (migration 20270101190000):
--   1. o vendedor vê os seus, o gestor vê todos;  2. filtros da carteira;  3. candidatos ao CNPJ novo;
--   4. manter e CNPJ novo, com motivo;  5. sair e devolver, só gestor, com trilha;  6. aviso desligado até ter data, e uma vez só;
--   7. situação que muda reabre o caso.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'receita.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'receita.example.invalid'), updated_at = now();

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
CREATE FUNCTION pg_temp.cliente(p_nome text, p_cnpj text, p_situacao text, p_vendedor integer) RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE e uuid; c uuid;
BEGIN
  INSERT INTO public.companies(nome_crm, cnpj, situacao_rf, situacao_rf_data, is_customer) VALUES (p_nome, p_cnpj, p_situacao, '2026-05-10', true) RETURNING id INTO e;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (e, p_vendedor) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id RETURNING id INTO c;
  INSERT INTO public.customer_ownership_history(customer_id, company_id, vendedor_id, data_inicio) VALUES (c, e, p_vendedor, CURRENT_DATE - 30);
  RETURN c;
END $$;

DO $prova$
DECLARE
  g uuid := gen_random_uuid(); adm uuid := gen_random_uuid(); va uuid := gen_random_uuid(); vb uuid := gen_random_uuid();
  baixada uuid; inapta uuid; ativa uuid; de_b uuid; sem uuid; nova uuid; outra uuid;
  lista text := 'SELECT string_agg(nome, '','' ORDER BY nome) FROM public.carteira_receita_listar(%s, 200) WHERE nome LIKE ''Vrt %%''';
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@receita.example.invalid' FROM unnest(ARRAY[g, adm, va, vb]) u;
  INSERT INTO public.profiles(id, email, full_name, is_active) SELECT u, u || '@receita.example.invalid', n, true FROM (VALUES (g, 'Gestor'), (adm, 'Admin'), (va, 'A'), (vb, 'B')) t(u, n) ON CONFLICT (id) DO UPDATE SET is_active = true, full_name = EXCLUDED.full_name;
  INSERT INTO public.user_roles(user_id, role) VALUES (g, 'manager'), (adm, 'admin'), (va, 'salesperson'), (vb, 'salesperson') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor, is_active) VALUES (987701001, 'Vend A', true, true), (987701002, 'Vend B', true, true);
  UPDATE public.profiles SET bitrix_user_id = 987701001 WHERE id = va;
  UPDATE public.profiles SET bitrix_user_id = 987701002 WHERE id = vb;
  baixada := pg_temp.cliente('Vrt Baixada Metal', '11222333000181', 'Baixada', 987701001);
  inapta := pg_temp.cliente('Vrt Inapta', '22333444000181', 'INAPTA', 987701001);
  ativa := pg_temp.cliente('Vrt Ativa', '33444555000181', 'Ativa', 987701001);
  de_b := pg_temp.cliente('Vrt Do B', '44555666000181', 'Suspensa', 987701002);
  sem := pg_temp.cliente('Vrt Sem CNPJ', NULL, NULL, 987701001);
  INSERT INTO public.companies(nome_crm, cnpj, situacao_rf) VALUES ('Vrt Outro Nome', '11222333000262', 'ATIVA') RETURNING id INTO nova;
  INSERT INTO public.companies(nome_crm, cnpj, situacao_rf) VALUES ('Vrt Baixada Metal', '99888777000166', 'Baixada') RETURNING id INTO outra;

  -- 1. quem vê o quê
  PERFORM pg_temp.confere('A vê os dele', pg_temp.como(va, format(lista, 'true')), 'Vrt Baixada Metal,Vrt Inapta');
  PERFORM pg_temp.confere('B vê o dele', pg_temp.como(vb, format(lista, 'true')), 'Vrt Do B');
  PERFORM pg_temp.confere('gestor vê todos', pg_temp.como(g, format(lista, 'true')), 'Vrt Baixada Metal,Vrt Do B,Vrt Inapta');
  -- 2. filtros da carteira
  PERFORM pg_temp.confere('filtro Receita', pg_temp.como(va, 'SELECT string_agg(nome, '','' ORDER BY nome) FROM public.carteira_minha_listar(''Vrt'', ''RECEITA'')'), 'Vrt Baixada Metal,Vrt Inapta');
  PERFORM pg_temp.confere('filtro sem CNPJ', pg_temp.como(va, 'SELECT string_agg(nome, '','' ORDER BY nome) FROM public.carteira_minha_listar(''Vrt'', ''SEM_CNPJ'')'), 'Vrt Sem CNPJ');
  -- 3. CNPJ novo: a de mesma raiz e ativa; a de nome igual, mas baixada, não serve
  PERFORM pg_temp.confere('candidatos', pg_temp.como(va, format('SELECT string_agg(nome || ''/'' || array_to_string(por, ''+''), '','') FROM public.carteira_receita_cnpj_novo(%L)', baixada)), 'Vrt Outro Nome/mesma raiz do CNPJ');
  PERFORM pg_temp.confere('B não procura no do A', pg_temp.como(vb, format('SELECT count(*)::text FROM public.carteira_receita_cnpj_novo(%L)', baixada)), '42501');
  -- 4. manter e CNPJ novo
  PERFORM pg_temp.confere('B decide no do A', pg_temp.como(vb, format('SELECT public.carteira_receita_decidir(%L, ''manter'', ''motivo'')', baixada)), '42501');
  PERFORM pg_temp.confere('sem motivo', pg_temp.como(va, format('SELECT public.carteira_receita_decidir(%L, ''manter'', '' '')', inapta)), '22023');
  PERFORM pg_temp.confere('cliente ativo', pg_temp.como(va, format('SELECT public.carteira_receita_decidir(%L, ''manter'', ''motivo'')', ativa)), '55000');
  PERFORM pg_temp.confere('manter', pg_temp.como(va, format('SELECT public.carteira_receita_decidir(%L, ''manter'', ''está regularizando'')->>''status''', inapta)), 'success');
  PERFORM pg_temp.confere('CNPJ novo sem empresa', pg_temp.como(va, format('SELECT public.carteira_receita_decidir(%L, ''novo_cnpj'', ''trocou'')', baixada)), '22023');
  PERFORM pg_temp.confere('CNPJ novo', pg_temp.como(va, format('SELECT public.carteira_receita_decidir(%L, ''novo_cnpj'', ''trocou'', %L)->>''status''', baixada, nova)), 'success');
  PERFORM pg_temp.confere('A já decidiu os dois', pg_temp.como(va, format(lista, 'true')), NULL);
  PERFORM pg_temp.confere('o gestor ainda vê o CNPJ novo', pg_temp.como(g, 'SELECT string_agg(nome || ''>'' || coalesce(nova_empresa, ''-''), '','' ORDER BY nome) FROM public.carteira_receita_listar(true, 200) WHERE nome LIKE ''Vrt %'''), 'Vrt Baixada Metal>Vrt Outro Nome,Vrt Do B>-');
  PERFORM pg_temp.confere('ninguém saiu sozinho', (SELECT count(*)::text FROM public.customers WHERE id IN (baixada, inapta, ativa, de_b) AND vendedor_id IS NOT NULL), '4');
  -- 5. sair e devolver
  PERFORM pg_temp.confere('vendedor tira', pg_temp.como(va, format('SELECT public.carteira_receita_decidir(%L, ''sair'', ''fechou'')', baixada)), '42501');
  PERFORM pg_temp.confere('administrador sem segundo fator tira', pg_temp.como(adm, format('SELECT public.carteira_receita_decidir(%L, ''sair'', ''fechou'')', baixada), 'aal1'), '42501');
  PERFORM pg_temp.confere('gestor tira', pg_temp.como(g, format('SELECT public.carteira_receita_decidir(%L, ''sair'', ''fechou de vez'')->>''status''', baixada)), 'success');
  PERFORM pg_temp.confere('saiu, com trilha', (SELECT concat_ws('/', c.vendedor_id IS NULL, h.motivo_saida, h.data_fim = CURRENT_DATE, e.evento_tipo, e.observacoes, co.status) FROM public.customers c JOIN public.companies co ON co.id = c.company_id JOIN public.customer_ownership_history h ON h.customer_id = c.id JOIN public.customer_events e ON e.customer_id = c.id AND e.evento_tipo = 'SAIU_DA_CARTEIRA' WHERE c.id = baixada), 't/SITUACAO_RECEITA/t/SAIU_DA_CARTEIRA/fechou de vez/ativo');
  PERFORM pg_temp.confere('gestor ainda acha quem saiu', pg_temp.como(g, 'SELECT string_agg(acao, '','') FROM public.carteira_receita_listar(false, 200) WHERE nome = ''Vrt Baixada Metal'''), 'sair');
  PERFORM pg_temp.confere('vendedor devolve', pg_temp.como(va, format('SELECT public.carteira_receita_decidir(%L, ''devolver'', ''volta'')', baixada)), '42501');
  PERFORM pg_temp.confere('gestor devolve', pg_temp.como(g, format('SELECT public.carteira_receita_decidir(%L, ''devolver'', ''foi engano'')->>''status''', baixada)), 'success');
  PERFORM pg_temp.confere('voltou ao mesmo vendedor', (SELECT concat_ws('/', c.vendedor_id, (SELECT count(*) FROM public.customer_ownership_history h WHERE h.customer_id = c.id AND h.data_fim IS NULL)) FROM public.customers c WHERE c.id = baixada), '987701001/1');
  PERFORM pg_temp.confere('devolver de novo', pg_temp.como(g, format('SELECT public.carteira_receita_decidir(%L, ''devolver'', ''de novo'')', baixada)), '55000');
  IF has_table_privilege('service_role', 'public.carteira_receita_decisoes', 'DELETE') OR has_table_privilege('authenticated', 'public.carteira_receita_decisoes', 'INSERT') THEN RAISE EXCEPTION 'trilha aberta'; END IF;
  PERFORM pg_temp.confere('B não lê a trilha do A', pg_temp.como(vb, format('SELECT count(*)::text FROM public.carteira_receita_decisoes WHERE customer_id = %L', baixada)), '0');

  -- 6. aviso: nasce desligado; com data futura, espera; ligado, avisa uma vez
  DELETE FROM public.notifications WHERE user_id IN (g, adm, va, vb);
  PERFORM pg_temp.confere('nasce desligado', public.carteira_avisar_receita()->>'status', 'desligado');
  UPDATE public.config_regras_negocio SET valor = (CURRENT_DATE + 5)::text WHERE chave = 'CARTEIRA_AVISO_RECEITA_DESDE';
  PERFORM pg_temp.confere('espera o dia', public.carteira_avisar_receita()->>'status', 'desligado');
  PERFORM pg_temp.confere('nada saiu', (SELECT count(*)::text FROM public.notifications WHERE user_id IN (g, adm, va, vb)), '0');
  UPDATE public.config_regras_negocio SET valor = (CURRENT_DATE - 1)::text WHERE chave = 'CARTEIRA_AVISO_RECEITA_DESDE';
  PERFORM pg_temp.confere('ligado', public.carteira_avisar_receita()->>'status', 'success');
  PERFORM pg_temp.confere('só avisa do que ninguém decidiu', (SELECT string_agg(customer_id::text, ',') FROM public.carteira_alertas WHERE tipo = 'RECEITA' AND customer_id IN (baixada, inapta, ativa, de_b, sem)), de_b::text);
  PERFORM pg_temp.confere('um por pessoa: B e o gestor', (SELECT string_agg(CASE user_id WHEN vb THEN 'B' WHEN g THEN 'gestor' ELSE 'outro' END, ',' ORDER BY user_id = g) FROM public.notifications WHERE user_id IN (g, adm, va, vb)), 'B,gestor');
  PERFORM pg_temp.confere('segunda rodada', public.carteira_avisar_receita()->>'clientes_novos', '0');
  PERFORM pg_temp.confere('sem repetir', (SELECT count(*)::text FROM public.notifications WHERE user_id IN (g, adm, va, vb)), '2');
  PERFORM pg_temp.confere('pessoa logada não dispara', pg_temp.como(g, 'SELECT public.carteira_avisar_receita()'), '42501');

  -- 7. inapta que foi baixada volta para a lista: a decisão era sobre a outra situação
  UPDATE public.companies SET situacao_rf = 'Baixada' WHERE id = (SELECT company_id FROM public.customers WHERE id = inapta);
  PERFORM pg_temp.confere('reabre quando muda', pg_temp.como(va, 'SELECT count(*)::text FROM public.carteira_receita_listar(true, 200) WHERE nome = ''Vrt Inapta'''), '1');

  -- 8. baixada/inapta/suspensa/nula SAI do rodizio automatico (E244 secao 4), mas continua visivel na lista
  PERFORM pg_temp.confere('baixada fora do rodizio', public.fn_rodizio_cliente_retido(baixada)::text, 'true');
  PERFORM pg_temp.confere('inapta fora do rodizio', public.fn_rodizio_cliente_retido(inapta)::text, 'true');
  PERFORM pg_temp.confere('suspensa fora do rodizio', public.fn_rodizio_cliente_retido(de_b)::text, 'true');
  PERFORM pg_temp.confere('ativa segue no rodizio', public.fn_rodizio_cliente_retido(ativa)::text, 'false');
  PERFORM pg_temp.confere('sem CNPJ segue no rodizio (nao inventa situacao)', public.fn_rodizio_cliente_retido(sem)::text, 'false');
END $prova$;
SELECT 'carteira_situacao_na_receita: OK' AS result;
ROLLBACK;
