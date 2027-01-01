-- Volta da 20270101190000_carteira_situacao_na_receita.sql (E244).
-- Devolve a carteira ao estado anterior: carteira_minha_listar sem os filtros RECEITA e SEM_CNPJ,
-- carteira_alertas com os tipos originais, sem as funcoes novas nem a tabela de decisoes,
-- sem a chave CARTEIRA_AVISO_RECEITA_DESDE e sem a rotina diaria singu-carteira-receita.
BEGIN;

SET lock_timeout TO '5s';

DO $cron$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron')
     AND to_regclass('cron.job') IS NOT NULL THEN
    PERFORM cron.unschedule(jobid)
       FROM cron.job WHERE jobname = 'singu-carteira-receita';
  END IF;
END $cron$;

DELETE FROM public.config_regras_negocio WHERE chave = 'CARTEIRA_AVISO_RECEITA_DESDE';

-- O aviso de Receita ja gravado sai antes da restricao voltar: sem isso a constraint recusaria a linha existente.
DELETE FROM public.carteira_alertas WHERE tipo = 'RECEITA';

ALTER TABLE public.carteira_alertas DROP CONSTRAINT IF EXISTS carteira_alertas_tipo_check;
ALTER TABLE public.carteira_alertas ADD CONSTRAINT carteira_alertas_tipo_check CHECK (tipo IN ('SAIDA', 'PRIMEIRO_CONTATO'));

DROP POLICY IF EXISTS carteira_receita_decisoes_leitura ON public.carteira_receita_decisoes;
DO $g$ BEGIN
  IF to_regclass('public.carteira_receita_decisoes') IS NOT NULL THEN
    IF EXISTS (SELECT 1 FROM public.carteira_receita_decisoes) THEN
      RAISE EXCEPTION 'desfazer recusado: carteira_receita_decisoes tem dado';
    END IF;
    DROP TABLE public.carteira_receita_decisoes;
  END IF;
END $g$;

DROP FUNCTION IF EXISTS public.carteira_avisar_receita();
DROP FUNCTION IF EXISTS public.carteira_receita_cnpj_novo(uuid);
DROP FUNCTION IF EXISTS public.carteira_receita_decidir(uuid, text, text, uuid);
DROP FUNCTION IF EXISTS public.carteira_receita_listar(boolean, integer, integer);
DROP FUNCTION IF EXISTS public.fn_carteira_receita_cliente(uuid);
DROP FUNCTION IF EXISTS public.fn_receita_com_problema(text);

CREATE OR REPLACE FUNCTION public.carteira_minha_listar(p_busca text DEFAULT NULL::text, p_filtro text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS TABLE(customer_id uuid, company_id uuid, nome text, situacao text, dias_sem_compra integer, dias_na_carteira integer, protegida boolean, protecao_expira_em date, saida_em date, dias_para_sair integer, saida_tipo text, rodizio_trava text, total_count bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_ids uuid[];
  v_busca text := NULLIF(btrim(COALESCE(p_busca, '')), '');
BEGIN
  IF auth.uid() IS NULL OR v_vendedor IS NULL THEN
    RETURN;
  END IF;

  SELECT array_agg(c.id) INTO v_ids
  FROM public.customers c
  JOIN public.companies co ON co.id = c.company_id
  WHERE c.vendedor_id = v_vendedor AND c.deleted_at IS NULL AND co.deleted_at IS NULL
    AND (v_busca IS NULL OR coalesce(co.nome_fantasia, co.nome_crm) ILIKE '%' || v_busca || '%' OR co.cnpj LIKE '%' || v_busca || '%');

  IF v_ids IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT s.customer_id, s.company_id, coalesce(co.nome_fantasia, co.nome_crm), s.situacao, s.dias_sem_compra, s.dias_na_carteira,
         s.protegida, s.protecao_expira_em, s.saida_em, s.dias_para_sair, s.saida_tipo, s.rodizio_trava,
         count(*) OVER ()
  FROM public.fn_carteira_situacao(v_ids) s
  JOIN public.companies co ON co.id = s.company_id
  WHERE p_filtro IS NULL
     OR (p_filtro = 'PROTEGIDAS' AND s.protegida)
     OR (p_filtro = 'SAINDO' AND s.dias_para_sair IS NOT NULL AND s.dias_para_sair <= 90)
  ORDER BY s.protegida DESC, s.dias_para_sair ASC NULLS LAST, coalesce(co.nome_fantasia, co.nome_crm)
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 200) OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;

COMMIT;
