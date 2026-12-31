-- Volta de 20261231146000_escrita_so_de_quem_e_dono.
-- A ida cria fn_gestao_com_segundo_fator, fn_tenho_papel, as colunas created_by e as policies de escrita que usam
-- as duas funcoes. A volta derruba as policies novas, as policies antigas que a ida retirou voltam pelo nome da
-- ida, e so entao caem as colunas e as funcoes.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

-- Policies criadas pela ida.
DROP POLICY IF EXISTS competitors_ver ON public.competitors;
DROP POLICY IF EXISTS competitors_criar ON public.competitors;
DROP POLICY IF EXISTS competitors_alterar ON public.competitors;
DROP POLICY IF EXISTS deal_competitors_ver ON public.deal_competitors;
DROP POLICY IF EXISTS deal_competitors_criar ON public.deal_competitors;
DROP POLICY IF EXISTS deal_competitors_alterar ON public.deal_competitors;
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
DROP POLICY IF EXISTS duplicate_candidates_ver ON public.duplicate_candidates;
DROP POLICY IF EXISTS duplicate_candidates_alterar ON public.duplicate_candidates;
DROP POLICY IF EXISTS inactivity_alerts_ver ON public.inactivity_alerts;
DROP POLICY IF EXISTS inactivity_alerts_alterar ON public.inactivity_alerts;
DROP POLICY IF EXISTS contact_report_overrides_ver ON public.contact_report_overrides;
DROP POLICY IF EXISTS contact_report_overrides_criar ON public.contact_report_overrides;
DROP POLICY IF EXISTS contact_report_overrides_alterar ON public.contact_report_overrides;
DROP POLICY IF EXISTS sales_tasks_ver ON public.sales_tasks;
DROP POLICY IF EXISTS sales_tasks_criar ON public.sales_tasks;
DROP POLICY IF EXISTS sales_tasks_alterar ON public.sales_tasks;

-- O que a ida retirou volta com o nome anterior.
DO $g$ BEGIN
  IF to_regclass('public.achievements') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY achievements_all ON public.achievements FOR ALL TO authenticated USING (true) WITH CHECK (true)';
  END IF;
  IF to_regclass('public.badges') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY badges_all ON public.badges FOR ALL TO authenticated USING (true) WITH CHECK (true)';
  END IF;
  IF to_regclass('public.daily_challenges') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY daily_challenges_all ON public.daily_challenges FOR ALL TO authenticated USING (true) WITH CHECK (true)';
  END IF;
  IF to_regclass('public.weekly_challenges') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY challenges_all ON public.weekly_challenges FOR ALL TO authenticated USING (true) WITH CHECK (true)';
  END IF;
  IF to_regclass('public.duplicate_candidates') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY duplicate_candidates_all ON public.duplicate_candidates FOR ALL TO authenticated USING (true) WITH CHECK (true)';
  END IF;
  IF to_regclass('public.inactivity_alerts') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY inactivity_alerts_all ON public.inactivity_alerts FOR ALL TO authenticated USING (true) WITH CHECK (true)';
  END IF;
  IF to_regclass('public.deal_competitors') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY deal_competitors_all ON public.deal_competitors FOR ALL TO authenticated USING (true) WITH CHECK (true)';
  END IF;
  IF to_regclass('public.contact_report_overrides') IS NOT NULL THEN
    EXECUTE 'CREATE POLICY "Users can view report overrides" ON public.contact_report_overrides FOR SELECT TO authenticated USING (true)';
    EXECUTE 'CREATE POLICY "Users can insert report overrides" ON public.contact_report_overrides FOR INSERT TO authenticated WITH CHECK (true)';
    EXECUTE 'CREATE POLICY "Users can update report overrides" ON public.contact_report_overrides FOR UPDATE TO authenticated USING (true) WITH CHECK (true)';
  END IF;
END $g$;

-- As policies de fallback (nome_all) nao existem na producao; retira-las devolve o estado de antes.
DO $g$ DECLARE r record; BEGIN
  FOR r IN SELECT tablename, policyname FROM pg_policies
            WHERE schemaname='public' AND policyname ~ '_all$'
              AND tablename IN ('achievements','badges','daily_challenges','weekly_challenges',
                                'duplicate_candidates','inactivity_alerts','deal_competitors')
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename); END LOOP;
  IF to_regclass('public.contact_report_overrides') IS NOT NULL THEN
    DROP POLICY IF EXISTS "Users can view report overrides" ON public.contact_report_overrides;
    DROP POLICY IF EXISTS "Users can insert report overrides" ON public.contact_report_overrides;
    DROP POLICY IF EXISTS "Users can update report overrides" ON public.contact_report_overrides;
  END IF;
END $g$;

-- A policy de criacao aponta para created_by; ela sai antes da coluna.
DROP POLICY IF EXISTS sales_tasks_criar ON public.sales_tasks;
DROP POLICY IF EXISTS clients_criar ON public.clients;

-- Qualquer policy que ainda cite created_by sai antes de a coluna cair.
DO $g$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT tablename, policyname FROM pg_policies
     WHERE schemaname='public' AND (coalesce(qual,'') LIKE '%created_by%' OR coalesce(with_check,'') LIKE '%created_by%')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $g$;

-- Gatilho que cite created_by sai antes da coluna (o de guarda de sales_tasks e um deles).
DO $g$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT c.relname AS tabela, g.tgname AS gatilho
      FROM pg_trigger g
      JOIN pg_class c ON c.oid = g.tgrelid
     WHERE NOT g.tgisinternal
       AND c.relnamespace = 'public'::regnamespace
       AND pg_get_triggerdef(g.oid) LIKE '%created_by%'
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', r.gatilho, r.tabela);
  END LOOP;
END $g$;

DO $g$ BEGIN
  IF to_regclass('public.sales_tasks') IS NOT NULL THEN
    EXECUTE 'ALTER TABLE public.sales_tasks ADD COLUMN IF NOT EXISTS created_by uuid';
  END IF;
  IF to_regclass('public.clients') IS NOT NULL THEN
    EXECUTE 'ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS created_by uuid';
  END IF;
  IF to_regclass('public.competitors') IS NOT NULL THEN
    EXECUTE 'ALTER TABLE public.competitors ADD COLUMN IF NOT EXISTS created_by uuid';
  END IF;
END $g$;

-- A coluna created_by volta (a ida a criou) e, com ela, o gatilho de guarda que a vigiava.
DO $g$ BEGIN
  IF to_regclass('public.sales_tasks') IS NOT NULL
     AND to_regprocedure('public.fn_sales_tasks_guarda()') IS NOT NULL
     AND EXISTS (SELECT 1 FROM information_schema.columns
                  WHERE table_schema='public' AND table_name='sales_tasks' AND column_name='created_by') THEN
    DROP TRIGGER IF EXISTS trg_sales_tasks_guarda ON public.sales_tasks;
    CREATE TRIGGER trg_sales_tasks_guarda
      AFTER INSERT OR UPDATE OF created_by, salesperson_id, client_id ON public.sales_tasks
      FOR EACH ROW EXECUTE FUNCTION public.fn_sales_tasks_guarda();
  END IF;
END $g$;

DROP FUNCTION IF EXISTS public.fn_tenho_papel();
DROP FUNCTION IF EXISTS public.fn_gestao_com_segundo_fator();

COMMIT;
