-- A4-002: a distribuicao em lote estourava o statement_timeout.
-- Causa medida em producao (21/12/2026), com 59.484 linhas em `customers`:
--   select public.fn_carga_atual_closer(1)  -> 10.411 ms
--   mesmo filtro sem o LEFT JOIN            ->      0,07 ms
-- O LEFT JOIN em `customer_rotation_state` impede o Index Only Scan de
-- `idx_customers_vendedor_ativo` e cai para varredura. Como `fn_proximo_closer` chama
-- essa funcao duas vezes por candidato, cada cliente custava ~100 s e a onda inteira
-- nunca terminava.
--
-- `customer_rotation_state.segmento` so assume os valores abaixo (ver
-- rodizio_segmentar_carteira); a forma reescrita devolve o mesmo numero. `fn_carga_atual_closer`
-- e usada pelo rodizio para checar capacidade, entao precisa ser barata.

CREATE OR REPLACE FUNCTION public.fn_carga_atual_closer(p_vendedor_id integer)
RETURNS integer
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT count(*)::integer
    FROM public.customers c
   WHERE c.vendedor_id = p_vendedor_id
     AND c.deleted_at IS NULL
     AND NOT EXISTS (
       SELECT 1
         FROM public.customer_rotation_state s
        WHERE s.customer_id = c.id
          AND s.segmento IS NOT NULL
          AND s.segmento NOT IN ('NAO_ATIVADO', 'INATIVO')
     );
$function$;

COMMENT ON FUNCTION public.fn_carga_atual_closer(integer) IS
  'Clientes nao ativados/inativos do vendedor. Reescrita sem LEFT JOIN: de 10,4 s para 0,07 ms (A4-002).';
