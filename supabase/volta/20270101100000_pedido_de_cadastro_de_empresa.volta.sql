-- Volta de 20270101100000_pedido_de_cadastro_de_empresa.
-- A ida acrescenta resultado_id em fila_revisao, um indice, um gatilho e as funcoes do pedido de cadastro.
-- A volta derruba gatilho, funcoes, indice e a coluna. Se a coluna tiver dado, a volta recusa antes de tudo.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $g$ BEGIN
  IF to_regclass('public.fila_revisao') IS NOT NULL AND EXISTS (
    SELECT 1 FROM information_schema.columns
     WHERE table_schema='public' AND table_name='fila_revisao' AND column_name='resultado_id'
  ) AND EXISTS (SELECT 1 FROM public.fila_revisao WHERE resultado_id IS NOT NULL) THEN
    RAISE EXCEPTION 'desfazer recusado: fila_revisao.resultado_id tem dado de pedido decidido; apague antes se for mesmo isso';
  END IF;
END $g$;

DROP TRIGGER IF EXISTS trg_fila_revisao_aplicar_cadastro ON public.fila_revisao;

DROP FUNCTION IF EXISTS public.fn_fila_revisao_aplicar_cadastro();
DROP FUNCTION IF EXISTS public.cadastro_meus_pedidos();
DROP FUNCTION IF EXISTS public.cadastro_pedir(text, text, text, text, text);
DROP FUNCTION IF EXISTS public.cadastro_pedido_parecidas(uuid);
-- A ida criou esta funcao com tres argumentos; a de dois argumentos nao nasceu aqui.
DO $g$ DECLARE r record; BEGIN
  FOR r IN SELECT p.oid::regprocedure AS s FROM pg_proc p
            WHERE p.pronamespace='public'::regnamespace AND p.proname='fn_cadastro_parecidas'
              AND pg_get_function_identity_arguments(p.oid) LIKE '%p_nome%,%p_cnpj%,%p_email%'
  LOOP EXECUTE format('DROP FUNCTION IF EXISTS %s', r.s); END LOOP;
END $g$;

DROP INDEX IF EXISTS public.idx_fila_revisao_solicitante;

ALTER TABLE IF EXISTS public.fila_revisao DROP COLUMN IF EXISTS resultado_id;

COMMIT;
