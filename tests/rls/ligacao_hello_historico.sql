-- Ligação do Hello no histórico (migration 20261221171500):
--   1. recebida e atendida de telefone conhecido entra no histórico do contato, sem tarefa;
--   2. perdida de telefone conhecido entra no histórico e abre UMA tarefa "Retornar ligação";
--   3. reentrega da mesma ligação não duplica;
--   4. telefone da empresa: liga à empresa, sem escolher contato por palpite;
--   5. telefone desconhecido: cadastro pendente + histórico; perdida também abre o retorno;
--   6. telefone em contatos de empresas diferentes não é atribuído a nenhum deles;
--   7. deep link do Singu vale mais que o telefone; ramal/190 não vira registro;
--   8. evento com erro fica pendente e o reprocessamento resolve; app não executa a função.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'hello.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'hello.example.invalid'),
      updated_at = now();

CREATE FUNCTION pg_temp.ligacao(p_tel text, p_status text, p_direcao text, p_ligacao uuid,
  p_ids jsonb DEFAULT '{}', p_origem text DEFAULT 'hello') RETURNS uuid LANGUAGE sql AS $$
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ocorrido_em, ids, dados)
  VALUES (gen_random_uuid(), 'ligacao.registrada', 'hello', now(),
    jsonb_build_object('hello_call_session_id', p_ligacao) || p_ids,
    jsonb_build_object('telefone', p_tel, 'origem_sistema', p_origem, 'status', p_status, 'direcao', p_direcao,
      'duracao_segundos', 42, 'agente', 'Atendente Prova', 'iniciada_em', '2026-12-21T13:00:00Z'))
  RETURNING evento_id;
$$;

