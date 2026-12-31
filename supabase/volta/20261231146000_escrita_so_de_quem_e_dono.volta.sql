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

-- As regras de antes: o que a ida tirou (as regras largas de "todos" e as antigas de registros tecnicos)
-- e o que ela criou de fino sai; depois volta o texto que a ida registrou no seu DOWN. O que a base
-- de hoje nao tinha (ex.: email_logs_insert) nao volta: loja nova nao ganha regra que nunca teve.
DO $volta$
DECLARE
  r record;
BEGIN
  -- Regras que a ida criou (finas) ou tirou (economicas) e que a volta remove.
  FOR r IN SELECT * FROM (VALUES
    ('achievements', 'achievements_ver'), ('achievements', 'achievements_criar'), ('achievements', 'achievements_alterar'),
    ('badges', 'badges_ver'), ('badges', 'badges_criar'), ('badges', 'badges_alterar'),
    ('clients', 'clients_ver'), ('clients', 'clients_criar'), ('clients', 'clients_alterar'),
    ('competitors', 'competitors_ver'), ('competitors', 'competitors_criar'), ('competitors', 'competitors_alterar'),
    ('daily_challenges', 'daily_challenges_ver'), ('daily_challenges', 'daily_challenges_criar'), ('daily_challenges', 'daily_challenges_alterar'),
    ('deal_competitors', 'deal_competitors_ver'), ('deal_competitors', 'deal_competitors_criar'), ('deal_competitors', 'deal_competitors_alterar'),
    ('duplicate_candidates', 'duplicate_candidates_ver'), ('duplicate_candidates', 'duplicate_candidates_alterar'),
    ('inactivity_alerts', 'inactivity_alerts_ver'), ('inactivity_alerts', 'inactivity_alerts_alterar'),
    ('sales_tasks', 'sales_tasks_ver'), ('sales_tasks', 'sales_tasks_criar'), ('sales_tasks', 'sales_tasks_alterar'),
    ('weekly_challenges', 'weekly_challenges_ver'), ('weekly_challenges', 'weekly_challenges_criar'), ('weekly_challenges', 'weekly_challenges_alterar'),
    ('contact_report_overrides', 'contact_report_overrides_ver'), ('contact_report_overrides', 'contact_report_overrides_criar'), ('contact_report_overrides', 'contact_report_overrides_alterar'),
    ('email_logs', 'email_logs_select'), ('email_logs', 'email_logs_insert'),
    ('sync_log', 'sync_log_select'), ('sync_log', 'sync_log_insert'),
    ('guardrail_ml_logs', 'guardrail_ml_logs_select'), ('guardrail_ml_logs', 'guardrail_ml_logs_insert'),
    ('nlp_extractions', 'nlp_extractions_select'), ('nlp_extractions', 'nlp_extractions_insert'),
    ('ragas_scores', 'ragas_scores_select'), ('ragas_scores', 'ragas_scores_insert')
  ) AS x(tabela, regra)
  LOOP
    IF to_regclass('public.' || quote_ident(r.tabela)) IS NOT NULL THEN
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.regra, r.tabela);
    END IF;
  END LOOP;

  -- O que volta e so o que a base tem hoje como marca de ter sido a ida: as regras antigas de "todos"
  -- (dependem de a regra larga ainda existir). As regras antigas de registros tecnicos nao voltam:
  -- quem grava e o servidor, e a volta nunca reabre escrita para a pessoa logada.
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
    ('contact_report_overrides','Users can update report overrides','UPDATE','USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL)')
  ) AS p(tabela, regra, comando, resto)
  LOOP
    IF to_regclass('public.' || quote_ident(r.tabela)) IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM pg_policies
                        WHERE schemaname = 'public' AND tablename = r.tabela AND policyname = r.regra) THEN
      EXECUTE format('CREATE POLICY %I ON public.%I FOR %s TO authenticated %s', r.regra, r.tabela, r.comando, r.resto);
    END IF;
  END LOOP;
END $volta$;

-- A volta nao mexe em permissao de tabela. O que a ida revogou era so INSERT/UPDATE/DELETE, de
-- tabelas cujo dono e o proprio servico: o banco do Supabase pertence ao papel do servico e, nele,
-- revogar de "authenticated" nao tira nada, porque as permissoes vem do dono. Criar GRANT aqui
-- (era o que esta volta fazia) nao devolve estado nenhum e ainda abre escrita em producao, onde o
-- dono e outro papel. Permissao continua como esta; o dono decide em separado.

-- As funcoes da ida caem. fn_gestao_com_segundo_fator fica por ultimo: se outra migration
-- posterior ja a usa (ou as regras finas acima ainda a referenciam), o DROP recusa e o bloco
-- inteiro e desfeito, o que e o comportamento seguro.
DROP FUNCTION IF EXISTS public.fn_sales_tasks_guarda();
-- As regras que a ida trocou citam fn_contato_editavel e fn_gestao_com_segundo_fator; sem tira-las antes,
-- o DROP recusa (dependent_objects_still_exist) e a volta inteira e desfeita. A lista e a do DOWN da ida:
-- todas as tabelas do laco da ida (o laco roda em todas).
DO $tira$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['achievements', 'badges', 'clients', 'competitors', 'daily_challenges',
                           'deal_competitors', 'duplicate_candidates', 'inactivity_alerts', 'sales_tasks',
                           'weekly_challenges', 'contact_report_overrides'] LOOP
    IF to_regclass('public.' || quote_ident(t)) IS NOT NULL THEN
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_alterar', t);
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_criar', t);
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_ver', t);
    END IF;
  END LOOP;
END $tira$;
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