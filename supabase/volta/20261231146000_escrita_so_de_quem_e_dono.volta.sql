-- Volta de 20261231146000_escrita_so_de_quem_e_dono.
--
-- A ida troca quinze regras de linha por quinze mais finas, cria fn_gestao_com_segundo_fator,
-- fn_tenho_papel, fn_contato_editavel e fn_sales_tasks_guarda, poe created_by em tres tabelas e
-- tira permissoes de escrita das tabelas de registros tecnicos.
--
-- Esta volta devolve aquilo: o gatilho de guarda e as tres funcoes caem, as permissoes voltam.
-- created_by FICA (a ida escreve dado nele; o DOWN da ida tambem manda ficar).
--
-- As regras de linha voltam pelo DOWN da propria ida, mas so nas tabelas onde a base de antes
-- ainda as tem. Nas outras, a ida ja rodou antes e elas nao voltam: devolver ali uma regra larga
-- (IS NOT NULL) alargaria a permissao, e desfazer nunca pode alargar.
--
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

-- O que a ida criou cai.
DROP TRIGGER IF EXISTS trg_sales_tasks_guarda ON public.sales_tasks;
DROP POLICY IF EXISTS sales_tasks_ver ON public.sales_tasks;
DROP POLICY IF EXISTS sales_tasks_criar ON public.sales_tasks;
DROP POLICY IF EXISTS sales_tasks_alterar ON public.sales_tasks;
DROP POLICY IF EXISTS clients_ver ON public.clients;
DROP POLICY IF EXISTS clients_criar ON public.clients;
DROP POLICY IF EXISTS clients_alterar ON public.clients;
DROP POLICY IF EXISTS competitors_ver ON public.competitors;
DROP POLICY IF EXISTS competitors_criar ON public.competitors;
DROP POLICY IF EXISTS competitors_alterar ON public.competitors;
DROP POLICY IF EXISTS deal_competitors_ver ON public.deal_competitors;
DROP POLICY IF EXISTS deal_competitors_criar ON public.deal_competitors;
DROP POLICY IF EXISTS deal_competitors_alterar ON public.deal_competitors;
DROP POLICY IF EXISTS duplicate_candidates_ver ON public.duplicate_candidates;
DROP POLICY IF EXISTS duplicate_candidates_alterar ON public.duplicate_candidates;
DROP POLICY IF EXISTS inactivity_alerts_ver ON public.inactivity_alerts;
DROP POLICY IF EXISTS inactivity_alerts_alterar ON public.inactivity_alerts;
DROP POLICY IF EXISTS contact_report_overrides_ver ON public.contact_report_overrides;
DROP POLICY IF EXISTS contact_report_overrides_criar ON public.contact_report_overrides;
DROP POLICY IF EXISTS contact_report_overrides_alterar ON public.contact_report_overrides;
DROP POLICY IF EXISTS achievements_ver ON public.achievements;
DROP POLICY IF EXISTS achievements_criar ON public.achievements;
DROP POLICY IF EXISTS achievements_alterar ON public.achievements;
DROP POLICY IF EXISTS badges_ver ON public.badges;
DROP POLICY IF EXISTS badges_criar ON public.badges;
DROP POLICY IF EXISTS badges_alterar ON public.badges;
DROP POLICY IF EXISTS daily_challenges_ver ON public.daily_challenges;
DROP POLICY IF EXISTS daily_challenges_criar ON public.daily_challenges;
DROP POLICY IF EXISTS daily_challenges_alterar ON public.daily_challenges;
DROP POLICY IF EXISTS weekly_challenges_ver ON public.weekly_challenges;
DROP POLICY IF EXISTS weekly_challenges_criar ON public.weekly_challenges;
DROP POLICY IF EXISTS weekly_challenges_alterar ON public.weekly_challenges;
DROP POLICY IF EXISTS email_logs_select ON public.email_logs;
DROP POLICY IF EXISTS sync_log_select ON public.sync_log;
DROP POLICY IF EXISTS guardrail_ml_logs_select ON public.guardrail_ml_logs;
DROP POLICY IF EXISTS nlp_extractions_select ON public.nlp_extractions;
DROP POLICY IF EXISTS ragas_scores_select ON public.ragas_scores;

