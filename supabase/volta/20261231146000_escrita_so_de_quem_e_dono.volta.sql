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
      -- So devolve a regra larga quando as quatro finas da ida estao presentes: e a marca de
      -- que a ida trocou mesmo estas regras aqui. Se a tabela ja foi migrada por fora, deixa
      -- como esta -- desfazer nunca alarga permissao.
      IF (SELECT count(*) FROM pg_policies
           WHERE schemaname = 'public' AND tablename = r.tabela
             AND policyname IN (r.tabela || '_ver', r.tabela || '_criar', r.tabela || '_alterar',
                                r.tabela || '_servico', r.tabela || '_leitura')) = 4 THEN
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_ver', r.tabela);
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_criar', r.tabela);
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_alterar', r.tabela);
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_servico', r.tabela);
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_leitura', r.tabela);
        EXECUTE format('CREATE POLICY %I ON public.%I FOR %s TO authenticated %s', r.regra, r.tabela, r.comando, r.resto);
      ELSIF (SELECT count(*) FROM pg_policies
              WHERE schemaname = 'public' AND tablename = r.tabela
                AND policyname IN (r.tabela || '_ver', r.tabela || '_criar', r.tabela || '_alterar')) = 3 THEN
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_ver', r.tabela);
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_criar', r.tabela);
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.tabela || '_alterar', r.tabela);
        EXECUTE format('CREATE POLICY %I ON public.%I FOR %s TO authenticated %s', r.regra, r.tabela, r.comando, r.resto);
      END IF;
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

-- As funcoes da ida caem. fn_gestao_com_segundo_fator fica por ultimo: se outra migration
-- posterior ja a usa (ou as regras finas acima ainda a referenciam), o DROP recusa e o bloco
-- inteiro e desfeito, o que e o comportamento seguro.
DROP FUNCTION IF EXISTS public.fn_sales_tasks_guarda();
DROP FUNCTION IF EXISTS public.fn_contato_editavel(uuid);
DROP FUNCTION IF EXISTS public.fn_tenho_papel();
DO $fn_gestao$
BEGIN
  BEGIN
    DROP FUNCTION IF EXISTS public.fn_gestao_com_segundo_fator();
  EXCEPTION WHEN dependent_objects_still_exist THEN
    RAISE NOTICE 'fn_gestao_com_segundo_fator mantida: ainda e usada por regra ou funcao posterior';
  END;
END $fn_gestao$;

COMMIT;