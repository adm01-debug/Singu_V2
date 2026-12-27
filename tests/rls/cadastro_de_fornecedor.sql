-- Cadastro de fornecedor avisado a quem paga (migration 20270101090000):
--   1. sem destino que assine o tipo, nada sai nem se acumula;  2. a carga manda quem já é, e repetir não reenvia;
--   3. sai ao virar, mudar o que interessa, ser suspenso, arquivado, juntado ou deixar de ser; o resto não sai;
--   4. só o necessário para pagar;  5. cliente que não é fornecedor nunca sai; ninguém chama pela API.
BEGIN;
CREATE FUNCTION pg_temp.ultimo(p_id uuid) RETURNS jsonb LANGUAGE sql AS $$
  SELECT o.dados FROM public.outbox o WHERE o.tipo = 'fornecedor.cadastro.alterado' AND o.ids->>'singu_empresa_id' = p_id::text ORDER BY (o.dados->>'versao_registro')::int DESC LIMIT 1
$$;
CREATE FUNCTION pg_temp.quantos(p_id uuid) RETURNS bigint LANGUAGE sql AS $$
  SELECT count(*) FROM public.outbox o WHERE o.tipo = 'fornecedor.cadastro.alterado' AND o.ids->>'singu_empresa_id' = p_id::text