-- As regras de antes voltam pelo nome e pelo texto que a ida registrou no seu DOWN.
DO $volta$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT * FROM (VALUES
    ('achievements','achievements_all','ALL',   'USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('badges','badges_all','ALL',               'USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('clients','clients_all','ALL',             'USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('competitors','competitors_all','ALL',     'USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('daily_challenges','daily_challenges_all','ALL','USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('deal_competitors','deal_competitors_all','ALL','USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('duplicate_candidates','duplicate_candidates_all','ALL','USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('inactivity_alerts','inactivity_alerts_all','ALL','USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('sales_tasks','sales_tasks_all','ALL',     'USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('weekly_challenges','challenges_all','ALL','USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('badges','badges_admin_all','ALL',         'USING (public.has_role(auth.uid(), ''admin''::public.app_role)) WITH CHECK (public.has_role(auth.uid(), ''admin''::public.app_role))'),
    ('deal_competitors','deal_competitors_admin_all','ALL','USING (public.has_role(auth.uid(), ''admin''::public.app_role)) WITH CHECK (public.has_role(auth.uid(), ''admin''::public.app_role))'),
    ('badges','badges_read_authenticated','SELECT','USING (true)'),
    ('contact_report_overrides','Users can view report overrides','SELECT','USING ((SELECT auth.uid()) IS NOT NULL)'),
    ('contact_report_overrides','Users can insert report overrides','INSERT','WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('contact_report_overrides','Users can update report overrides','UPDATE','USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('email_logs','email_logs_select','SELECT','USING ((SELECT auth.uid()) IS NOT NULL)'),
    ('email_logs','email_logs_insert','INSERT','WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('sync_log','sync_log_select','SELECT','USING ((SELECT auth.uid()) IS NOT NULL)'),
    ('sync_log','sync_log_insert','INSERT','WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('guardrail_ml_logs','guardrail_ml_logs_select','SELECT','USING ((SELECT auth.uid()) IS NOT NULL)'),
    ('guardrail_ml_logs','guardrail_ml_logs_insert','INSERT','WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('nlp_extractions','nlp_extractions_select','SELECT','USING ((SELECT auth.uid()) IS NOT NULL)'),
    ('nlp_extractions','nlp_extractions_insert','INSERT','WITH CHECK ((SELECT auth.uid()) IS NOT NULL)'),
    ('ragas_scores','ragas_scores_select','SELECT','USING ((SELECT auth.uid()) IS NOT NULL)'),
    ('ragas_scores','ragas_scores_insert','INSERT','WITH CHECK ((SELECT auth.uid()) IS NOT NULL)')
  ) AS p(tabela, regra, comando, resto)
  LOOP
    IF to_regclass('public.' || quote_ident(r.tabela)) IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM pg_policies
                        WHERE schemaname = 'public' AND tablename = r.tabela AND policyname = r.regra) THEN
      EXECUTE format('CREATE POLICY %I ON public.%I FOR %s TO authenticated %s', r.regra, r.tabela, r.comando, r.resto);
    END IF;
  END LOOP;
END $volta$;

-- As permissoes de escrita que a ida tirou.
DO $perm$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['sales_tasks','clients','competitors','deal_competitors','achievements','badges',
                           'daily_challenges','weekly_challenges','duplicate_candidates','inactivity_alerts',
                           'contact_report_overrides','email_logs','sync_log','guardrail_ml_logs',
                           'nlp_extractions','ragas_scores'] LOOP
    IF to_regclass('public.' || quote_ident(t)) IS NOT NULL THEN
      EXECUTE format('GRANT INSERT, UPDATE, DELETE ON TABLE public.%I TO authenticated', t);
    END IF;
  END LOOP;
END $perm$;

-- As funcoes da ida caem.
DROP FUNCTION IF EXISTS public.fn_sales_tasks_guarda();
DROP FUNCTION IF EXISTS public.fn_contato_editavel(uuid);
DROP FUNCTION IF EXISTS public.fn_tenho_papel();
DROP FUNCTION IF EXISTS public.fn_gestao_com_segundo_fator();

COMMIT;