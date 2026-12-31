-- Volta de 20270101090000_cadastro_de_fornecedor_para_quem_paga.
-- A ida cria a tabela de cadastro publicado de fornecedor, os gatilhos que alimentam essa tabela e as funcoes
-- de publicacao. A volta derruba tudo o que a ida criou.
-- A tabela so cai se estiver VAZIA: com linha dentro, a volta recusa, porque e cadastro de fornecedor de verdade.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DROP TRIGGER IF EXISTS zz_company_roles_fornecedor_cadastro ON public.company_roles;
DROP TRIGGER IF EXISTS zz_companies_fornecedor_cadastro_mudou ON public.companies;
DROP TRIGGER IF EXISTS zz_companies_fornecedor_cadastro_novo ON public.companies;

DROP FUNCTION IF EXISTS public.fornecedores_publicar_cadastro;
DROP FUNCTION IF EXISTS public.fn_fornecedor_cadastro_mudou();
DROP FUNCTION IF EXISTS public.fn_fornecedor_publicar_cadastro;
-- A ida criou fn_papeis_de_quem_recebe(companies); a de uuid nao nasceu aqui.
DO $g$ DECLARE r record; BEGIN
  FOR r IN SELECT p.oid::regprocedure AS s FROM pg_proc p
            WHERE p.pronamespace='public'::regnamespace AND p.proname='fn_papeis_de_quem_recebe'
              AND pg_get_function_identity_arguments(p.oid) = 'p_empresa companies'
  LOOP EXECUTE format('DROP FUNCTION IF EXISTS %s', r.s); END LOOP;
END $g$;

DROP POLICY IF EXISTS fornecedor_cadastro_publicado_servico ON public.fornecedor_cadastro_publicado;

DO $g$
BEGIN
  IF to_regclass('public.fornecedor_cadastro_publicado') IS NULL THEN
    RETURN;
  END IF;
  IF EXISTS (SELECT 1 FROM public.fornecedor_cadastro_publicado) THEN
    RAISE EXCEPTION 'desfazer recusado: fornecedor_cadastro_publicado tem cadastro publicado; esvazie antes se for mesmo isso';
  END IF;
  DROP TABLE public.fornecedor_cadastro_publicado;
END $g$;

COMMIT;
