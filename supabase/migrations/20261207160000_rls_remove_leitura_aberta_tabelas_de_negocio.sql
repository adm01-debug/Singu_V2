-- Remove a leitura aberta (USING true) que a cobertura de RLS de 2026-12-05 deixou em tabelas de negócio.
--
-- Causa: 20261205220000_rls_cobertura_tabelas_sem_rls.sql criou <tabela>_read_authenticated
-- FOR SELECT TO authenticated USING (true) em 39 tabelas. Em produção todas já tinham outra policy
-- de SELECT (dono/gestor/admin), então a nova só ADICIONA leitura: qualquer usuário logado, mesmo sem
-- papel, passou a ler a tabela inteira. O rls-baseline (CI) mediu: company_rfm_scores 0 -> 1000+,
-- workspace_accounts 0 -> 29, customer_ownership_history 0 -> 12, proposals 0 -> 1.
--
-- Esta migration derruba só a policy aberta nas tabelas de negócio abaixo; as demais policies
-- (dono, gestor, admin) continuam como estão, então o comportamento volta ao anterior.
-- Fora de propósito (decisão de negócio, ver PR): users (e a view users_public que depende dela),
-- catálogos de referência (cnaes, lead_sources, loss_reasons, badges, sla_rules, coop_sistemas,
-- disc_templates, interaction_templates, trigger_templates, commission_rules, portfolio_settings,
-- data_quality_audits), tabelas de configuração compartilhada (automations, alert_rules,
-- sales_cadences) e as de gamificação/carteira (user_goals, user_badges, activity_feed,
-- cadence_enrollments, company_cadences, sla_violations, territory_assignments).
--
-- Idempotente. Rollback (recria a leitura aberta; não recomendado):
--   CREATE POLICY <tabela>_read_authenticated ON public.<tabela> FOR SELECT TO authenticated USING (true);

DO $m$
DECLARE
  t text;
  tabelas text[] := ARRAY[
    'proposals', 'commissions', 'company_rfm_scores', 'customer_ownership_history',
    'customer_sdr_history', 'workspace_accounts', 'relationship_score_history',
    'churn_predictions', 'deal_velocity_analysis', 'deal_competitors', 'meetings',
    'reminders', 'scheduled_visits', 'sdr_alert_history', 'sdr_closer_assignments',
    'company_stakeholder_map'
  ];
BEGIN
  FOREACH t IN ARRAY tabelas LOOP
    IF to_regclass(format('public.%I', t)) IS NOT NULL THEN
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_read_authenticated', t);
    END IF;
  END LOOP;
END
$m$;
