-- =====================================================================
-- Fim das chamadas ambiguas (erro 42725) em 31 funcoes do schema public
-- =====================================================================
--
-- CAUSA
-- 31 nomes de funcao tem mais de uma versao cujas listas de argumentos
-- se sobrepoem. Como as versoes mais longas tem todos os parametros com
-- valor padrao, uma chamada curta encaixa em duas candidatas e o
-- Postgres recusa com `42725 function is not unique`. Sao 62 formas de
-- chamada em colisao, medidas no banco canonico comparando, para cada
-- funcao, os tipos dos argumentos posicionais de cada aridade possivel.
--
-- ESCOLHA DA CORRECAO
-- Nada e apagado. Cada versao perdedora do par **muda de nome**
-- (ALTER FUNCTION ... RENAME TO), o que:
--   - preserva corpo, assinatura, grants e SECURITY INVOKER/DEFINER;
--   - mantem as duas funcoes disponiveis, cada uma com nome proprio;
--   - desfaz-se com um rename inverso, sem perda;
--   - resolve a colisao na raiz, porque nomes diferentes nunca competem.
-- O nome canonico fica com a versao mais util: mais parametros de
-- controle e retorno mais completo. O sufixo diz o que a outra versao e.
--
-- QUEM CHAMA ESSAS FUNCOES HOJE
-- Nenhuma tela do Singu chama estas funcoes **neste** banco. Os 16 nomes
-- que aparecem no codigo (export_companies_csv, get_activity_heatmap,
-- get_cohort_analysis, get_daily_summary, get_trend_analysis,
-- get_yoy_comparison, get_seasonality_analysis, quick_search,
-- upsell/duplicatas, upsert_company_address) sao chamados via
-- callExternalRpc, que aponta para outro projeto Supabase
-- (src/hooks/useCompanyActions.ts:37, src/hooks/useReportsAnalytics.ts:123,
-- supabase/functions/external-data/tables.ts). As copias deste banco
-- estao dormentes, por isso o rename nao quebra tela nenhuma hoje.
-- Excecao: os contratos de tests/rls chamam find_duplicate_emails(integer)
-- neste banco, entao esse nome canonico fica com a versao de p_limit.
-- Onde havia duvida, o nome canonico ficou com a versao cujo parametro
-- bate com o que o aplicativo manda (p_months, p_limit, p_days).
--
-- PONTO DE ATENCAO
-- `upsert_company_address` e gravacao de endereco. A versao que muda de
-- nome e a de 12 parametros, cujo diferencial e `p_address_id` (atualizar
-- endereco existente). A de 15 parametros, que fica com o nome canonico,
-- nao tem esse parametro. Se algum dia uma tela precisar atualizar
-- endereco por id, ela chama `upsert_company_address_por_id`.
--
-- IDEMPOTENCIA
-- Cada rename so roda se a assinatura antiga ainda existir
-- (to_regprocedure exige casamento exato de tipos, sem defaults). Rodar
-- de novo nao faz nada. Em banco novo (preview/CI) onde as duplicatas
-- nao existem, tambem nao faz nada.
--
-- ROLLBACK
--   -- ALTER FUNCTION public.<novo_nome>(<tipos>) RENAME TO <nome_antigo>;
--   -- um por linha, na ordem inversa.
--
-- VERIFICACAO
-- O bloco final recalcula as colisoes de chamada nos 31 nomes tocados e
-- nos 38 novos, e **falha a migration** se sobrar qualquer uma, inclusive
-- alguma que o proprio rename criasse.
-- =====================================================================

DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT * FROM (VALUES
      -- nome canonico fica com a versao de 3 parametros (cria interacao ao concluir)
      ('public.complete_reminder(uuid)', 'complete_reminder_simples'),
      -- canonico: 7 parametros, com estoque, retorno jsonb
      ('public.create_product(text,text,text,numeric,numeric,text)', 'create_product_sku_primeiro'),
      -- canonico: 7 parametros, com tipo/notas/prioridade
      ('public.create_reminder(uuid,text,timestamp with time zone,uuid,uuid,uuid)', 'create_reminder_vinculos'),
      -- canonico: 5 parametros, com inicio do periodo
      ('public.create_user_goal(uuid,text,numeric,text)', 'create_user_goal_simples'),
      -- canonico: 6 parametros, com dono do webhook
      ('public.create_webhook(text,text,text[],text,jsonb)', 'create_webhook_simples'),
      -- canonico: a versao com p_limit, que e a que o aplicativo chama
      ('public.export_companies_csv(jsonb)', 'export_companies_csv_filtros'),
      -- canonico: a versao com p_limit
      ('public.export_contacts_csv(uuid)', 'export_contacts_csv_por_empresa'),
      -- canonico: 2 parametros (nome completo + primeiro nome); chamada de 1 argumento continua valendo
      ('public.extrair_nome_tratamento(text)', 'extrair_nome_tratamento_simples'),
      -- canonico: as versoes com argumento (limite e por empresa)
      ('public.find_decision_makers()', 'find_decision_makers_todos'),
      -- canonico: a versao em TABLE (cnpj, contagem, ids)
      ('public.find_duplicate_companies(integer)', 'find_duplicate_companies_json'),
      -- canonico: a versao com p_limit, em TABLE (email, quantidade, empresas),
      -- que tests/rls/live_rpc_relations_contract.sql chama neste banco
      ('public.find_duplicate_emails()', 'find_duplicate_emails_contatos'),
      -- canonico: 3 parametros, com filtro por usuario
      ('public.generate_activity_report(date,date)', 'generate_activity_report_geral'),
      -- canonico: a versao por usuario e semanas
      ('public.get_activity_heatmap()', 'get_activity_heatmap_global'),
      ('public.get_activity_heatmap(integer)', 'get_activity_heatmap_json'),
      -- canonico: 2 parametros, com nivel de risco e total de interacoes
      ('public.get_churn_risk_companies(integer)', 'get_churn_risk_companies_valor'),
      -- canonico: a versao com p_months, que e a que o aplicativo chama
      ('public.get_cohort_analysis(text)', 'get_cohort_analysis_periodo'),
      -- canonico: 3 parametros (empresa, status, limite)
      ('public.get_company_proposals(uuid)', 'get_company_proposals_simples'),
      ('public.get_company_proposals(uuid,text)', 'get_company_proposals_validade'),
      -- canonico: a versao por data
      ('public.get_daily_summary(integer)', 'get_daily_summary_vendedor'),
      -- canonico: 3 parametros, com nivel de engajamento
      ('public.get_engagement_ranking(integer)', 'get_engagement_ranking_simples'),
      -- canonico: 3 parametros, com canais usados
      ('public.get_hot_leads(integer,integer)', 'get_hot_leads_score'),
      -- canonico: 3 parametros, com tipo, prioridade e notas
      ('public.get_pending_reminders(uuid)', 'get_pending_reminders_simples'),
      -- canonico: a versao em TABLE por hora
      ('public.get_productivity_by_hour(integer)', 'get_productivity_by_hour_json'),
      -- canonico: 2 parametros, com filtro por usuario
      ('public.get_proposal_metrics(integer)', 'get_proposal_metrics_geral'),
      -- canonico: a versao com p_months
      ('public.get_sales_forecast()', 'get_sales_forecast_padrao'),
      -- canonico: a versao com p_months, que e a que o aplicativo chama
      ('public.get_seasonality_analysis()', 'get_seasonality_analysis_mensal'),
      -- canonico: 2 parametros, com regra e nivel de escalonamento
      ('public.get_sla_violations(integer)', 'get_sla_violations_resposta'),
      -- canonico: a versao por usuario, em TABLE
      ('public.get_target_vs_actual(integer,integer,integer,numeric)', 'get_target_vs_actual_metas'),
      -- canonico: 2 parametros, com ranking, ticket medio e vendedor
      ('public.get_top_customers(integer)', 'get_top_customers_receita'),
      -- canonico: a versao com p_months, que e a que o aplicativo chama
      ('public.get_trend_analysis()', 'get_trend_analysis_semanal'),
      -- canonico: a versao com 8 colunas (ticket medio, dias desde a ultima compra, score)
      ('public.get_upsell_opportunities(numeric,integer)', 'get_upsell_opportunities_score'),
      -- canonico: a versao com filtro de ativos e taxa de sucesso
      ('public.get_webhooks()', 'get_webhooks_todos'),
      -- canonico: a versao com p_year, em TABLE
      ('public.get_yoy_comparison()', 'get_yoy_comparison_padrao'),
      -- canonico: 8 parametros, com usuario responsavel
      ('public.log_whatsapp_message(uuid,text,text,uuid,text,text,text)', 'log_whatsapp_message_simples'),
      -- canonico: 2 parametros, com dono da notificacao
      ('public.mark_notification_read(uuid)', 'mark_notification_read_simples'),
      -- canonico: 2 parametros (consulta + limite)
      ('public.quick_search(text)', 'quick_search_simples'),
      -- canonico: 3 parametros, com estoque e margem
      ('public.search_products(text,integer)', 'search_products_simples'),
      -- canonico: 15 parametros (coordenadas, ponto de referencia, instrucoes de entrega)
      ('public.upsert_company_address(uuid,character varying,character varying,character varying,character varying,character varying,character varying,character varying,character varying,character varying,boolean,uuid)', 'upsert_company_address_por_id')
    ) AS t(assinatura, novo_nome)
  LOOP
    IF to_regprocedure(r.assinatura) IS NOT NULL THEN
      EXECUTE format('ALTER FUNCTION %s RENAME TO %I', r.assinatura, r.novo_nome);
      RAISE NOTICE 'renomeada: % -> %', r.assinatura, r.novo_nome;
    END IF;
  END LOOP;
