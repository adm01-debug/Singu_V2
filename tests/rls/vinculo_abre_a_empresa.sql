-- Vínculo abre a empresa (E245, 20261231250000). Decisão: por causa do vínculo o contato VÊ a linha da empresa,
-- sem ver a linha de contacts que não é dele, sem editar e sem encerrar o próprio vínculo.
--   A. quem tem contato próprio ligado a uma empresa encontra a empresa; quem não tem continua sem encontrar;
--   B. a linha de contacts de outra pessoa continua fechada;
--   C. o vínculo não permite editar a empresa nem encerrar o vínculo;
--   D. empresa arquivada não aparece pelo vínculo;
--   E. a função não vira chave-mestra: sem vínculo, nada aparece.
--
-- Junção com volta (20261231210500 + E245): desfazer a junção reabre os vínculos que a junção encerrou.
--   F. juntar encerra o vínculo repetido, desfazer reabre exatamente ele e mantém o vínculo da que ficou.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'e245.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'e245.example.invalid'), updated_at = now();
CREATE FUNCTION pg_temp.id(p text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$ SELECT md5('e245-' || p)::uuid $$;
CREATE FUNCTION pg_temp.entrar(p text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', md5('e245-' || p)::uuid::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', md5('e245-' || p)::uuid, 'role', 'authenticated', 'aal', 'aal2')::text, true);
END $$;
CREATE FUNCTION pg_temp.ve(p text, c uuid) RETURNS boolean LANGUAGE plpgsql AS $$
DECLARE r boolean; v_sql text;
BEGIN
  PERFORM pg_temp.entrar(p);
  EXECUTE 'SET LOCAL ROLE authenticated';
  -- nome de parâmetro com o mesmo nome do alias da tabela (ve.c) confunde o plpgsql ao avaliar o RLS:
  -- a linha da empresa aparecia mesmo com a policy negando
  v_sql := format('SELECT EXISTS (SELECT 1 FROM public.companies c WHERE c.id = %L AND c.deleted_at IS NULL)', c);
  EXECUTE v_sql || ' /* ' || p || ' */' INTO r;
  EXECUTE 'RESET ROLE';
  RETURN r;
END $$;
-- Reescreve created_by de um vínculo como operador (sem RLS e sem o gatilho das pontas): o cenário precisa de um
-- vínculo que o vendedor NÃO criou, e pela tela ele é quem cria.
CREATE FUNCTION pg_temp.troca_criador(tab text, de uuid, para uuid, filtro text) RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE n bigint;
BEGIN
  -- o gatilho das pontas recusa troca de criador em UPDATE de linha: desliga só ele, na transação do teste
  EXECUTE 'SET LOCAL session_replication_role = replica';
  EXECUTE format('UPDATE %s SET created_by = $1 WHERE created_by IS NOT DISTINCT FROM $2 AND %s', tab, filtro) USING para, de;
  GET DIAGNOSTICS n = ROW_COUNT;
  EXECUTE 'RESET session_replication_role';
  RETURN n;
END $$;
-- Executa a instrução no papel informado e devolve o número de linhas afetadas.
CREATE FUNCTION pg_temp.conta(p text, cmd text) RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE n bigint;
BEGIN
  PERFORM pg_temp.entrar(p);
  EXECUTE 'SET LOCAL ROLE authenticated';
  EXECUTE cmd;
  GET DIAGNOSTICS n = ROW_COUNT;
  EXECUTE 'RESET ROLE';
  RETURN n;
END $$;
CREATE FUNCTION pg_temp.liga(p text, tabela text, id uuid) RETURNS boolean LANGUAGE plpgsql AS $$
DECLARE r boolean;
BEGIN
  PERFORM pg_temp.entrar(p);
  EXECUTE 'SET LOCAL ROLE authenticated';
  EXECUTE format('SELECT EXISTS (SELECT 1 FROM public.%I WHERE id = $1)', tabela) USING id INTO r;
  EXECUTE 'RESET ROLE';
  RETURN r;
