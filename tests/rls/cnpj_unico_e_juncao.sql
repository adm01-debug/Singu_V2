-- CNPJ único e junção de repetidas (20261226210500):
--   1. a trava recusa CNPJ repetido em cadastro novo e em troca de CNPJ, com ou sem pontuação, e sem
--      depender do que o usuário enxerga; repetido antigo continua editável;
--   2. duvidoso vai para a fila e não é juntado sozinho; aprovar junta, recusar justifica;
--   3. juntar move o que está ligado, preenche só o vazio, arquiva com ligação e dá para desfazer;
--   4. CNPJ diferente nunca é juntado; usuário comum não chama a junção.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'cnpj.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'cnpj.example.invalid'), updated_at = now();
DO $cnpj$
DECLARE
  dono uuid := gen_random_uuid();
  outro uuid := gen_random_uuid();
  gestor uuid := gen_random_uuid();
  a uuid := gen_random_uuid(); b uuid := gen_random_uuid();   -- repetidas de nome diferente
  c uuid := gen_random_uuid(); d uuid := gen_random_uuid();   -- repetidas de nome igual
  e uuid := gen_random_uuid(); s uuid := gen_random_uuid();   -- com e sem CNPJ, mesmo nome e cidade
  f1 uuid := gen_random_uuid(); f2 uuid := gen_random_uuid(); -- filiais de cidades diferentes, CNPJ repetido por engano
  cont uuid := gen_random_uuid();
  caso uuid; caso2 uuid; fus uuid;
  res jsonb; n integer; txt text; barrado boolean;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (dono, dono || '@cnpj.example.invalid', '{"first_name":"Prova","last_name":"Dono"}'),
    (outro, outro || '@cnpj.example.invalid', '{"first_name":"Prova","last_name":"Outro"}'),
    (gestor, gestor || '@cnpj.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}');
  INSERT INTO public.user_roles(user_id, role) VALUES (gestor, 'manager') ON CONFLICT DO NOTHING;

  -- repetidas que já existiam antes da trava
  ALTER TABLE public.companies DISABLE TRIGGER trg_companies_cnpj_unico;
  INSERT INTO public.companies(id, nome_crm, razao_social, cnpj, user_id, is_customer, bitrix_company_id, website, situacao_rf) VALUES
    (a, 'Mercado da Prova', 'MERCADO DA PROVA', '11.222.333/0001-81', dono, true, 990000001, NULL, NULL),
    (b, 'Comercial Exemplo Ltda', 'COMERCIAL EXEMPLO LTDA', '11222333000181', dono, true, NULL, 'https://exemplo.invalid', 'ATIVA');
  INSERT INTO public.companies(id, nome_crm, cnpj, user_id) VALUES
    (c, 'Volus Prova', '45997418000153', dono), (d, 'VOLUS PROVA Instituição', '45.997.418/0001-53', dono);
  INSERT INTO public.companies(id, nome_crm, razao_social, cnpj, user_id) VALUES
    (f1, 'Alfa Prova - Pato Branco/PR', 'ALFA PROVA LTDA', '19131243000197', dono), (f2, 'Alfa Prova - Curitiba/PR', 'ALFA PROVA LTDA', '19131243000197', dono);
  ALTER TABLE public.companies ENABLE TRIGGER trg_companies_cnpj_unico;
  INSERT INTO public.companies(id, nome_crm, cnpj, user_id) VALUES (e, 'Padaria da Prova', '11444777000161', dono), (s, 'Padaria da Prova', NULL, dono);
  INSERT INTO public.company_addresses(company_id, cidade, estado, is_primary) VALUES (e, 'Marília', 'SP', true), (s, 'Marilia', 'SP', true);
  INSERT INTO public.contacts(id, user_id, first_name, company_id) VALUES (cont, dono, 'Prova Junção', b);
  INSERT INTO public.company_phones(company_id, numero) VALUES (b, '1433330001');

  -- 1. trava, por usuário que não enxerga a dona do CNPJ
  PERFORM set_config('request.jwt.claim.sub', outro::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', outro, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  barrado := false;
  BEGIN
    INSERT INTO public.companies(nome_crm, cnpj, user_id) VALUES ('Cópia', '11.222.333/0001-81', outro);
  EXCEPTION WHEN unique_violation THEN barrado := true; txt := SQLERRM;
  END;
  IF NOT barrado OR txt LIKE '%Mercado%' THEN RAISE EXCEPTION 'trava não recusou, ou contou de quem é (%)', txt; END IF;
  barrado := false;
  BEGIN PERFORM public.empresa_juntar_duplicada(a, b, 'tentativa'); EXCEPTION WHEN insufficient_privilege THEN barrado := true; END;
  IF NOT barrado THEN RAISE EXCEPTION 'usuário comum chamou a junção'; END IF;
  EXECUTE 'RESET ROLE';
  UPDATE public.companies SET notes = 'editável', cnpj = '11222333000181' WHERE id = a;
  barrado := false;
  BEGIN UPDATE public.companies SET cnpj = '11444777000161' WHERE id = a; EXCEPTION WHEN unique_violation THEN barrado := true; END;
  IF NOT barrado THEN RAISE EXCEPTION 'troca para CNPJ de outra empresa foi aceita'; END IF;

  -- 2. classificação e fila
  SELECT p.classe || '/' || p.motivo_codigo INTO txt FROM public.cnpj_repetido_pares() p WHERE p.cnpj = '11222333000181';
  IF txt <> 'duvidoso/nomes_diferentes' THEN RAISE EXCEPTION 'classe errada: %', txt; END IF;
  SELECT p.classe INTO txt FROM public.cnpj_repetido_pares() p WHERE p.cnpj = '45997418000153';
  IF txt <> 'claro' THEN RAISE EXCEPTION 'nome igual deveria ser claro: %', txt; END IF;
  SELECT p.classe INTO txt FROM public.cnpj_repetido_pares() p WHERE p.cnpj = '19131243000197';
  IF txt <> 'duvidoso' THEN RAISE EXCEPTION 'filiais de cidades diferentes viraram caso claro'; END IF;
  PERFORM public.cnpj_repetido_enfileirar();
  IF public.cnpj_repetido_enfileirar() <> 0 THEN RAISE EXCEPTION 'enfileirar duas vezes duplicou'; END IF;
  PERFORM 1 FROM public.cnpj_repetido_juntar_claros(100);
  IF (SELECT count(*) FROM public.companies WHERE id IN (a, b, c, d) AND deleted_at IS NULL) <> 4 THEN RAISE EXCEPTION 'simulação juntou empresa'; END IF;
  PERFORM 1 FROM public.cnpj_repetido_juntar_claros(100, false);
  IF (SELECT count(*) FROM public.companies WHERE id IN (c, d) AND deleted_at IS NULL) <> 1
     OR (SELECT count(*) FROM public.companies WHERE id IN (a, b) AND deleted_at IS NULL) <> 2 THEN
    RAISE EXCEPTION 'juntou o duvidoso ou não juntou o claro';
  END IF;

  -- 3. gestor aprova: junta na mesma transação
  SELECT f.id INTO caso FROM public.fila_revisao f WHERE f.tipo = 'cnpj_repetido' AND f.chave_origem LIKE '11222333000181:%';
  PERFORM set_config('request.jwt.claim.sub', gestor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', gestor, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  res := public.revisao_decidir(caso, 'aprovada', NULL);
  EXECUTE 'RESET ROLE';
  IF res->>'status' <> 'success' THEN RAISE EXCEPTION 'gestor não aprovou: %', res; END IF;
  SELECT x.id INTO fus FROM public.empresa_fusoes x WHERE x.caso_revisao_id = caso;
  IF fus IS NULL OR (SELECT count(*) FROM public.companies WHERE id IN (a, b) AND deleted_at IS NULL) <> 1 THEN RAISE EXCEPTION 'aprovar não juntou'; END IF;
  -- fica b (tem contato): recebe o id do Bitrix, mantém a razão social e guarda a ligação
  IF NOT EXISTS (SELECT 1 FROM public.companies WHERE id = b AND deleted_at IS NULL AND bitrix_company_id = 990000001 AND razao_social = 'COMERCIAL EXEMPLO LTDA' AND notes = 'editável')
     OR (SELECT merge_notes->>'merged_into' FROM public.companies WHERE id = a) <> b::text
     OR (SELECT retrato_arquivada->>'nome_crm' FROM public.empresa_fusoes WHERE id = fus) <> 'Mercado da Prova' THEN
    RAISE EXCEPTION 'junção perdeu dado: %', (SELECT to_jsonb(x) - 'retrato_arquivada' - 'retrato_fica' FROM public.empresa_fusoes x WHERE x.id = fus);
  END IF;
  PERFORM public.empresa_fusao_desfazer(fus);
  IF NOT EXISTS (SELECT 1 FROM public.companies WHERE id = a AND deleted_at IS NULL AND bitrix_company_id = 990000001 AND merge_notes IS NULL)
     OR EXISTS (SELECT 1 FROM public.companies WHERE id = b AND (bitrix_company_id IS NOT NULL OR notes IS NOT NULL)) THEN
    RAISE EXCEPTION 'desfazer não voltou ao que era';
  END IF;

  -- mover filhos: agora fica a, e o contato e o telefone de b mudam de lugar e voltam
  res := public.empresa_juntar_duplicada(a, b, 'prova de mover');
  IF (SELECT company_id FROM public.contacts WHERE id = cont) <> a
     OR NOT EXISTS (SELECT 1 FROM public.company_phones WHERE company_id = a AND numero = '1433330001')
     OR (SELECT razao_social FROM public.companies WHERE id = a) <> 'COMERCIAL EXEMPLO LTDA' THEN
    RAISE EXCEPTION 'contato, telefone ou razão social da Receita não foram para a que fica: %', res;
  END IF;
  PERFORM public.empresa_fusao_desfazer((res->>'fusao_id')::uuid);
  IF (SELECT company_id FROM public.contacts WHERE id = cont) <> b OR (SELECT razao_social FROM public.companies WHERE id = a) <> 'MERCADO DA PROVA' THEN
    RAISE EXCEPTION 'desfazer não devolveu o contato ou a razão social';
  END IF;

  -- 4. CNPJ diferente
  barrado := false;
  BEGIN PERFORM public.empresa_juntar_duplicada(a, e, 'errado'); EXCEPTION WHEN check_violation THEN barrado := true; END;
  IF NOT barrado THEN RAISE EXCEPTION 'juntou CNPJs diferentes'; END IF;

  -- sem CNPJ: classe, fila por nome e cidade, e recusa com motivo não junta
  IF (SELECT v.classe FROM public.vw_empresas_sem_cnpj v WHERE v.company_id = s) <> 'mesmo_nome_com_cnpj' THEN RAISE EXCEPTION 'classe da sem CNPJ errada'; END IF;
  PERFORM public.empresas_sem_cnpj_enfileirar();
  SELECT f.id INTO caso2 FROM public.fila_revisao f WHERE f.tipo = 'empresa_sem_cnpj_repetida' AND f.payload->'referencias'->>'arquiva_id' = s::text;
  IF caso2 IS NULL THEN RAISE EXCEPTION 'sem CNPJ com mesmo nome e cidade não entrou na fila'; END IF;
  EXECUTE 'SET LOCAL ROLE authenticated';
  res := public.revisao_decidir(caso2, 'recusada', 'São filiais diferentes');
  EXECUTE 'RESET ROLE';
  IF res->>'status' <> 'success' OR (SELECT deleted_at FROM public.companies WHERE id = s) IS NOT NULL THEN RAISE EXCEPTION 'recusar juntou ou falhou: %', res; END IF;
  SELECT count(*) INTO n FROM public.empresas_cnpj_resumo() WHERE grupo = 'cnpj_repetido' AND total >= 2;
  IF n <> 1 THEN RAISE EXCEPTION 'resumo não contou os repetidos'; END IF;
END;
$cnpj$;
SELECT 'cnpj_unico_e_juncao: OK' AS result;
ROLLBACK;
