-- Testes RLS — fator_x_resumo_institucional() (20261224190000), RPC pública do Fator X.
-- Garante que a chave anon recebe só totais e as 18 chaves fixas de config_regras_negocio,
-- que nenhuma chave fora da lista branca sai e que anon continua sem ler as tabelas de origem.
-- Roda em transação revertida: SET LOCAL ROLE só vale dentro de transação.

BEGIN;

-- Uma chave fora da lista, a chave sensível de signup e uma chave da lista: a primeira e a
-- segunda não podem sair; a terceira prova que a lista branca devolve o que deve.
INSERT INTO public.config_regras_negocio (chave, valor, descricao)
VALUES ('X_TESTE_FORA_DA_LISTA', '42', 'Fixture: chave fora da lista branca do Fator X')
ON CONFLICT (chave) DO NOTHING;
INSERT INTO public.config_regras_negocio (chave, valor, descricao)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'rls.example.invalid', 'Fixture: chave sensível')
ON CONFLICT (chave) DO NOTHING;
INSERT INTO public.config_regras_negocio (chave, valor, descricao)
VALUES ('PESO_SCORE_RAPIDEZ', '15', 'Fixture: chave da lista branca')
ON CONFLICT (chave) DO NOTHING;

\echo 'TEST: função é SECURITY DEFINER, única e com search_path vazio'
DO $$
DECLARE
  n int;
BEGIN
  SELECT count(*) INTO n
  FROM pg_proc p
  WHERE p.pronamespace = 'public'::regnamespace
    AND p.proname = 'fator_x_resumo_institucional'
    AND p.prosecdef
    AND pg_get_function_identity_arguments(p.oid) = ''
    AND EXISTS (SELECT 1 FROM unnest(p.proconfig) c WHERE c IN ('search_path=""', 'search_path='));
  IF n <> 1 THEN
    RAISE EXCEPTION '❌ FALHA: esperava 1 fator_x_resumo_institucional() DEFINER com search_path vazio, achou %', n;
  END IF;
  IF (SELECT count(*) FROM pg_proc
      WHERE pronamespace = 'public'::regnamespace AND proname = 'fator_x_resumo_institucional') <> 1 THEN
    RAISE EXCEPTION '❌ FALHA: fator_x_resumo_institucional tem sobrecarga';
  END IF;
  RAISE NOTICE '✅ OK: DEFINER único com search_path vazio';
END $$;

SET LOCAL ROLE anon;

\echo 'TEST: anon recebe só os totais e as chaves da lista branca'
DO $$
DECLARE
  r jsonb := public.fator_x_resumo_institucional();
  k text;
  fora text;
  lista text[] := ARRAY[
    'DIAS_PARA_INATIVACAO','DIAS_ALERTA_INATIVACAO','DIAS_ALERTA_CRITICO',
    'PESO_SCORE_QUALIDADE','PESO_SCORE_PRECO','PESO_SCORE_PRAZO','PESO_SCORE_ENTREGA',
    'PESO_SCORE_RAPIDEZ','PESO_SCORE_FLEXIBILIDADE','FORNECEDOR_NOTA_BLOQUEIO_ABAIXO',
    'HOMOLOGACAO_VALIDADE_DIAS','SUPPLIER_SCORE_ALERTA_BAIXO','SUPPLIER_SCORE_DESTAQUE',
    'CARRIER_PESO_PONTUALIDADE','CARRIER_PESO_CONSERVACAO','CARRIER_PESO_PRECO_FRETE',
    'CARRIER_PESO_COBERTURA','CARRIER_PESO_RASTREAMENTO'];
BEGIN
  IF (SELECT array_agg(x ORDER BY x) FROM jsonb_object_keys(r) x)
     IS DISTINCT FROM ARRAY['clientes_ativos','fornecedores_ativos','medido_em','regras',
                            'transportadoras_ativas','versao']::text[] THEN
    RAISE EXCEPTION '❌ FALHA: chaves de topo fora do contrato: %', (SELECT array_agg(x) FROM jsonb_object_keys(r) x);
  END IF;
  IF r->'versao' IS DISTINCT FROM '1'::jsonb THEN
    RAISE EXCEPTION '❌ FALHA: versao esperada 1, veio %', r->'versao';
  END IF;
  FOREACH k IN ARRAY ARRAY['clientes_ativos','fornecedores_ativos','transportadoras_ativas'] LOOP
    IF jsonb_typeof(r->k) <> 'number' OR (r->>k)::numeric < 0 OR (r->>k)::numeric <> trunc((r->>k)::numeric) THEN
      RAISE EXCEPTION '❌ FALHA: % não é inteiro >= 0: %', k, r->k;
    END IF;
  END LOOP;
  IF jsonb_typeof(r->'regras') <> 'object' THEN
    RAISE EXCEPTION '❌ FALHA: regras não é objeto: %', r->'regras';
  END IF;
  SELECT string_agg(x, ', ') INTO fora FROM jsonb_object_keys(r->'regras') x WHERE x <> ALL (lista);
  IF fora IS NOT NULL THEN
    RAISE EXCEPTION '❌ FALHA: regras fora da lista branca: %', fora;
  END IF;
  IF (r->'regras') ? 'X_TESTE_FORA_DA_LISTA' OR (r->'regras') ? 'DOMINIOS_SIGNUP_PERMITIDOS' THEN
    RAISE EXCEPTION '❌ FALHA: chave fora da lista vazou';
  END IF;
  IF NOT (r->'regras') ? 'PESO_SCORE_RAPIDEZ'
     OR NOT (r->'regras'->'PESO_SCORE_RAPIDEZ') ?& ARRAY['valor','descricao'] THEN
    RAISE EXCEPTION '❌ FALHA: chave da lista branca ausente ou sem valor/descricao: %', r->'regras';
  END IF;
  RAISE NOTICE '✅ OK: anon recebe só totais e as chaves da lista branca';
END $$;

\echo 'TEST: anon continua sem ler companies, customers e config_regras_negocio'
DO $$
DECLARE
  t text;
  cnt int;
BEGIN
  FOREACH t IN ARRAY ARRAY['companies', 'customers', 'config_regras_negocio'] LOOP
    BEGIN
      EXECUTE format('SELECT count(*) FROM public.%I', t) INTO cnt;
      IF cnt > 0 THEN
        RAISE EXCEPTION '❌ FALHA: anon conseguiu ler % linhas de %', cnt, t;
      END IF;
    EXCEPTION WHEN insufficient_privilege THEN
      NULL;
    END;
  END LOOP;
  RAISE NOTICE '✅ OK: anon não lê as tabelas de origem';
END $$;

RESET ROLE;
SET LOCAL ROLE authenticated;

\echo 'TEST: authenticated também executa'
DO $$
BEGIN
  IF public.fator_x_resumo_institucional()->'versao' IS DISTINCT FROM '1'::jsonb THEN
    RAISE EXCEPTION '❌ FALHA: authenticated não recebeu a versao 1';
  END IF;
  RAISE NOTICE '✅ OK: authenticated executa';
END $$;

RESET ROLE;

ROLLBACK;