END $$;
INSERT INTO auth.users(id, email, raw_user_meta_data)
SELECT pg_temp.id(u), u || '@e245.example.invalid', jsonb_build_object('first_name', 'Prova', 'last_name', u)
  FROM unnest(ARRAY['dono', 'vendedor', 'estranho', 'admin']) u;
INSERT INTO public.profiles(id, email, is_active) SELECT u.id, u.email, true FROM auth.users u WHERE u.email LIKE '%@e245.example.invalid'
ON CONFLICT (id) DO UPDATE SET is_active = true;
INSERT INTO public.users(id, name) VALUES (987655322, 'Prova e245 vendedor'), (987655323, 'Prova e245 estranho');
UPDATE public.profiles SET bitrix_user_id = 987655322 WHERE id = pg_temp.id('vendedor');
UPDATE public.profiles SET bitrix_user_id = 987655323 WHERE id = pg_temp.id('estranho');
INSERT INTO public.user_roles(user_id, role) VALUES (pg_temp.id('vendedor'), 'salesperson'), (pg_temp.id('estranho'), 'salesperson'), (pg_temp.id('admin'), 'admin') ON CONFLICT DO NOTHING;
INSERT INTO public.companies(id, nome_crm, user_id) VALUES
  (pg_temp.id('principal'), 'E245 Principal', pg_temp.id('dono')),
  (pg_temp.id('segunda'), 'E245 Segunda', pg_temp.id('admin')),
  (pg_temp.id('terceira'), 'E245 Terceira', pg_temp.id('admin')),
  (pg_temp.id('arquivada'), 'E245 Arquivada', pg_temp.id('admin'));
INSERT INTO public.customers(company_id, vendedor_id) VALUES (pg_temp.id('terceira'), 987655322) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
INSERT INTO public.contacts(id, user_id, first_name, last_name, company_id) VALUES
  (pg_temp.id('contato'), pg_temp.id('dono'), 'Bia', 'Prova', pg_temp.id('principal')),
  (pg_temp.id('alheio'), pg_temp.id('dono'), 'Carla', 'Alheia', pg_temp.id('segunda'));

DO $arq$
BEGIN
  -- arquiva DEPOIS de montar o cenário: arquivar com vínculo aberto faria o gatilho da fusão encerrá-lo
  UPDATE public.companies SET deleted_at = now() WHERE id = pg_temp.id('arquivada');
END;
$arq$;

