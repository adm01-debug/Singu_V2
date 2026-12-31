-- Volta de 20270101100000_pedido_de_cadastro_de_empresa.
-- A ida acrescenta resultado_id em fila_revisao, um indice, um gatilho e as funcoes de pedido e aplicacao do
-- cadastro pedido pela pessoa. A volta derruba gatilho, funcoes e indice.
-- A coluna resultado_id fica: guarda o resultado de pedido ja decidido e apagar perderia o rastro da decisao.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DROP TRIGGER IF EXISTS trg_fila_revisao_aplicar_cadastro ON public.fila_revisao;

DROP FUNCTION IF EXISTS public.fn_fila_revisao_aplicar_cadastro();
DROP FUNCTION IF EXISTS public.cadastro_meus_pedidos();
DROP FUNCTION IF EXISTS public.cadastro_pedir(text, text, text, text, text);
DROP FUNCTION IF EXISTS public.cadastro_pedido_parecidas(uuid);
DROP FUNCTION IF EXISTS public.fn_cadastro_parecidas(text, text);

DROP INDEX IF EXISTS public.idx_fila_revisao_solicitante;

COMMIT;
