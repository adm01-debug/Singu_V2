-- RPCs de analise agregada: pin de search_path mantido, escalada para DEFINER recusada.
--
-- A versao original desta migration (PR #379, fechada sem merge) trocava as 31 funcoes
-- para SECURITY DEFINER com esta justificativa, preservada aqui para nao perder o
-- diagnostico:
--
--   "As funcoes de dashboard/analytics sao SECURITY INVOKER, entao herdam a RLS das
--   tabelas base. companies, contacts, deals e interactions usam policy por dono
--   (auth.uid() = user_id) e 53.868 das 57.475 empresas estao sem user_id, enquanto
--   as demais pertencem a 9 usuarios. Medido via PostgREST com um usuario real
--   (perfil salesperson, que tem a permissao view_analytics): zero linhas em
--   companies/contacts/deals/alerts, e todos os RPCs de analise devolvendo zero ou
--   vazio. Para um admin, o mesmo get_sales_funnel devolve novo = 56.979."
--
-- O problema apontado e real, mas DEFINER nao e a resposta: as 31 funcoes agregam
-- interactions/deals/companies do banco inteiro sem nenhum filtro por auth.uid(), e
-- DEFINER ignora RLS. Resultado medido: tests/rls/report_payload_contracts.sql reprova
-- com "Relatorios expoem dados de outro usuario" (get_channel_analysis e
-- get_seasonality_analysis devolvem a receita de todos os usuarios para qualquer
-- authenticated), e tests/rls/functions_authenticated_allowlist.sql reprova porque 31
-- SECURITY DEFINER entram fora da allowlist.
--
-- Fica o endurecimento que nao muda comportamento (pin de search_path em todas as 31)
-- e a funcao continua INVOKER. O painel de analytics de vendedor sem carteira
-- atribuida permanece em aberto como decisao de produto (ver PR #591): a saida correta
-- e atribuir user_id/territorio as empresas, ou filtrar por empresa/territorio dentro
-- da funcao, e nao desligar o RLS.
--
-- As funcoes abaixo sao criadas fora deste repo (rotinas internas do Lovable).
-- Num banco vazio elas nao existem, entao cada ALTER e guardado por to_regprocedure.

-- analyze_loss_patterns
DO $g$ BEGIN IF to_regprocedure('public.analyze_loss_patterns()') IS NOT NULL THEN EXECUTE $s$alter function public.analyze_loss_patterns() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.analyze_loss_patterns()') IS NOT NULL THEN EXECUTE $s$alter function public.analyze_loss_patterns() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- compare_periods
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(text, integer)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(text, integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(text, integer)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(text, integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(date, date, date, date)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(date, date, date, date) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(date, date, date, date)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(date, date, date, date) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- compare_seller_efficiency
DO $g$ BEGIN IF to_regprocedure('public.compare_seller_efficiency()') IS NOT NULL THEN EXECUTE $s$alter function public.compare_seller_efficiency() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_seller_efficiency()') IS NOT NULL THEN EXECUTE $s$alter function public.compare_seller_efficiency() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_best_industries
DO $g$ BEGIN IF to_regprocedure('public.get_best_industries()') IS NOT NULL THEN EXECUTE $s$alter function public.get_best_industries() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_best_industries()') IS NOT NULL THEN EXECUTE $s$alter function public.get_best_industries() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_channel_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_channel_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_analysis(integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_channel_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_channel_conversion
DO $g$ BEGIN IF to_regprocedure('public.get_channel_conversion()') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_conversion() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_channel_conversion()') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_conversion() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_churn_risk_report
DO $g$ BEGIN IF to_regprocedure('public.get_churn_risk_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_churn_risk_report() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_churn_risk_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_churn_risk_report() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_cohort_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(text) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(text) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_conversion_funnel
DO $g$ BEGIN IF to_regprocedure('public.get_conversion_funnel(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_conversion_funnel(integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_conversion_funnel(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_conversion_funnel(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_data_quality_report
DO $g$ BEGIN IF to_regprocedure('public.get_data_quality_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_data_quality_report() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_data_quality_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_data_quality_report() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_executive_dashboard
DO $g$ BEGIN IF to_regprocedure('public.get_executive_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_executive_dashboard() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_executive_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_executive_dashboard() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_industry_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_industry_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_analysis() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_industry_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_industry_roi
DO $g$ BEGIN IF to_regprocedure('public.get_industry_roi()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_roi() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_industry_roi()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_roi() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_leaderboard
DO $g$ BEGIN IF to_regprocedure('public.get_leaderboard(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_leaderboard(text) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_leaderboard(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_leaderboard(text) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_loss_reason_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_loss_reason_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_loss_reason_analysis(integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_loss_reason_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_loss_reason_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_ltv_segments
DO $g$ BEGIN IF to_regprocedure('public.get_ltv_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_ltv_segments() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_ltv_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_ltv_segments() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_pareto_summary
DO $g$ BEGIN IF to_regprocedure('public.get_pareto_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_pareto_summary() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_pareto_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_pareto_summary() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_retention_by_cohort
DO $g$ BEGIN IF to_regprocedure('public.get_retention_by_cohort()') IS NOT NULL THEN EXECUTE $s$alter function public.get_retention_by_cohort() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_retention_by_cohort()') IS NOT NULL THEN EXECUTE $s$alter function public.get_retention_by_cohort() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_rfm_dashboard
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_dashboard() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_dashboard() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_rfm_segments
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_segments() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_segments() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_sales_cycle_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_sales_cycle_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_cycle_analysis() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_sales_cycle_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_cycle_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_sales_funnel
DO $g$ BEGIN IF to_regprocedure('public.get_sales_funnel()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_funnel() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_sales_funnel()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_funnel() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_seasonality_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis(integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_trend_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis(integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_weekly_summary
DO $g$ BEGIN IF to_regprocedure('public.get_weekly_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_weekly_summary() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_weekly_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_weekly_summary() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_yoy_comparison
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison()') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison()') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison(integer) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