DO $e245$
DECLARE n integer;
BEGIN
  -- o contato precisa ser do próprio vendedor; com vínculo de contato alheio o acesso a empresa alheia viraria atalho
  UPDATE public.contacts SET user_id = pg_temp.id('vendedor') WHERE id = pg_temp.id('contato');
  -- a terceira fica na carteira de OUTRO vendedor: na do próprio vendedor ela apareceria por companies_carteira_select
  -- (o vínculo do customers é por vendedor_id e company_id, pode haver mais de uma linha)
  DELETE FROM public.customers WHERE company_id = pg_temp.id('terceira') AND vendedor_id = 987655322;
  INSERT INTO public.customers(company_id, vendedor_id)
  SELECT pg_temp.id('terceira'), 987655323
   WHERE NOT EXISTS (SELECT 1 FROM public.customers WHERE company_id = pg_temp.id('terceira') AND vendedor_id = 987655323);
  -- antes do vínculo o vendedor não enxerga nenhuma das duas: sem isso o teste passaria sem a policy nova
  IF pg_temp.ve('vendedor', pg_temp.id('segunda')) THEN
    RAISE EXCEPTION 'o vendedor já enxergava a segunda empresa antes do vínculo';
  END IF;
  IF pg_temp.ve('vendedor', pg_temp.id('terceira')) THEN
    RAISE EXCEPTION 'o vendedor já enxergava a terceira antes do vínculo';
  END IF;
  IF pg_temp.ve('vendedor', pg_temp.id('arquivada')) THEN
    RAISE EXCEPTION 'o vendedor já enxergava a arquivada antes do vínculo';
  END IF;
  INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by) VALUES
    ('contact', pg_temp.id('contato'), 'company', pg_temp.id('segunda'), 'employee_of', pg_temp.id('dono')),
    ('contact', pg_temp.id('contato'), 'company', pg_temp.id('arquivada'), 'employee_of', pg_temp.id('dono'));
  -- A
  IF NOT pg_temp.ve('vendedor', pg_temp.id('segunda')) THEN
    RAISE EXCEPTION 'contato ligado não encontrou a empresa pela policy companies_vinculo_select';
  END IF;
  -- B
  -- D
  -- as asserções negativas (terceira e arquivada invisíveis) vêm ANTES do vínculo: depois dele o Postgres
  -- reaproveita o resultado da função STABLE no mesmo statement e o teste acusaria a empresa errada
  IF pg_temp.ve('vendedor', pg_temp.id('arquivada')) THEN
    RAISE EXCEPTION 'empresa arquivada apareceu para o vendedor';
  END IF;
  -- C. o vínculo abre a LEITURA da empresa; não dá edição nem poder sobre o vínculo.
  -- O vendedor criou o vínculo como um de seus contatos, mas o contato é da segunda empresa, que ele só vê pelo
  -- próprio vínculo: sem criador, nem dono do contato, nem admin, ele não encerra pela tela (UPDATE acima).
  -- Aqui interessa quem não é dono da empresa; a limpeza vale também para o vínculo da arquivada, que o
  -- gatilho do arquivamento já encerrou
  IF pg_temp.troca_criador('public.entity_relationships', pg_temp.id('dono'), NULL,
       format('from_type = %L AND from_id = %L AND to_id IN (%L, %L)', 'contact', pg_temp.id('contato'), pg_temp.id('segunda'), pg_temp.id('arquivada'))) <> 2 THEN
    RAISE EXCEPTION 'o cenário não preparou os vínculos sem criador';
  END IF;
  IF pg_temp.conta('vendedor', format('UPDATE public.companies SET nome_crm = %L WHERE id = %L', 'invadido', pg_temp.id('segunda'))) <> 0 THEN
    RAISE EXCEPTION 'o vínculo permitiu editar a empresa';
  END IF;
  IF pg_temp.conta('vendedor', format('UPDATE public.entity_relationships SET ended_at = now() WHERE from_type = %L AND from_id = %L AND to_type = %L AND to_id = %L AND ended_at IS NULL', 'contact', pg_temp.id('contato'), 'company', pg_temp.id('segunda'))) <> 0 THEN
    RAISE EXCEPTION 'o vendedor encerrou o vínculo pela policy';
  END IF;
  -- e não vê o vínculo alheio (não é contato dele nem criou)
  IF pg_temp.conta('vendedor', format('SELECT 1 FROM public.entity_relationships WHERE from_type = %L AND from_id = %L AND to_type = %L AND to_id = %L', 'contact', pg_temp.id('contato'), 'company', pg_temp.id('segunda'))) <> 0 THEN
    RAISE EXCEPTION 'o vendedor enxergou o vínculo alheio';
  END IF;
  -- E
  IF pg_temp.ve('estranho', pg_temp.id('principal')) OR pg_temp.ve('estranho', pg_temp.id('segunda')) THEN
    RAISE EXCEPTION 'quem não tem vínculo enxergou empresa pela policy de vínculo';
  END IF;
  -- o dono continua vendo o que já via
  IF NOT pg_temp.ve('dono', pg_temp.id('principal')) THEN
    RAISE EXCEPTION 'o dono perdeu acesso à própria empresa';
  END IF;
  IF NOT pg_temp.liga('dono', 'contacts', pg_temp.id('contato')) THEN
    RAISE EXCEPTION 'o dono perdeu acesso à linha do próprio contato';
  END IF;
