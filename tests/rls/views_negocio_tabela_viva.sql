BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
  ('DOMINIOS_SIGNUP_PERMITIDOS', 'rls.example.invalid', 'Fixture: conta de prova do gate de RLS')
ON CONFLICT (chave) DO UPDATE SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'rls.example.invalid');

-- A trava de user_id (A4-016) exige conta em auth.users: as contas de prova vivem so no banco
-- descartavel do gate, entao a fixture as cria aqui (o cadastro por dominio precisa da liberacao).
INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
  ('00000000-0000-0000-0000-00000000940a', 'pipeline-owner@rls.example.invalid', '{"first_name":"Prova","last_name":"Pipeline"}'),
  ('00000000-0000-0000-0000-00000000940b', 'pipeline-other@rls.example.invalid', '{"first_name":"Prova","last_name":"Outro"}')
ON CONFLICT (id) DO NOTHING;

-- As views do negócio liam `_dormant.deals` (0 linhas, sem escritor) em vez de
-- `public.deals`, onde o aplicativo escreve. Este teste trava três coisas:
--   1. as três views leem a tabela viva e resolvem a etapa pelo nome normalizado;
--   2. a leitura continua por dono (security_invoker sobre a RLS de public.deals);
--   3. o esquema `_dormant` não deixa nenhuma tabela sem RLS e sem policy, e nenhuma
--      tabela do arquivo é lida por anon.

SELECT set_config('rls.vn.owner', :'user_a', true);
SELECT set_config('rls.vn.other', :'user_b', true);

\echo 'TEST: as três views do negócio existem, são security_invoker e não leem _dormant'
DO $$
DECLARE v text; def text; invoker text;
BEGIN
  FOREACH v IN ARRAY ARRAY['vw_deals_full', 'vw_pipeline_stats', 'vw_forecast_mensal'] LOOP
    IF to_regclass('public.' || v) IS NULL THEN
      RAISE EXCEPTION 'view ausente: %', v;
    END IF;
    SELECT option_value INTO invoker
    FROM pg_class c, pg_options_to_table(c.reloptions)
    WHERE c.oid = ('public.' || v)::regclass AND option_name = 'security_invoker';
    IF coalesce(invoker, 'false') <> 'true' THEN
      RAISE EXCEPTION 'view % não é security_invoker (valor: %)', v, coalesce(invoker, '(ausente)');
    END IF;
    def := pg_get_viewdef(('public.' || v)::regclass, true);
    IF def ILIKE '%_dormant.%' THEN
      RAISE EXCEPTION 'view % voltou a ler o esquema arquivado', v;
    END IF;
    IF def NOT ILIKE '%deals%' THEN
      RAISE EXCEPTION 'view % não cita deals', v;
    END IF;
    IF has_table_privilege('anon', ('public.' || v)::regclass, 'SELECT') THEN
      RAISE EXCEPTION 'anon lê a view %', v;
    END IF;
    IF NOT has_table_privilege('authenticated', ('public.' || v)::regclass, 'SELECT') THEN
      RAISE EXCEPTION 'authenticated perdeu SELECT na view %', v;
    END IF;
    -- somente leitura: a edge external-data trata estas views como read-only
    IF has_table_privilege('authenticated', ('public.' || v)::regclass, 'INSERT')
       OR has_table_privilege('authenticated', ('public.' || v)::regclass, 'UPDATE')
       OR has_table_privilege('authenticated', ('public.' || v)::regclass, 'DELETE') THEN
      RAISE EXCEPTION 'view % voltou a dar privilégio de escrita a authenticated', v;
    END IF;
  END LOOP;
END $$;

\echo 'TEST: as duas funções de regra são INVOKER, fechadas para anon e abertas para authenticated'
DO $$
DECLARE f text; oid_f oid;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_etapa_slug(text)', 'fn_negocio_em_jogo(text)'] LOOP
    oid_f := ('public.' || f)::regprocedure;
    IF (SELECT prosecdef FROM pg_proc WHERE oid = oid_f) THEN
      RAISE EXCEPTION '% virou SECURITY DEFINER e teria de entrar na allowlist', f;
    END IF;
    IF NOT (SELECT provolatile = 'i' FROM pg_proc WHERE oid = oid_f) THEN
      RAISE EXCEPTION '% deixou de ser IMMUTABLE e não serve mais para casar em JOIN', f;
    END IF;
    IF has_function_privilege('anon', oid_f, 'EXECUTE') THEN
      RAISE EXCEPTION 'anon executa %', f;
    END IF;
    IF NOT has_function_privilege('authenticated', oid_f, 'EXECUTE') THEN
      RAISE EXCEPTION 'authenticated não executa %, então as views falham', f;
    END IF;
  END LOOP;