END;
$$;

-- Verificacao: nenhuma forma de chamada pode casar com duas funcoes.
DO $$
DECLARE
  v_colisoes text;
BEGIN
  WITH f AS (
    SELECT p.oid, p.proname, p.pronargs, COALESCE(p.pronargdefaults, 0) AS defs, p.proargtypes
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prokind = 'f'
      -- restrito aos 31 nomes tocados e aos 38 novos: a consulta no schema
      -- inteiro estoura o statement_timeout do banco.
      AND (
        p.proname IN ('complete_reminder','create_product','create_reminder','create_user_goal','create_webhook',
          'export_companies_csv','export_contacts_csv','extrair_nome_tratamento','find_decision_makers',
          'find_duplicate_companies','find_duplicate_emails','generate_activity_report','get_activity_heatmap',
          'get_churn_risk_companies','get_cohort_analysis','get_company_proposals','get_daily_summary',
          'get_engagement_ranking','get_hot_leads','get_pending_reminders','get_productivity_by_hour',
          'get_proposal_metrics','get_sales_forecast','get_seasonality_analysis','get_sla_violations',
          'get_target_vs_actual','get_top_customers','get_trend_analysis','get_upsell_opportunities',
          'get_webhooks','get_yoy_comparison','log_whatsapp_message','mark_notification_read','quick_search',
          'search_products','upsert_company_address')
        OR p.proname IN ('complete_reminder_simples','create_product_sku_primeiro','create_reminder_vinculos',
          'create_user_goal_simples','create_webhook_simples','export_companies_csv_filtros',
          'export_contacts_csv_por_empresa','extrair_nome_tratamento_simples','find_decision_makers_todos',
          'find_duplicate_companies_json','find_duplicate_emails_contatos','generate_activity_report_geral',
          'get_activity_heatmap_global','get_activity_heatmap_json','get_churn_risk_companies_valor',
          'get_cohort_analysis_periodo','get_company_proposals_simples','get_company_proposals_validade',
          'get_daily_summary_vendedor','get_engagement_ranking_simples','get_hot_leads_score',
          'get_pending_reminders_simples','get_productivity_by_hour_json','get_proposal_metrics_geral',
          'get_sales_forecast_padrao','get_seasonality_analysis_mensal','get_sla_violations_resposta',
          'get_target_vs_actual_metas','get_top_customers_receita','get_trend_analysis_semanal',
          'get_upsell_opportunities_score','get_webhooks_todos','get_yoy_comparison_padrao',
          'log_whatsapp_message_simples','mark_notification_read_simples','quick_search_simples',
          'search_products_simples','upsert_company_address_por_id')
      )
  ), proto AS (
    SELECT f.oid, f.proname, k,
      (SELECT COALESCE(string_agg(format_type(f.proargtypes[i-1], NULL), ','), '')
         FROM generate_series(1, k) g(i)) AS tipos
    FROM f, generate_series(f.pronargs - f.defs, f.pronargs) k
  )
  SELECT string_agg(DISTINCT proname || '(' || tipos || ')', ', ')
    INTO v_colisoes
  FROM (
    SELECT proname, tipos
    FROM proto
    GROUP BY proname, k, tipos
    HAVING count(*) > 1
  ) s;

  IF v_colisoes IS NOT NULL THEN
    RAISE EXCEPTION 'Ainda ha chamadas ambiguas (42725) em: %', v_colisoes;
  END IF;
END;
$$;