DO $hello$
DECLARE
  dono uuid := gen_random_uuid();
  emp_a uuid; emp_b uuid; c_a uuid; c_b uuid; c_dup1 uuid; c_dup2 uuid;
  l1 uuid := gen_random_uuid(); l2 uuid := gen_random_uuid(); l3 uuid := gen_random_uuid();
  l4 uuid := gen_random_uuid(); l5 uuid := gen_random_uuid(); l6 uuid := gen_random_uuid();
  l7 uuid := gen_random_uuid(); l8 uuid := gen_random_uuid(); l9 uuid := gen_random_uuid();
  ev uuid; n integer; i record;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data)
  VALUES (dono, dono || '@hello.example.invalid', '{"first_name":"Prova","last_name":"Dono"}');
  INSERT INTO public.profiles(id, email, is_active)
  SELECT u.id, u.email, true FROM auth.users u WHERE u.id = dono
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.companies(nome_crm) VALUES ('Prova Hello A') RETURNING id INTO emp_a;
  INSERT INTO public.companies(nome_crm) VALUES ('Prova Hello B') RETURNING id INTO emp_b;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (dono, emp_a, 'Ana', 'Hello') RETURNING id INTO c_a;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (dono, emp_b, 'Bia', 'Hello') RETURNING id INTO c_b;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (dono, emp_a, 'Dup', 'Um') RETURNING id INTO c_dup1;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name) VALUES (dono, emp_b, 'Dup', 'Dois') RETURNING id INTO c_dup2;
  -- DDD 20 não existe: não colide com cadastro real quando a matriz roda em banco com dados
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES
    (c_a, '2091110001', '2091110001'), (c_b, '2091110002', '2091110002'),
    (c_dup1, '2091110003', '2091110003'), (c_dup2, '2091110003', '2091110003');
  INSERT INTO public.company_phones(company_id, numero, numero_normalizado) VALUES (emp_b, '2031110004', '2031110004');

  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claim.role', 'service_role', true);
  PERFORM set_config('request.jwt.claims', '{"role":"service_role"}', true);

  -- 1. atendida (chega com 55)
  ev := pg_temp.ligacao('552091110001', 'completed', 'inbound', l1);
  SELECT * INTO i FROM public.interactions WHERE source_system = 'hello' AND external_id = l1::text;
  IF NOT FOUND OR i.contact_id <> c_a OR i.company_id <> emp_a OR i.type <> 'call' OR i.channel <> 'telefone'
     OR i.direction <> 'inbound' OR i.duracao_segundos <> 42 OR i.data_interacao <> '2026-12-21T13:00:00Z'::timestamptz THEN
    RAISE EXCEPTION 'ligação atendida não entrou no histórico do contato';
  END IF;
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev) IS NULL THEN
    RAISE EXCEPTION 'ligação gravada ficou sem processado_em';
  END IF;
  IF EXISTS (SELECT 1 FROM public.tasks WHERE contact_id = c_a) THEN
    RAISE EXCEPTION 'ligação atendida abriu tarefa de retorno';
  END IF;

  -- 2. perdida, duas vezes: duas linhas no histórico, uma tarefa. A primeira chega com 0 na frente e nono dígito a mais.
  PERFORM pg_temp.ligacao('020991110001', 'missed', 'inbound', l2);
  PERFORM pg_temp.ligacao('2091110001', 'abandoned', 'inbound', l3);
  SELECT count(*) INTO n FROM public.interactions
   WHERE contact_id = c_a AND source_system = 'hello' AND title = 'Ligação recebida não atendida';
  IF n <> 2 THEN RAISE EXCEPTION 'perdidas no histórico: esperado 2, veio %', n; END IF;
  SELECT count(*) INTO n FROM public.tasks
   WHERE contact_id = c_a AND user_id = dono AND task_type = 'call' AND status = 'pending' AND priority = 'high'
     AND title LIKE 'Retornar ligação%';
  IF n <> 1 THEN RAISE EXCEPTION 'tarefa de retorno: esperado 1, veio %', n; END IF;

  -- 3. reentrega (evento novo, mesma ligação)
  PERFORM pg_temp.ligacao('2091110001', 'missed', 'inbound', l2);
  SELECT count(*) INTO n FROM public.interactions WHERE source_system = 'hello' AND external_id = l2::text;
  IF n <> 1 THEN RAISE EXCEPTION 'reentrega duplicou a ligação'; END IF;

  -- 4. telefone da empresa
  PERFORM pg_temp.ligacao('2031110004', 'missed', 'inbound', l4);
  IF NOT EXISTS (SELECT 1 FROM public.interactions WHERE external_id = l4::text AND source_system = 'hello'
        AND company_id = emp_b AND contact_id IS NULL)
     OR NOT EXISTS (SELECT 1 FROM public.tasks WHERE company_id = emp_b AND contact_id IS NULL AND title LIKE 'Retornar ligação%') THEN
    RAISE EXCEPTION 'telefone da empresa não ficou na empresa';
  END IF;

  -- 5. desconhecido: feito por nós não abre tarefa; perdida do mesmo número reaproveita o cadastro
  PERFORM pg_temp.ligacao('2091110005', 'completed', 'outbound', l5);
  PERFORM pg_temp.ligacao('2091110005', 'missed', 'inbound', l6);
  SELECT count(DISTINCT x.contact_id) INTO n FROM public.interactions x
    JOIN public.contacts c ON c.id = x.contact_id AND c.tags @> ARRAY['cadastro_pendente']
   WHERE x.source_system = 'hello' AND x.external_id IN (l5::text, l6::text);
  IF n <> 1 OR (SELECT count(*) FROM public.interactions WHERE source_system = 'hello' AND external_id IN (l5::text, l6::text)) <> 2 THEN
    RAISE EXCEPTION 'número desconhecido não virou um único cadastro pendente (%)',
      (SELECT string_agg(DISTINCT error_message, '; ') FROM public.integration_logs WHERE action = 'evento_inbox:ligacao.registrada');
  END IF;
  SELECT count(*) INTO n FROM public.tasks t JOIN public.interactions x ON x.contact_id = t.contact_id
   WHERE x.external_id = l6::text AND t.title LIKE 'Retornar ligação%';
  IF n <> 1 THEN RAISE EXCEPTION 'perdida de número novo: esperado 1 retorno, veio %', n; END IF;

  -- 6. mesmo número em contatos de empresas diferentes
  PERFORM pg_temp.ligacao('2091110003', 'completed', 'inbound', l7);
  SELECT * INTO i FROM public.interactions WHERE external_id = l7::text AND source_system = 'hello';
  IF i.contact_id IN (c_dup1, c_dup2) OR (i.metadata->>'ambiguous_phone') IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'telefone ambíguo foi atribuído por palpite';
  END IF;

  -- 7. deep link aberto na ficha da Bia; e ramal
  PERFORM pg_temp.ligacao('2091110001', 'completed', 'outbound', l8, jsonb_build_object('origem_registro_id', c_b), 'singu');
  IF NOT EXISTS (SELECT 1 FROM public.interactions WHERE external_id = l8::text AND contact_id = c_b) THEN
    RAISE EXCEPTION 'o contato do deep link do Singu foi ignorado';
  END IF;
  ev := pg_temp.ligacao('2001', 'completed', 'outbound', gen_random_uuid());
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev) IS NULL THEN
    RAISE EXCEPTION 'ramal ficou pendente';
  END IF;

  -- 8. status fora do contrato: pendente com log; corrigido, o reprocessamento grava
  ev := pg_temp.ligacao('2091110002', 'active', 'inbound', l9);
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev) IS NOT NULL
     OR NOT EXISTS (SELECT 1 FROM public.integration_logs WHERE action = 'evento_inbox:ligacao.registrada'
        AND error_message = 'STATUS_INVALIDO' AND request_data->>'evento_id' = ev::text) THEN
    RAISE EXCEPTION 'evento inválido não ficou pendente com log';
  END IF;
  UPDATE public.evento_inbox SET dados = dados || '{"status":"completed"}' WHERE evento_id = ev;
  PERFORM 1 FROM public.fn_evento_inbox_reprocessar(200);
  IF NOT EXISTS (SELECT 1 FROM public.interactions WHERE external_id = l9::text AND contact_id = c_b) THEN
    RAISE EXCEPTION 'reprocessamento não gravou a ligação';
  END IF;

  IF has_function_privilege('authenticated', 'public.fn_evento_inbox_aplicar_ligacao(public.evento_inbox)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.fn_evento_inbox_aplicar_ligacao(public.evento_inbox)', 'EXECUTE') THEN
    RAISE EXCEPTION 'app executa fn_evento_inbox_aplicar_ligacao';
  END IF;
END;
$hello$;
SELECT 'ligacao_hello_historico: OK' AS result;
ROLLBACK;