END $$;

\echo 'TEST: fn_etapa_slug dobra acento, caixa e separador'
DO $$
BEGIN
  IF public.fn_etapa_slug('Negociação') <> 'negociacao'
     OR public.fn_etapa_slug('Qualificação') <> 'qualificacao'
     OR public.fn_etapa_slug('Primeiro Contato') <> 'primeiro_contato'
     OR public.fn_etapa_slug('primeiro-contato') <> 'primeiro_contato'
     OR public.fn_etapa_slug('  FECHAMENTO  ') <> 'fechamento' THEN
    RAISE EXCEPTION 'fn_etapa_slug não normaliza como esperado';
  END IF;
  IF public.fn_etapa_slug(NULL) IS NOT NULL
     OR public.fn_etapa_slug('') IS NOT NULL
     OR public.fn_etapa_slug('---') IS NOT NULL THEN
    RAISE EXCEPTION 'fn_etapa_slug deveria devolver NULL para entrada vazia';
  END IF;
END $$;

\echo 'TEST: fn_negocio_em_jogo cobre o CHECK de public.deals sem sobreposição'
DO $$
DECLARE def text; v text;
BEGIN
  SELECT pg_get_constraintdef(con.oid) INTO def
  FROM pg_constraint con
  JOIN pg_class c ON c.oid = con.conrelid
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relname = 'deals' AND con.conname = 'deals_status_check';
  IF def IS NULL THEN
  RAISE EXCEPTION 'deals_status_check desapareceu — a regra de status perdeu a referência';
  END IF;
  FOREACH v IN ARRAY ARRAY['aberto', 'negociando', 'proposta'] LOOP
    IF position('''' || v || '''' IN def) = 0 THEN
      RAISE EXCEPTION 'status em jogo % saiu do CHECK: %', v, def;
    END IF;
    IF NOT public.fn_negocio_em_jogo(v) THEN
      RAISE EXCEPTION 'fn_negocio_em_jogo recusou %, que está em jogo', v;
    END IF;
  END LOOP;
  FOREACH v IN ARRAY ARRAY['ganho', 'perdido', 'arquivado', 'suspenso', 'cancelado'] LOOP
    IF public.fn_negocio_em_jogo(v) THEN
      RAISE EXCEPTION 'fn_negocio_em_jogo aceitou % como em jogo', v;
    END IF;
  END LOOP;
  IF public.fn_negocio_em_jogo(NULL) THEN
    RAISE EXCEPTION 'NULL não pode contar como em jogo';
  END IF;
END $$;

\echo 'TEST: vw_deals_full devolve o negócio do dono com etapa, pipeline e ponderado resolvidos'
DO $$
DECLARE
  v_owner uuid := current_setting('rls.vn.owner')::uuid;
  v_other uuid := current_setting('rls.vn.other')::uuid;
  v_stage record;
  v_deal uuid;
  v_deal_outro uuid;
  r record;
  v_pipe_com numeric; v_pipe_sem numeric;
  v_pond_com numeric; v_pond_sem numeric;
  v_prev_com numeric; v_prev_sem numeric;
BEGIN
  -- deals.user_id referencia public.profiles(id). As fixtures rodam dentro da
  -- transação revertida, com `authenticated` já exercitando RLS nos testes
  -- anteriores; sem esta garantia o INSERT abaixo reprova por FK.
  RESET ROLE;
  -- profiles.full_name é GENERATED ALWAYS (first_name + last_name) desde a
  -- migration 20261013033427: escrever nele aborta o teste em produção. O nome
  -- não é afirmado em lugar nenhum aqui, então só id, email e is_active entram.
  INSERT INTO public.profiles (id, email, is_active)
  VALUES (v_owner, v_owner::text || '@fixture.local', true),
         (v_other, v_other::text || '@fixture.local', true)
  ON CONFLICT (id) DO NOTHING;

  -- A semeadura (etapa e negócios dos dois donos) roda como dono do banco: a
  -- etapa vem de pipeline_stages, cuja policy exige auth.uid() já resolvido, e
  -- os negócios pertencem a dois usuários diferentes. As asserções de leitura
  -- abaixo voltam para `authenticated` com o JWT do dono, que é onde a RLS
  -- precisa valer — semear sob RLS só testaria a policy de INSERT do deals.
  -- a etapa vem da própria tabela, não de nome fixo: o teste não depende do seed

  -- a etapa vem da própria tabela, não de nome fixo: o teste não depende do seed
  SELECT ps.id, ps.nome, ps.cor, ps.pipeline_id, p.nome AS pipeline_nome
    INTO v_stage
  FROM public.pipeline_stages ps
  JOIN public.pipelines p ON p.id = ps.pipeline_id
  WHERE p.is_active = true AND public.fn_etapa_slug(ps.nome) IS NOT NULL
  ORDER BY ps.ordem
  LIMIT 1;
  IF v_stage.id IS NULL THEN
    RAISE NOTICE 'SKIP: nenhum pipeline ativo com etapa para casar';
    RETURN;
  END IF;

  INSERT INTO public.deals (user_id, titulo, valor, status, probabilidade, pipeline_stage, previsao_fechamento, notas)
  VALUES (v_owner, 'QA view negocio dono', 20000, 'aberto', 40,
          public.fn_etapa_slug(v_stage.nome), CURRENT_DATE + 30, 'QA observacao')
  RETURNING id INTO v_deal;

  INSERT INTO public.deals (user_id, titulo, valor, status, probabilidade, pipeline_stage)
  VALUES (v_other, 'QA view negocio outro', 99000, 'aberto', 90,
          public.fn_etapa_slug(v_stage.nome))
  RETURNING id INTO v_deal_outro;

  PERFORM set_config('request.jwt.claim.sub', v_owner::text, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', v_owner::text, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;

  SELECT * INTO r FROM public.vw_deals_full WHERE id = v_deal;
  IF r.id IS NULL THEN
    RAISE EXCEPTION 'o dono não vê o próprio negócio em vw_deals_full';
  END IF;
  IF r.titulo <> 'QA view negocio dono' THEN
    RAISE EXCEPTION 'titulo errado: %', r.titulo;
  END IF;
  IF r.stage_nome <> v_stage.nome OR r.stage_id <> v_stage.id THEN
    RAISE EXCEPTION 'etapa não casou: % / %', r.stage_nome, v_stage.nome;
  END IF;
  IF r.pipeline_nome <> v_stage.pipeline_nome OR r.pipeline_id <> v_stage.pipeline_id THEN
    RAISE EXCEPTION 'pipeline não casou: %', r.pipeline_nome;
  END IF;
  IF r.valor <> 20000 OR r.valor_final <> 20000 THEN
    RAISE EXCEPTION 'valor errado: % / %', r.valor, r.valor_final;
  END IF;
  IF r.valor_ponderado <> 8000.00 THEN
    RAISE EXCEPTION 'ponderado deveria ser 8000 (20000 x 40%%), veio %', r.valor_ponderado;
  END IF;
  IF r.observacoes <> 'QA observacao' THEN
    RAISE EXCEPTION 'observacoes não vieram de notas: %', r.observacoes;
  END IF;
  IF r.owner_id <> v_owner THEN
    RAISE EXCEPTION 'owner_id não veio de user_id';
  END IF;
  IF r.dias_no_pipeline IS NULL OR r.dias_no_pipeline < 0 THEN
    RAISE EXCEPTION 'dias_no_pipeline inválido: %', r.dias_no_pipeline;
  END IF;
  -- colunas que a tabela viva não tem precisam vir NULL, não inventadas
  IF r.codigo IS NOT NULL OR r.lead_id IS NOT NULL OR r.source_id IS NOT NULL
     OR r.sla_status IS NOT NULL OR r.prioridade IS NOT NULL OR r.tags_array IS NOT NULL
     OR r.deleted_at IS NOT NULL OR r.dias_no_estagio_atual IS NOT NULL THEN
    RAISE EXCEPTION 'coluna ausente na tabela viva veio preenchida';
  END IF;

  -- uma linha de view por negócio: o LATERAL com LIMIT 1 não pode multiplicar
  IF (SELECT count(*) FROM public.vw_deals_full WHERE id = v_deal) <> 1 THEN
    RAISE EXCEPTION 'vw_deals_full multiplicou a linha do negócio';
  END IF;

  -- Medido por delta, não por limiar: o banco pode já ter negócios do mesmo dono.
  -- Pipeline e previsão com o negócio em jogo:
  SELECT coalesce(sum(valor_total), 0), coalesce(sum(valor_ponderado), 0)
    INTO v_pipe_com, v_pond_com
  FROM public.vw_pipeline_stats WHERE stage_id = v_stage.id;
  SELECT coalesce(sum(valor_total), 0) INTO v_prev_com
  FROM public.vw_forecast_mensal WHERE owner_id = v_owner;

  -- o negócio do outro vendedor não pode estar nessas somas
  IF EXISTS (SELECT 1 FROM public.vw_deals_full WHERE id = v_deal_outro) THEN
    RAISE EXCEPTION 'vw_deals_full mostrou o negócio de outro vendedor';
  END IF;

  RESET ROLE;

  -- Tirar o negócio de jogo tem de derrubar a soma em exatamente o valor dele.
  UPDATE public.deals SET status = 'ganho', closed_at = now() WHERE id = v_deal;
  PERFORM set_config('request.jwt.claim.sub', v_owner::text, true);
  SET LOCAL ROLE authenticated;

  SELECT coalesce(sum(valor_total), 0), coalesce(sum(valor_ponderado), 0)
    INTO v_pipe_sem, v_pond_sem
  FROM public.vw_pipeline_stats WHERE stage_id = v_stage.id;
  SELECT coalesce(sum(valor_total), 0) INTO v_prev_sem
  FROM public.vw_forecast_mensal WHERE owner_id = v_owner;

  IF v_pipe_com - v_pipe_sem <> 20000 THEN
    RAISE EXCEPTION 'vw_pipeline_stats: o negócio em jogo valia 20000 na etapa, delta deu %',
      v_pipe_com - v_pipe_sem;
  END IF;
  IF v_pond_com - v_pond_sem <> 8000.00 THEN
    RAISE EXCEPTION 'vw_pipeline_stats: ponderado deveria cair 8000 (20000 x 40%%), caiu %',
      v_pond_com - v_pond_sem;
  END IF;
  IF v_prev_com - v_prev_sem <> 20000 THEN
    RAISE EXCEPTION 'vw_forecast_mensal: a previsão do dono deveria cair 20000, caiu %',
      v_prev_com - v_prev_sem;
  END IF;
  -- vw_deals_full não filtra por status: o ganho continua listado
  IF (SELECT count(*) FROM public.vw_deals_full WHERE id = v_deal) <> 1 THEN
    RAISE EXCEPTION 'negócio ganho saiu de vw_deals_full, que não filtra por status';
  END IF;
  RESET ROLE;
END $$;

\echo 'TEST: o esquema arquivado não deixa tabela sem RLS, sem policy, nem legível por anon'
DO $$
DECLARE pendentes text;
BEGIN
  IF to_regnamespace('_dormant') IS NULL THEN
    RAISE NOTICE 'SKIP: esquema _dormant não existe neste banco';
    RETURN;
  END IF;

  SELECT string_agg(c.relname, ', ' ORDER BY c.relname) INTO pendentes
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '_dormant' AND c.relkind = 'r' AND NOT c.relrowsecurity;
  IF pendentes IS NOT NULL THEN
    RAISE EXCEPTION 'tabelas de _dormant sem RLS: %', pendentes;
  END IF;

  SELECT string_agg(c.relname, ', ' ORDER BY c.relname) INTO pendentes
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '_dormant' AND c.relkind = 'r'
    AND NOT EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid);
  IF pendentes IS NOT NULL THEN
    RAISE EXCEPTION 'tabelas de _dormant com RLS e nenhuma policy declarada: %', pendentes;
  END IF;

  -- o arquivo devolve vazio por policy, não erro: é isso que mantém de pé as views
  -- de public que ainda leem _dormant (notificações e alertas).
  SELECT string_agg(c.relname, ', ' ORDER BY c.relname) INTO pendentes
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '_dormant' AND c.relkind = 'r'
    AND has_table_privilege('anon', c.oid, 'INSERT,UPDATE,DELETE');
  IF pendentes IS NOT NULL THEN
    RAISE EXCEPTION 'anon escreve no arquivo: %', pendentes;
  END IF;
END $$;

\echo 'TEST: service_role continua passando pelo arquivo'
SET LOCAL ROLE service_role;
DO $$
BEGIN
  IF to_regclass('_dormant.deals') IS NOT NULL THEN
    PERFORM count(*) FROM _dormant.deals;
  END IF;
END $$;
RESET ROLE;

ROLLBACK;
