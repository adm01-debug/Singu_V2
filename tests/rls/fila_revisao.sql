BEGIN;
-- Fila de revisão (migration 20261231121500): anon não lê nem executa; usuário sem papel não vê nem
-- decide; gestor/IC/admin veem e decidem; recusa exige motivo; decisão é definitiva; ninguém apaga
-- (DELETE/TRUNCATE recusados até para o dono da tabela); a carga é idempotente por (tipo, chave_origem).
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'revisao.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'revisao.example.invalid'),
      updated_at = now();

SELECT set_config('rls.rev.vend', gen_random_uuid()::text, true);
SELECT set_config('rls.rev.gestor', gen_random_uuid()::text, true);
SELECT set_config('rls.rev.ic', gen_random_uuid()::text, true);
SELECT set_config('rls.rev.tem_ic', 'nao', true);

CREATE TEMP TABLE rev_caso (nome text PRIMARY KEY, id uuid) ON COMMIT DROP;
GRANT SELECT ON rev_caso TO authenticated, anon;

DO $fixture$
DECLARE
  v_vend uuid := current_setting('rls.rev.vend')::uuid;
  v_gestor uuid := current_setting('rls.rev.gestor')::uuid;
  v_ic uuid := current_setting('rls.rev.ic')::uuid;
  n integer;
BEGIN
  INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
    (v_vend, v_vend::text || '@revisao.example.invalid', '{"first_name":"Prova","last_name":"Vendedor"}'),
    (v_gestor, v_gestor::text || '@revisao.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}'),
    (v_ic, v_ic::text || '@revisao.example.invalid', '{"first_name":"Prova","last_name":"IC"}');
  INSERT INTO public.user_roles (user_id, role) VALUES (v_vend, 'salesperson'), (v_gestor, 'manager')
  ON CONFLICT DO NOTHING;
  BEGIN
    EXECUTE 'INSERT INTO public.user_roles (user_id, role) VALUES ($1, ''inteligencia_comercial'')' USING v_ic;
    PERFORM set_config('rls.rev.tem_ic', 'sim', true);
  EXCEPTION WHEN others THEN
    RAISE NOTICE 'papel inteligencia_comercial indisponível nesta transação (%): parte da IC pulada', SQLERRM;
  END;

  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload) VALUES
    ('qa_revisao', 'caso-1', 'teste', '{"titulo":"Caso 1","proposta":{"Empresa":"Acme"},"prova":{"Trecho":"..."}}'),
    ('qa_revisao', 'caso-2', 'teste', '{"titulo":"Caso 2"}'),
    ('qa_revisao_outro', 'caso-1', 'teste', '{"titulo":"Mesma chave em outro tipo"}');
  INSERT INTO rev_caso SELECT chave_origem || '@' || tipo, id FROM public.fila_revisao WHERE tipo LIKE 'qa_revisao%';

  -- idempotência: a mesma (tipo, chave) não entra duas vezes
  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload)
  VALUES ('qa_revisao', 'caso-1', 'teste', '{"titulo":"Duplicado"}')
  ON CONFLICT (tipo, chave_origem) DO NOTHING;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'carga duplicou (tipo, chave_origem)'; END IF;
  BEGIN
    INSERT INTO public.fila_revisao (tipo, chave_origem, origem) VALUES ('Tipo Invalido', 'x', 'teste');
    RAISE EXCEPTION 'aceitou tipo fora do formato snake_case';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END $fixture$;

