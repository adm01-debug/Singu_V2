-- E244 - a empresa com problema na Receita sai do rodizio automatico.
-- Decisao do dono (secao 4 da ordem): a baixada/inapta/suspensa/nula SAI do rodizio, mas CONTINUA
-- visivel nas listas com o motivo (situacao + data da Receita); nada e escondido e nada e inativado em lote.
-- Ponto unico: fn_rodizio_cliente_retido (usada por rodizio_closer_executar e rodizio_sdr_executar).
-- Mesma regra de fn_receita_com_problema (20270101190000), escrita aqui dentro porque o EXECUTE
-- daquela e so service_role e esta funcao e chamada por RPC de authenticated.
SET lock_timeout = '5s';

CREATE OR REPLACE FUNCTION public.fn_rodizio_cliente_retido(p_customer_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT EXISTS (
      SELECT 1 FROM public.carteira_protecoes p
      WHERE p.customer_id = p_customer_id AND p.encerrada_em IS NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.customers c
      JOIN public.companies co ON co.id = c.company_id
      WHERE c.id = p_customer_id AND co.ic_reprovada_em IS NOT NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.customers c
      JOIN public.companies co ON co.id = c.company_id
      WHERE c.id = p_customer_id
        AND upper(btrim(coalesce(co.situacao_rf::text, ''))) IN ('BAIXADA', 'BAIXADO', 'INAPTA', 'SUSPENSA', 'NULA')
    )
    OR EXISTS (
      SELECT 1 FROM public.customers c
      WHERE c.id = p_customer_id
        AND c.origem_cadastro = 'CADASTRO_VENDEDOR'
        AND NOT EXISTS (SELECT 1 FROM public.customer_purchases cp WHERE cp.customer_id = c.id)
        AND NOT EXISTS (SELECT 1 FROM public.validacoes_ic v
                        WHERE v.customer_id = c.id AND v.status = 'APROVADA')
    );
$function$;

-- Desfazer (manual): recriar public.fn_rodizio_cliente_retido(uuid) com o corpo de
-- 20261206210500_empresa_nova_vendedor_validacao_ic.sql (linhas 149-172), sem o trecho
-- da situacao_rf; manter os GRANTs EXECUTE de authenticated e service_role.
RESET lock_timeout;
