-- As funcoes abaixo sao criadas fora deste repo (rotinas internas do Lovable).
-- Num banco vazio elas nao existem, entao cada ALTER e guardado por
-- to_regprocedure: aplica quando a funcao existe (producao) e e no-op quando nao.
-- RPCs de analise agregada passam a rodar como SECURITY DEFINER.
--
-- Causa: as funcoes de dashboard/analytics sao SECURITY INVOKER, entao herdam a
-- RLS das tabelas base. companies, contacts, deals e interactions usam policy por
-- dono (auth.uid() = user_id) e 53.868 das 57.475 empresas estao sem user_id,
-- enquanto as demais pertencem a 9 usuarios. Medido via PostgREST com um usuario
-- real (perfil salesperson, que tem a permissao view_analytics): zero linhas em
-- companies/contacts/deals/alerts, e todos os RPCs de analise devolvendo zero ou
-- vazio. Para um admin, o mesmo get_sales_funnel devolve novo = 56.979.
--
-- Escopo: apenas funcoes de leitura agregada (contagem, soma, taxa, ranking,
-- segmento). Nenhuma devolve dado pessoal de cliente - conferido funcao por funcao
-- em pg_get_function_result. As funcoes parametrizadas por p_user_id /
-- p_vendedor_id / p_territory_id ficam INVOKER de proposito: sob DEFINER elas
-- permitiriam ler a carteira de outro vendedor passando um uuid arbitrario, o que
-- seria escalacao de leitura.
--
-- search_path fixado em toda funcao DEFINER para nao permitir sequestro de schema.
-- Os grants nao mudam: postgres, authenticated e service_role (nenhuma destas
-- funcoes expoe EXECUTE para anon ou PUBLIC).
-- analyze_loss_patterns
DO $g$ BEGIN IF to_regprocedure('public.analyze_loss_patterns()') IS NOT NULL THEN EXECUTE $s$alter function public.analyze_loss_patterns() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.analyze_loss_patterns()') IS NOT NULL THEN EXECUTE $s$alter function public.analyze_loss_patterns() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- compare_periods
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(text, integer)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(text, integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(text, integer)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(text, integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(date, date, date, date)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(date, date, date, date) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_periods(date, date, date, date)') IS NOT NULL THEN EXECUTE $s$alter function public.compare_periods(date, date, date, date) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- compare_seller_efficiency
DO $g$ BEGIN IF to_regprocedure('public.compare_seller_efficiency()') IS NOT NULL THEN EXECUTE $s$alter function public.compare_seller_efficiency() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.compare_seller_efficiency()') IS NOT NULL THEN EXECUTE $s$alter function public.compare_seller_efficiency() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_best_industries
DO $g$ BEGIN IF to_regprocedure('public.get_best_industries()') IS NOT NULL THEN EXECUTE $s$alter function public.get_best_industries() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_best_industries()') IS NOT NULL THEN EXECUTE $s$alter function public.get_best_industries() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_channel_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_channel_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_analysis(integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_channel_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_channel_conversion
DO $g$ BEGIN IF to_regprocedure('public.get_channel_conversion()') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_conversion() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_channel_conversion()') IS NOT NULL THEN EXECUTE $s$alter function public.get_channel_conversion() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_churn_risk_report
DO $g$ BEGIN IF to_regprocedure('public.get_churn_risk_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_churn_risk_report() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_churn_risk_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_churn_risk_report() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_cohort_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(text) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis(text) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_conversion_funnel
DO $g$ BEGIN IF to_regprocedure('public.get_conversion_funnel(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_conversion_funnel(integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_conversion_funnel(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_conversion_funnel(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_data_quality_report
DO $g$ BEGIN IF to_regprocedure('public.get_data_quality_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_data_quality_report() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_data_quality_report()') IS NOT NULL THEN EXECUTE $s$alter function public.get_data_quality_report() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_executive_dashboard
DO $g$ BEGIN IF to_regprocedure('public.get_executive_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_executive_dashboard() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_executive_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_executive_dashboard() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_industry_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_industry_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_analysis() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_industry_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_industry_roi
DO $g$ BEGIN IF to_regprocedure('public.get_industry_roi()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_roi() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_industry_roi()') IS NOT NULL THEN EXECUTE $s$alter function public.get_industry_roi() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_leaderboard
DO $g$ BEGIN IF to_regprocedure('public.get_leaderboard(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_leaderboard(text) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_leaderboard(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_leaderboard(text) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_loss_reason_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_loss_reason_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_loss_reason_analysis(integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_loss_reason_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_loss_reason_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_ltv_segments
DO $g$ BEGIN IF to_regprocedure('public.get_ltv_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_ltv_segments() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_ltv_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_ltv_segments() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_pareto_summary
DO $g$ BEGIN IF to_regprocedure('public.get_pareto_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_pareto_summary() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_pareto_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_pareto_summary() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_retention_by_cohort
DO $g$ BEGIN IF to_regprocedure('public.get_retention_by_cohort()') IS NOT NULL THEN EXECUTE $s$alter function public.get_retention_by_cohort() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_retention_by_cohort()') IS NOT NULL THEN EXECUTE $s$alter function public.get_retention_by_cohort() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_rfm_dashboard
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_dashboard() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_dashboard()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_dashboard() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_rfm_segments
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_segments() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_rfm_segments()') IS NOT NULL THEN EXECUTE $s$alter function public.get_rfm_segments() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_sales_cycle_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_sales_cycle_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_cycle_analysis() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_sales_cycle_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_cycle_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_sales_funnel
DO $g$ BEGIN IF to_regprocedure('public.get_sales_funnel()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_funnel() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_sales_funnel()') IS NOT NULL THEN EXECUTE $s$alter function public.get_sales_funnel() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_seasonality_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis(integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_trend_analysis
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis()') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis(integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_weekly_summary
DO $g$ BEGIN IF to_regprocedure('public.get_weekly_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_weekly_summary() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_weekly_summary()') IS NOT NULL THEN EXECUTE $s$alter function public.get_weekly_summary() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;

-- get_yoy_comparison
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison()') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison() security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison()') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison() set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison(integer) security definer$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison(integer)') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison(integer) set search_path to 'public', 'pg_temp'$s$; END IF; END $g$;