-- anon: sem leitura e sem RPC
SET LOCAL ROLE anon;
DO $$
BEGIN
  BEGIN
    PERFORM 1 FROM public.fila_revisao;
    RAISE EXCEPTION 'anon leu public.fila_revisao';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM * FROM public.revisao_fila_listar(NULL, NULL, 10, 0);
    RAISE EXCEPTION 'anon executou revisao_fila_listar';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM public.revisao_decidir((SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao'), 'aprovada', NULL);
    RAISE EXCEPTION 'anon executou revisao_decidir';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;
RESET ROLE;

-- usuário sem papel de revisão (vendedor): não vê, não decide, não grava direto
SELECT set_config('request.jwt.claim.sub', current_setting('rls.rev.vend'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.rev.vend'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE r jsonb;
BEGIN
  IF (SELECT count(*) FROM public.fila_revisao WHERE tipo LIKE 'qa_revisao%') <> 0 THEN
    RAISE EXCEPTION 'vendedor sem papel viu casos da fila';
  END IF;
  IF (SELECT count(*) FROM public.revisao_fila_listar(NULL, NULL, 500, 0) WHERE tipo LIKE 'qa_revisao%') <> 0 THEN
    RAISE EXCEPTION 'vendedor sem papel listou casos pela RPC';
  END IF;
  IF EXISTS (SELECT 1 FROM public.revisao_fila_contagem() WHERE tipo LIKE 'qa_revisao%') THEN
    RAISE EXCEPTION 'vendedor sem papel viu a contagem';
  END IF;
  r := public.revisao_decidir((SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao'), 'aprovada', NULL);
  IF r->>'code' IS DISTINCT FROM 'SEM_PERMISSAO' THEN RAISE EXCEPTION 'vendedor decidiu: %', r; END IF;
  BEGIN
    UPDATE public.fila_revisao SET status = 'aprovada' WHERE id = (SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao');
    RAISE EXCEPTION 'vendedor fez UPDATE direto';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    INSERT INTO public.fila_revisao (tipo, chave_origem, origem) VALUES ('qa_revisao', 'intruso', 'teste');
    RAISE EXCEPTION 'vendedor inseriu caso';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    DELETE FROM public.fila_revisao WHERE tipo LIKE 'qa_revisao%';
    RAISE EXCEPTION 'vendedor executou DELETE';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;
RESET ROLE;

-- gestor: vê, recusa sem motivo é barrada, recusa com motivo passa, segunda decisão é barrada
SELECT set_config('request.jwt.claim.sub', current_setting('rls.rev.gestor'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.rev.gestor'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE r jsonb; c record;
BEGIN
  IF (SELECT count(*) FROM public.revisao_fila_listar(NULL, 'pendente', 500, 0) WHERE tipo LIKE 'qa_revisao%') <> 3 THEN
    RAISE EXCEPTION 'gestor não listou os 3 casos pendentes';
  END IF;
  IF (SELECT count(*) FROM public.revisao_fila_listar('qa_revisao', NULL, 500, 0)) <> 2 THEN
    RAISE EXCEPTION 'filtro por tipo não funcionou';
  END IF;
  r := public.revisao_decidir((SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao'), 'recusada', '  ');
  IF r->>'code' IS DISTINCT FROM 'MOTIVO_OBRIGATORIO' THEN RAISE EXCEPTION 'recusa sem motivo passou: %', r; END IF;
  r := public.revisao_decidir((SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao'), 'talvez', NULL);
  IF r->>'code' IS DISTINCT FROM 'DECISAO_INVALIDA' THEN RAISE EXCEPTION 'decisão inválida passou: %', r; END IF;
  r := public.revisao_decidir((SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao'), 'recusada', 'Empresa errada');
  IF r->>'status' IS DISTINCT FROM 'success' THEN RAISE EXCEPTION 'gestor não recusou: %', r; END IF;
  r := public.revisao_decidir((SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao'), 'aprovada', NULL);
  IF r->>'code' IS DISTINCT FROM 'JA_DECIDIDO' THEN RAISE EXCEPTION 'decidiu duas vezes: %', r; END IF;
  SELECT * INTO c FROM public.revisao_fila_contagem() WHERE tipo = 'qa_revisao';
  IF c.pendentes <> 1 OR c.recusadas <> 1 OR c.aprovadas <> 0 THEN
    RAISE EXCEPTION 'contagem errada: % pendentes, % aprovadas, % recusadas', c.pendentes, c.aprovadas, c.recusadas;
  END IF;
  BEGIN
    UPDATE public.fila_revisao SET motivo = 'outro' WHERE id = (SELECT id FROM rev_caso WHERE nome = 'caso-2@qa_revisao');
    RAISE EXCEPTION 'gestor fez UPDATE direto';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;
RESET ROLE;

-- IC (se o papel existir nesta transação): aprova sem motivo
SELECT set_config('request.jwt.claim.sub', current_setting('rls.rev.ic'), true);
SELECT set_config('request.jwt.claims', json_build_object('sub', current_setting('rls.rev.ic'), 'role', 'authenticated', 'aal', 'aal2')::text, true);
SET LOCAL ROLE authenticated;
DO $$
DECLARE r jsonb;
BEGIN
  IF current_setting('rls.rev.tem_ic') <> 'sim' THEN
    RAISE NOTICE 'IC pulada';
    RETURN;
  END IF;
  r := public.revisao_decidir((SELECT id FROM rev_caso WHERE nome = 'caso-2@qa_revisao'), 'aprovada', NULL);
  IF r->>'status' IS DISTINCT FROM 'success' THEN RAISE EXCEPTION 'IC não aprovou: %', r; END IF;
END $$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub', '', true);
SELECT set_config('request.jwt.claims', '', true);

-- dono da tabela (quem roda o teste): decisão registrada, imutável e sem exclusão
DO $$
DECLARE c record;
BEGIN
  SELECT * INTO c FROM public.fila_revisao WHERE id = (SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao');
  IF c.status <> 'recusada' OR c.decidido_por <> current_setting('rls.rev.gestor')::uuid OR c.decidido_em IS NULL
     OR c.motivo <> 'Empresa errada' THEN
    RAISE EXCEPTION 'decisão do gestor não ficou registrada: %', row_to_json(c);
  END IF;
  BEGIN
    UPDATE public.fila_revisao SET status = 'aprovada' WHERE id = c.id;
    RAISE EXCEPTION 'linha decidida mudou';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    UPDATE public.fila_revisao SET payload = '{"titulo":"trocado"}'
     WHERE id = (SELECT id FROM rev_caso WHERE nome = 'caso-1@qa_revisao_outro');
    RAISE EXCEPTION 'payload de caso pendente mudou';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    DELETE FROM public.fila_revisao WHERE id = c.id;
    RAISE EXCEPTION 'DELETE passou';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    TRUNCATE public.fila_revisao;
    RAISE EXCEPTION 'TRUNCATE passou';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;

ROLLBACK;
