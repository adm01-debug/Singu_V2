-- Fator X (Super Cerebro, aba Fatos): totais e regras de negocio SEM expor cadastro.
-- Decisao do dono (24/12/2026): "Contagem no Singu", acesso pela chave anon (que e publica).
-- Chamada server-to-server pela edge datahub-query do Fator X:
--   POST /rest/v1/rpc/fator_x_resumo_institucional (chave anon).
-- Regras de "ativo":
--   clientes_ativos        = regra do card "Clientes ativos" (Clientes 360 / vw_status_clientes
--                            status_calculado='CLIENTE_ATIVO': cliente_ativado AND ja_comprou,
--                            20261207262000:2761) + deleted_at IS NULL em customers e companies.
--   fornecedores_ativos    = companies.is_supplier AND status='ativo' AND deleted_at IS NULL.
--   transportadoras_ativas = companies.is_carrier  AND status='ativo' AND deleted_at IS NULL.
-- Lista branca fixa de 18 chaves: nenhuma outra linha de config_regras_negocio sai
-- (ex.: DOMINIOS_SIGNUP_PERMITIDOS, 20260925102411:13-15). Sem parametros, sem SQL dinamico,
-- sem auth.uid() (tests/rls/security_definer_hardening.sql:38).
BEGIN;

CREATE OR REPLACE FUNCTION public.fator_x_resumo_institucional()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT pg_catalog.jsonb_build_object(
    'versao', 1,
    'clientes_ativos', (
      SELECT pg_catalog.count(*)
      FROM public.customers cu
      JOIN public.companies co ON co.id = cu.company_id
      WHERE cu.cliente_ativado IS TRUE
        AND cu.ja_comprou IS TRUE
        AND cu.deleted_at IS NULL
        AND co.deleted_at IS NULL
    ),
    'fornecedores_ativos', e.fornecedores,
    'transportadoras_ativas', e.transportadoras,
    'regras', COALESCE((
      SELECT pg_catalog.jsonb_object_agg(
               r.chave,
               pg_catalog.jsonb_build_object('valor', r.valor, 'descricao', r.descricao))
      FROM public.config_regras_negocio r
      WHERE r.chave = ANY (ARRAY[
        'DIAS_PARA_INATIVACAO','DIAS_ALERTA_INATIVACAO','DIAS_ALERTA_CRITICO',
        'PESO_SCORE_QUALIDADE','PESO_SCORE_PRECO','PESO_SCORE_PRAZO','PESO_SCORE_ENTREGA',
        'PESO_SCORE_RAPIDEZ','PESO_SCORE_FLEXIBILIDADE','FORNECEDOR_NOTA_BLOQUEIO_ABAIXO',
        'HOMOLOGACAO_VALIDADE_DIAS','SUPPLIER_SCORE_ALERTA_BAIXO','SUPPLIER_SCORE_DESTAQUE',
        'CARRIER_PESO_PONTUALIDADE','CARRIER_PESO_CONSERVACAO','CARRIER_PESO_PRECO_FRETE',
        'CARRIER_PESO_COBERTURA','CARRIER_PESO_RASTREAMENTO'
      ]::text[])
    ), '{}'::jsonb),
    'medido_em', pg_catalog.now()
  )
  FROM (
    SELECT pg_catalog.count(*) FILTER (WHERE co.is_supplier IS TRUE) AS fornecedores,
           pg_catalog.count(*) FILTER (WHERE co.is_carrier  IS TRUE) AS transportadoras
    FROM public.companies co
    WHERE co.deleted_at IS NULL
      AND co.status = 'ativo'
      AND (co.is_supplier IS TRUE OR co.is_carrier IS TRUE)
  ) e;
$$;

-- O default de privilegios nao revoga de authenticated (20261006120000:66). A allowlist
-- copia _public_rpc para _definer_auth e exige EXECUTE para authenticated
-- (tests/rls/functions_authenticated_allowlist.sql): por isso anon E authenticated.
REVOKE ALL ON FUNCTION public.fator_x_resumo_institucional() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fator_x_resumo_institucional() TO anon, authenticated, service_role;

COMMENT ON FUNCTION public.fator_x_resumo_institucional() IS
  'Fator X / Super Cerebro: so totais (clientes ativos = regra da Clientes 360 + deleted_at; fornecedores/transportadoras = flag + status ativo + deleted_at) e 18 chaves fixas de config_regras_negocio. Nao devolve cadastro. Mudar a lista exige migration.';

NOTIFY pgrst, 'reload schema';  -- precedente: 20261013033434:32
COMMIT;

-- DOWN MIGRATION (Rollback)
/*
BEGIN;
DROP FUNCTION IF EXISTS public.fator_x_resumo_institucional();
NOTIFY pgrst, 'reload schema';
COMMIT;
*/
