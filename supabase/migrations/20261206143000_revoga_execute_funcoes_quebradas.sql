-- Fecha o acesso de usuario logado as funcoes de public que nao compilam contra o schema atual.
--
-- Contexto: plpgsql_check reprova 282 das 1.073 funcoes plpgsql de public (colunas e tabelas
-- que nao existem mais). 267 delas tem EXECUTE para `authenticated`, ou seja: qualquer usuario
-- logado pode chamar /rest/v1/rpc/<nome> e receber erro 500. As 75 RPCs chamadas por src/ e
-- supabase/functions/ passam no check; duas funcoes exigidas pelos contratos de tests/rls
-- (merge_records_atomically e persist_company_composite) reprovam no plpgsql_check mas sao
-- usadas de verdade, entao entram na lista de protegidas abaixo.
--
-- O que esta migration faz: avalia cada funcao plpgsql de public com plpgsql_check e, quando ela
-- reprova, revoga EXECUTE de `authenticated`. Nada e apagado, nenhum corpo e alterado: uma funcao
-- que nao compila nao serve ninguem, logo tirar o grant nao pode quebrar tela nenhuma.
--
-- Idempotente: roda em cima do estado atual do catalogo; na segunda execucao as funcoes ja sem
-- grant nem entram no laco. Em banco novo (preview/CI), onde as funcoes legadas nao existem ou
-- compilam, nao faz nada. Se a extensao plpgsql_check nao estiver instalada, sai sem alterar nada.
--
-- Rollback: devolver o grant funcao por funcao, a partir dos NOTICE 'revogada: <assinatura>'
-- gravados no log desta execucao:
--   GRANT EXECUTE ON FUNCTION public.<nome>(<tipos>) TO authenticated;

SET LOCAL statement_timeout = 0;
SET LOCAL lock_timeout = '5s';

DO $$
DECLARE
  r record;
  v_erro boolean;
  v_revogadas int := 0;
  v_nao_avaliadas int := 0;
  -- RPCs chamadas pelo app (src/ e supabase/functions/) e as corrigidas em PRs abertas.
  -- Rede de seguranca: nunca perdem o grant, mesmo que o check as reprove.
  c_protegidas text[] := ARRAY[
    'batch_calculate_customer_health','buyer_add_comment','buyer_toggle_milestone',
    'calculate_all_rfm','calculate_closing_score','calculate_relationship_metrics_for_contact',
    'check_relationship_consistency','claim_behavioral_profile_retry',
    'claim_behavioral_profile_sla_batch','claim_regen_batch','claim_validation_batch',
    'cleanup_behavioral_regen_queue','complete_sequence_email_delivery',
    'complete_validation_queue_item','compute_account_health','compute_attribution',
    'compute_revops_kpis','coop003_exec','cs_renewal_pipeline','dismiss_revops_alert',
    'enroll_contact_in_workflow','enroll_lead_score_contact','evaluate_mql',
    'execute_readonly_query','get_ai_gateway_health','get_ai_gateway_partition_stats',
    'get_buyer_document_path','get_churn_analysis','get_commission_dashboard',
    'get_companies_without_cnpj','get_company_notes','get_connection_metrics',
    'get_contact_behavior_gaps','get_contact_framework_gaps','get_contact_life_event_gaps',
    'get_customer_concentration','get_deal_room_by_token','get_funnel_leakage_analysis',
    'get_lead_grade_distribution','get_leads_by_score','get_low_touch_customers',
    'get_marketing_funnel_stats','get_orphan_contacts','get_pareto_customers',
    'get_quick_notes','get_reactivation_candidates','get_rpc_perf_stats',
    'get_rpc_plan_change_counts','get_rpc_plan_churn_timeline','get_rpc_plan_diff',
    'get_rpc_plan_snapshots','get_score_explicability','get_slow_rpc_trend','get_territories',
    'get_territory_performance','get_upsell_candidates','has_role','increment_form_view',
    'increment_landing_page_view','increment_magnet_view','increment_webhook_quota',
    'increment_workflow_completed','log_audit','persist_lead_score_results',
    'persist_rfm_analysis','publish_mtta_sla_breach_alert','record_buyer_view',
    'release_sequence_email_send','reserve_sequence_email_send','search_companies_unaccent',
    'search_contacts_unaccent','search_interactions_unaccent','search_notes',
    'search_products_semantic','search_quick_notes','seed_conversation_topics',
    'seed_forecast_period','seed_lead_score_defaults','seed_win_loss_defaults',
    'submit_public_form','track_magnet_download','validate_behavioral_consistency',
    -- exigidas pelos contratos tests/rls: a allowlist declara merge_records_atomically e
    -- os contratos de empresa chamam persist_company_composite com o papel authenticated.
    'merge_records_atomically','persist_company_composite'
  ];
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'plpgsql_check') THEN
    RAISE NOTICE 'plpgsql_check nao instalada: nenhum grant alterado';
    RETURN;
  END IF;

  FOR r IN
    SELECT p.oid AS oid, p.oid::regprocedure AS assinatura
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prolang = (SELECT oid FROM pg_language WHERE lanname = 'plpgsql')
      AND p.prokind = 'f'
      AND p.prorettype <> 'trigger'::regtype
      AND NOT (p.proname = ANY (c_protegidas))
      AND has_function_privilege('authenticated', p.oid, 'EXECUTE')
    ORDER BY p.proname, p.oid
  LOOP
    BEGIN
      SELECT EXISTS (
        SELECT 1
        FROM plpgsql_check_function_tb(r.oid, fatal_errors => true) c
        WHERE (c).level = 'error'
      ) INTO v_erro;
    EXCEPTION WHEN OTHERS THEN
      -- Nao foi possivel avaliar (lock, timeout interno do check): mantem o grant.
      v_erro := false;
      v_nao_avaliadas := v_nao_avaliadas + 1;
    END;

    IF v_erro THEN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM authenticated', r.assinatura);
      v_revogadas := v_revogadas + 1;
      RAISE NOTICE 'revogada: %', r.assinatura;
    END IF;
  END LOOP;

  RAISE NOTICE 'EXECUTE revogado de authenticated em % funcoes; % nao avaliadas (grant mantido)',
    v_revogadas, v_nao_avaliadas;
END
$$;

-- Verificacao: nenhuma RPC usada pelo app pode ter perdido o grant.
DO $$
DECLARE
  v_sem_grant text;
BEGIN
  SELECT string_agg(p.oid::regprocedure::text, ', ' ORDER BY p.proname)
    INTO v_sem_grant
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prokind = 'f'
    AND p.proname IN (
      'compute_attribution','evaluate_mql','get_churn_analysis','get_commission_dashboard',
      'get_customer_concentration','get_leads_by_score','get_low_touch_customers',
      'get_orphan_contacts','get_pareto_customers','get_reactivation_candidates',
      'get_territories','get_upsell_candidates','has_role','search_companies_unaccent',
      'search_contacts_unaccent','search_interactions_unaccent','search_products_semantic',
      'submit_public_form'
    )
    AND NOT has_function_privilege('authenticated', p.oid, 'EXECUTE');

  IF v_sem_grant IS NOT NULL THEN
    RAISE EXCEPTION 'RPC usada pelo app ficou sem EXECUTE para authenticated: %', v_sem_grant;
  END IF;
END
$$;