$$;
DO $forn$
DECLARE
  velho uuid; f uuid; cli uuid; p uuid; a uuid; b uuid; r jsonb; n bigint; papel text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', '', true), set_config('request.jwt.claims', '{"role":"service_role"}', true);
  UPDATE public.evento_destinos SET ativo = false WHERE '*' = ANY (tipos) OR 'fornecedor.cadastro.alterado' = ANY (tipos);
  -- 1. sem destino
  INSERT INTO public.companies(nome_crm, cnpj, is_supplier) VALUES ('Prova Forn Antigo', '11.222.333/0001-81', true) RETURNING id INTO velho;
  r := public.fornecedores_publicar_cadastro(10, false);
  IF (r->>'publicados')::int <> 0 OR EXISTS (SELECT 1 FROM public.evento_publicacao_falha WHERE tipo = 'fornecedor.cadastro.alterado')
     OR EXISTS (SELECT 1 FROM public.fornecedor_cadastro_publicado WHERE company_id = velho) THEN RAISE EXCEPTION 'saiu sem destino: %', r; END IF;

  -- 2. carga
  INSERT INTO public.evento_destinos(nome, url, tipos, segredo_env) VALUES ('prova.pagador', 'https://exemplo.invalid', ARRAY['fornecedor.cadastro.alterado'], 'PROMO_EVENTOS_PROVA');
  r := public.fornecedores_publicar_cadastro();
  IF (r->>'simulacao')::boolean IS NOT TRUE OR (r->>'nunca_publicados')::int < 1 OR pg_temp.quantos(velho) <> 0 THEN RAISE EXCEPTION 'simulação publicou: %', r; END IF;
  PERFORM public.fornecedores_publicar_cadastro(100000, false);
  SELECT count(*) INTO n FROM public.outbox WHERE tipo = 'fornecedor.cadastro.alterado';
  r := public.fornecedores_publicar_cadastro(100000, false);
  IF (r->>'publicados')::int <> 0 OR (r->>'nunca_publicados')::int <> 0 OR (SELECT count(*) FROM public.outbox WHERE tipo = 'fornecedor.cadastro.alterado') <> n THEN RAISE EXCEPTION 'carga repetida reenviou: %', r; END IF;
  IF pg_temp.ultimo(velho) - ARRAY['alterado_em'] IS DISTINCT FROM '{"nome":"Prova Forn Antigo","cnpj":"11222333000181","papeis":["fornecedor"],"situacao":"ativo","versao_registro":1}'::jsonb THEN RAISE EXCEPTION 'conteúdo da carga: %', pg_temp.ultimo(velho); END IF;

  -- 3. vira, muda, é suspenso, deixa de ser e volta
  INSERT INTO public.companies(nome_crm, is_customer) VALUES ('Prova Forn Vira', true) RETURNING id INTO f;
  IF pg_temp.quantos(f) <> 0 THEN RAISE EXCEPTION 'cliente saiu como fornecedor'; END IF;
  UPDATE public.companies SET is_supplier = true WHERE id = f;
  IF pg_temp.ultimo(f)->>'situacao' IS DISTINCT FROM 'ativo' OR pg_temp.ultimo(f) ? 'cnpj' THEN RAISE EXCEPTION 'virou fornecedor: %', pg_temp.ultimo(f); END IF;
  n := pg_temp.quantos(f);
  UPDATE public.companies SET ramo_atividade = 'Gráfica', website = 'https://exemplo.invalid', user_id = NULL WHERE id = f;
  UPDATE public.companies SET cnpj = '123.456.789-09' WHERE id = f;  -- CPF digitado no campo errado
  IF pg_temp.quantos(f) <> n OR pg_temp.ultimo(f) ? 'cnpj' THEN RAISE EXCEPTION 'saiu por mudança que não interessa a quem paga, ou levou CPF'; END IF;
  UPDATE public.companies SET razao_social = 'Prova Forn Vira Ltda', cnpj = '11.444.777/0001-61' WHERE id = f;
  IF pg_temp.quantos(f) <> n + 1 OR pg_temp.ultimo(f)->>'cnpj' <> '11444777000161' OR pg_temp.ultimo(f)->>'razao_social' <> 'Prova Forn Vira Ltda' THEN RAISE EXCEPTION 'mudança de CNPJ'; END IF;
  UPDATE public.companies SET status = 'suspenso' WHERE id = f;
  IF pg_temp.ultimo(f)->>'situacao' <> 'suspenso' THEN RAISE EXCEPTION 'suspenso'; END IF;
  UPDATE public.companies SET status = 'ativo', is_supplier = false WHERE id = f;
  IF pg_temp.ultimo(f)->>'situacao' <> 'deixou_de_ser_fornecedor' OR pg_temp.ultimo(f)->'papeis' <> '[]' THEN RAISE EXCEPTION 'deixou de ser: %', pg_temp.ultimo(f); END IF;
  -- volta ao mesmo conteúdo de antes: ainda assim é aviso novo, com versão maior
  n := (pg_temp.ultimo(f)->>'versao_registro')::int;
  UPDATE public.companies SET is_supplier = true WHERE id = f;
  IF (pg_temp.ultimo(f)->>'versao_registro')::int <> n + 1 OR pg_temp.ultimo(f)->>'situacao' <> 'ativo' THEN RAISE EXCEPTION 'voltou a ser: %', pg_temp.ultimo(f); END IF;
  -- prestador e transportadora
  INSERT INTO public.companies(nome_crm) VALUES ('Prova Forn Prestador') RETURNING id INTO p;
  PERFORM public.empresa_papel_definir(p, 'prestador', true);
  IF pg_temp.ultimo(p)->'papeis' <> '["prestador"]' THEN RAISE EXCEPTION 'prestador: %', pg_temp.ultimo(p); END IF;
  PERFORM public.empresa_papel_definir(p, 'transportadora', true);
  IF pg_temp.ultimo(p)->'papeis' <> '["prestador", "transportadora"]' THEN RAISE EXCEPTION 'dois papéis: %', pg_temp.ultimo(p); END IF;
  -- junção: a arquivada diz qual ficou
  INSERT INTO public.companies(nome_crm, is_supplier) VALUES ('Prova Forn Fica', true) RETURNING id INTO a;
  INSERT INTO public.companies(nome_crm, is_supplier) VALUES ('Prova Forn Repetida', true) RETURNING id INTO b;
  PERFORM public.empresa_juntar_duplicada(a, b, 'prova');
  IF pg_temp.ultimo(b)->>'situacao' <> 'arquivado' OR pg_temp.ultimo(b)->>'substituida_por' IS DISTINCT FROM a::text THEN RAISE EXCEPTION 'junção: %', pg_temp.ultimo(b); END IF;
  -- carga em massa não publica linha a linha; a carga seguinte acerta
  PERFORM set_config('app.bulk_import_mode', 'true', true);
  UPDATE public.companies SET nome_crm = 'Prova Forn Fica Nova' WHERE id = a;
  PERFORM set_config('app.bulk_import_mode', 'false', true);
  IF pg_temp.ultimo(a)->>'nome' <> 'Prova Forn Fica' THEN RAISE EXCEPTION 'publicou durante a carga'; END IF;
  PERFORM public.fornecedores_publicar_cadastro(100000, false);
  IF pg_temp.ultimo(a)->>'nome' <> 'Prova Forn Fica Nova' THEN RAISE EXCEPTION 'carga não acertou'; END IF;

  -- 4. só o necessário
  IF EXISTS (SELECT 1 FROM public.outbox o WHERE o.tipo = 'fornecedor.cadastro.alterado'
       AND (o.dados - ARRAY['nome', 'razao_social', 'cnpj', 'papeis', 'situacao', 'substituida_por', 'versao_registro', 'alterado_em'] <> '{}' OR o.ids - ARRAY['singu_empresa_id'] <> '{}'
            OR o.chave_unica <> 'fornecedor:' || (o.ids->>'singu_empresa_id') || ':cadastro:' || (o.dados->>'versao_registro'))) THEN RAISE EXCEPTION 'levou campo a mais'; END IF;
  -- 5. a pessoa que edita a empresa pela tela publica sem poder chamar nem ler nada disso
  FOREACH papel IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_function_privilege(papel, 'public.fornecedores_publicar_cadastro(integer, boolean)', 'EXECUTE') OR has_function_privilege(papel, 'public.fn_fornecedor_publicar_cadastro(uuid)', 'EXECUTE')
       OR has_table_privilege(papel, 'public.fornecedor_cadastro_publicado', 'SELECT') THEN RAISE EXCEPTION '% alcança o aviso', papel; END IF;
  END LOOP;
END $forn$;
SELECT 'cadastro_de_fornecedor: OK' AS result;
ROLLBACK;
