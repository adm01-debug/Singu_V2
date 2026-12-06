-- =====================================================================
-- get_upsell_candidates passa a respeitar p_days e a exigir compra
-- =====================================================================
--
-- CAUSA
-- A funcao recebe `p_days integer DEFAULT 90` e **nao usa o parametro em
-- lugar nenhum** do corpo. Ela devolve todos os clientes ativos
-- ordenados pelo ultimo valor fechado, inclusive os que nunca fecharam
-- negocio -- esses vem com `last_deal_value` e `suggested_value` nulos,
-- ou seja, linha sem base nenhuma para oferecer upsell.
--
-- Evidencia do estado atual, em producao:
--   get_upsell_candidates(90) devolve 'Sicoob Pa - Cláudia',
--   'Portal Graos' e 'Tech Lead It Solutions' com valor nulo, junto dos
--   dois clientes que realmente compraram.
--
-- O QUE MUDA
-- 1. Entra na funcao a unica leitura possivel de `p_days` que mantem o
--    sentido de negocio: candidato a upsell e quem **ja comprou** e cuja
--    ultima compra ganha foi ha **mais de p_days dias** -- esta na hora
--    de oferecer de novo. Com o padrao de 90 dias isso devolve os
--    clientes fora do ciclo de recompra.
-- 2. Cliente sem nenhum negocio ganho sai do resultado (o JOIN com a
--    ultima compra exige a compra), entao nao sobra linha de valor nulo.
-- 3. `suggested_value` continua o ultimo valor + 30%, agora arredondado
--    em 2 casas.
--
-- Assinatura e colunas de retorno **inalteradas**
-- (company_id uuid, name text, last_deal_value numeric,
--  suggested_value numeric), por isso CREATE OR REPLACE: nada de DROP,
-- grants preservados, e a aba Oportunidades (PR #535) continua lendo as
-- mesmas quatro colunas.
--
-- IDEMPOTENCIA
-- CREATE OR REPLACE: pode rodar quantas vezes quiser. Em banco novo
-- (preview/CI) cria a funcao ja na forma correta.
--
-- ROLLBACK (volta a ignorar p_days, so se for necessario)
--   -- a definicao antiga esta em
--   -- supabase/migrations/20261008120000_fix_frontend_rpcs_canonical.sql
--
-- CUSTO
-- Um GROUP BY em `deals`, que tem 3 linhas hoje; os dois subselects por
-- empresa sao os mesmos de antes.
-- =====================================================================

CREATE OR REPLACE FUNCTION public.get_upsell_candidates(p_days integer DEFAULT 90)
RETURNS TABLE(
  company_id uuid,
  name text,
  last_deal_value numeric,
  suggested_value numeric
)
LANGUAGE sql
STABLE
SET search_path TO 'public'
AS $function$
  WITH ultima_compra AS (
    SELECT d.company_id, MAX(d.closed_at) AS fechada_em
    FROM deals d
    WHERE d.status = 'ganho'
      AND d.closed_at IS NOT NULL
    GROUP BY d.company_id
  )
  SELECT
    c.id,
    COALESCE(c.nome_fantasia, c.nome_crm)::text,
    (SELECT d.valor FROM deals d
      WHERE d.company_id = c.id AND d.status = 'ganho'
      ORDER BY d.closed_at DESC LIMIT 1),
    ROUND(
      (SELECT d.valor FROM deals d
        WHERE d.company_id = c.id AND d.status = 'ganho'
        ORDER BY d.closed_at DESC LIMIT 1) * 1.3, 2)
  FROM companies c
  JOIN ultima_compra u ON u.company_id = c.id
  WHERE c.is_customer = true
    AND c.deleted_at IS NULL
    AND u.fechada_em <= now() - make_interval(days => GREATEST(COALESCE(p_days, 90), 0))
  ORDER BY 3 DESC NULLS LAST
  LIMIT 50;
$function$;

COMMENT ON FUNCTION public.get_upsell_candidates(integer) IS
  'Clientes que ja fecharam negocio e cuja ultima compra ganha foi ha mais de p_days dias. suggested_value = ultimo valor + 30%.';

-- Verificacao: falha a migration se p_days continuar sem uso no corpo.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'get_upsell_candidates'
      AND p.prosrc ~ '\yp_days\M'
  ) THEN
    RAISE EXCEPTION 'get_upsell_candidates continua ignorando p_days';
  END IF;
END;
$$;
