-- Guarda: tabelas de negócio não podem ter policy de SELECT aberta (USING true) para authenticated.
-- Classe : GUARD (CI: psql -v ON_ERROR_STOP=1 -f tests/rls/leitura_aberta_tabelas_de_negocio.sql)
-- Saída  : 0 = ok; exceção = regressão. Veja supabase/migrations/20261207160000_rls_remove_leitura_aberta_tabelas_de_negocio.sql.
\set ON_ERROR_STOP on

\echo 'TEST: tabelas de negócio sem SELECT aberto para authenticated'
DO $$
DECLARE
  t text;
  abertas text;
  tabelas text[] := ARRAY[
    'proposals', 'commissions', 'company_rfm_scores', 'customer_ownership_history',
    'customer_sdr_history', 'workspace_accounts', 'relationship_score_history',
    'churn_predictions', 'deal_velocity_analysis', 'deal_competitors', 'meetings',
    'reminders', 'scheduled_visits', 'sdr_alert_history', 'sdr_closer_assignments',
    'company_stakeholder_map'
  ];
BEGIN
  FOREACH t IN ARRAY tabelas LOOP
    IF to_regclass(format('public.%I', t)) IS NULL THEN
      CONTINUE;
    END IF;
    SELECT string_agg(p.policyname, ', ') INTO abertas
      FROM pg_policies p
     WHERE p.schemaname = 'public' AND p.tablename = t
       AND p.cmd IN ('SELECT', 'ALL')
       AND p.qual = 'true'
       AND ('authenticated' = ANY (p.roles) OR 'public' = ANY (p.roles));
    IF abertas IS NOT NULL THEN
      RAISE EXCEPTION 'public.%: SELECT aberto (USING true) para usuário logado: %', t, abertas;
    END IF;
  END LOOP;
  RAISE NOTICE 'ok';
END $$;