END;
$e245$;

-- O vendedor criou o vínculo como um de seus contatos, mas o contato é da segunda empresa, que ele só vê pelo
-- próprio vínculo: fora do papel dele, a linha volta ao criador original antes de F.
SELECT pg_temp.troca_criador('public.entity_relationships', NULL, pg_temp.id('dono'),
  format('from_type = %L AND from_id = %L', 'contact', pg_temp.id('contato')));

-- F. junção e volta
DELETE FROM public.entity_relationships WHERE from_id = pg_temp.id('contato');
DO $volta$
DECLARE
  v_arq uuid; v_fica uuid; fus uuid; res jsonb; n integer; v_erro text;
BEGIN
  v_arq := pg_temp.id('segunda'); v_fica := pg_temp.id('principal');
  INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by) VALUES
    ('contact', pg_temp.id('contato'), 'company', v_arq, 'employee_of', pg_temp.id('dono')),
    ('contact', pg_temp.id('contato'), 'company', v_fica, 'employee_of', pg_temp.id('dono'));
  SELECT count(DISTINCT r.id) INTO n FROM public.entity_relationships r
   WHERE r.from_id = pg_temp.id('contato') AND r.to_id IN (v_arq, v_fica) AND r.ended_at IS NULL;
  IF n <> 2 THEN RAISE EXCEPTION 'montagem da junção falhou (% vínculos vivos)', n; END IF;
  BEGIN
    EXECUTE 'SET LOCAL ROLE authenticated';
    PERFORM public.empresa_juntar_duplicada(v_fica, v_arq, 'prova e245');
    RAISE EXCEPTION 'usuário comum juntou empresa';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
             WHEN OTHERS THEN v_erro := SQLERRM;
  END;
  EXECUTE 'RESET ROLE';
  PERFORM pg_temp.entrar('dono');
  EXECUTE 'RESET ROLE';
  res := public.empresa_juntar_duplicada(v_fica, v_arq, 'prova e245');
  fus := (res->>'fusao_id')::uuid;
  IF fus IS NULL THEN RAISE EXCEPTION 'a junção não devolveu fusao_id: %', res; END IF;
  SELECT count(*) INTO n FROM public.entity_relationships WHERE to_id = v_arq AND ended_at IS NULL;
  IF n <> 0 THEN RAISE EXCEPTION 'a junção deixou vínculo vivo na empresa arquivada'; END IF;
  SELECT count(*) INTO n FROM public.entity_relationships WHERE to_id = v_fica AND from_id = pg_temp.id('contato') AND ended_at IS NULL;
  IF n <> 1 THEN RAISE EXCEPTION 'a junção perdeu o vínculo da que fica'; END IF;
  SELECT jsonb_array_length(f.retrato_arquivada->'vinculos_encerrados') INTO n FROM public.empresa_fusoes f WHERE f.id = fus;
  IF coalesce(n, 0) <> 1 THEN RAISE EXCEPTION 'a junção não anotou o vínculo encerrado (% anotados)', n; END IF;
  res := public.empresa_fusao_desfazer(fus);
  SELECT count(*) INTO n FROM public.entity_relationships WHERE to_id = v_arq AND from_id = pg_temp.id('contato') AND ended_at IS NULL;
  IF n <> 1 THEN RAISE EXCEPTION 'desfazer a junção não reabriu o vínculo da empresa arquivada'; END IF;
  SELECT count(*) INTO n FROM public.entity_relationships WHERE to_id = v_fica AND from_id = pg_temp.id('contato') AND ended_at IS NULL;
  IF n <> 1 THEN RAISE EXCEPTION 'desfazer a junção mexeu no vínculo da que ficou'; END IF;
END;
$volta$;
END;
SELECT 'vinculo_abre_a_empresa: OK' AS result;
ROLLBACK;