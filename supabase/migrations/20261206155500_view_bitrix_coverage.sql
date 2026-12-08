-- A aba "Vinculo com o Bitrix" de /qualidade-cadastral esta quebrada para todos
-- os usuarios: src/hooks/useQualidadeCadastral.ts:112 le a view
-- public.v_bitrix_coverage, que NAO existe neste banco.
--
-- Evidencias:
--   * cruzamento das 297 relacoes lidas pelo front (.from(...) e table: ...)
--     contra pg_class em public: v_bitrix_coverage e a unica que nao existe.
--   * nenhuma migration do repo cria essa view (grep em supabase/migrations/).
--   * src/pages/QualidadeCadastral.tsx:270 renderiza VinculoBitrixTab, que ao
--     receber erro mostra "Nao foi possivel carregar o vinculo com o Bitrix".
--
-- O dado existe: public.contacts.bitrix_contact_id (integer). A propria
-- descricao da aba diz "Contatos com e sem bitrix_contact_id", por isso a view
-- agrega contacts, nao companies.
--
-- Numeros em producao no momento desta migration (lidos com o papel do gateway,
-- que ignora RLS): total 4729, com_vinculo 4446, sem_vinculo 283.
--
-- security_invoker = true: a view respeita a RLS de public.contacts, entao cada
-- usuario conta apenas os contatos que ja pode ler. Sem isso a view vazaria a
-- contagem global da base.
--
-- Rollback:
--   DROP VIEW IF EXISTS public.v_bitrix_coverage;

CREATE OR REPLACE VIEW public.v_bitrix_coverage
WITH (security_invoker = true) AS
SELECT
  count(*)::bigint                                                  AS total,
  count(*) FILTER (WHERE c.bitrix_contact_id IS NOT NULL)::bigint    AS com_vinculo,
  count(*) FILTER (WHERE c.bitrix_contact_id IS NULL)::bigint        AS sem_vinculo
FROM public.contacts c
WHERE c.deleted_at IS NULL;

COMMENT ON VIEW public.v_bitrix_coverage IS
  'Cobertura do vinculo com o Bitrix: contatos vivos com e sem bitrix_contact_id. Lida pela aba Vinculo com o Bitrix de /qualidade-cadastral (useVinculoBitrix). security_invoker: respeita a RLS de contacts.';

GRANT SELECT ON public.v_bitrix_coverage TO authenticated;

-- Verificacao: a view tem de existir, ter as tres colunas que o hook pede,
-- herdar a RLS e executar sem erro.
DO $migra$
DECLARE
  v_cols text;
  v_inv  boolean;
  v_n    bigint;
BEGIN
  SELECT string_agg(attname, ',' ORDER BY attnum) INTO v_cols
  FROM pg_attribute
  WHERE attrelid = 'public.v_bitrix_coverage'::regclass AND attnum > 0 AND NOT attisdropped;

  IF v_cols IS DISTINCT FROM 'total,com_vinculo,sem_vinculo' THEN
    RAISE EXCEPTION 'v_bitrix_coverage com colunas inesperadas: % (o hook pede total,com_vinculo,sem_vinculo)', v_cols;
  END IF;

  SELECT coalesce((SELECT option_value::boolean FROM pg_options_to_table(c.reloptions)
                   AS o(option_name, option_value)
                   WHERE o.option_name = 'security_invoker'), false)
    INTO v_inv
  FROM pg_class c WHERE c.oid = 'public.v_bitrix_coverage'::regclass;

  IF NOT v_inv THEN
    RAISE EXCEPTION 'v_bitrix_coverage sem security_invoker: vazaria a contagem global da base';
  END IF;

  SELECT total INTO v_n FROM public.v_bitrix_coverage;
  RAISE NOTICE 'v_bitrix_coverage criada e executa sem erro (total visivel ao papel atual: %)', v_n;
END
$migra$;
