-- Quem altera o quê em tarefas de venda, clientes avulsos, concorrentes, desafios, alertas e registros técnicos.
--
--   * Tarefas de venda e clientes avulsos: cada pessoa vê e altera os seus; a gestão vê e altera todos. Passa a existir created_by.
--   * Concorrentes: todos leem; cria quem tem papel; altera quem criou ou a gestão.
--   * Desafios, conquistas e selos: todos leem; só a gestão altera.
--   * Concorrente do negócio, alerta de inatividade e ajuste do relatório do contato seguem o dono do negócio ou do contato.
--   * Candidatos a duplicado: administrador, gestor e Inteligência Comercial, como a fila de revisão.
--   * Registros técnicos (e-mail, sincronização, IA): só o servidor grava; só a gestão lê.
--   * Ninguém apaga pela tela: nenhuma tela usa, e a exclusão nessas telas é marcada com motivo.
-- Gestão = gestor, ou administrador com segundo fator. O servidor segue igual. Nenhuma linha muda.

SET lock_timeout TO '5s';

CREATE OR REPLACE FUNCTION public.fn_gestao_com_segundo_fator()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT public.has_role(auth.uid(), 'manager'::public.app_role)
      OR (public.has_role(auth.uid(), 'admin'::public.app_role) AND coalesce(auth.jwt()->>'aal', '') = 'aal2')
$fn$;

CREATE OR REPLACE FUNCTION public.fn_tenho_papel()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$ SELECT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid()) $fn$;

-- Contato que esta pessoa pode editar: dela, da carteira, recebido do dono atual com permissão de editar, ou da gestão. A leitura já é a da RLS.
CREATE OR REPLACE FUNCTION public.fn_contato_editavel(p_contact_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = p_contact_id AND c.deleted_at IS NULL
    AND (c.user_id = auth.uid() OR c.company_id IN (SELECT public.fn_carteira_minhas_empresas()) OR public.fn_gestao_com_segundo_fator()
         OR EXISTS (SELECT 1 FROM public.user_contacts_link l WHERE l.contact_id = c.id AND l.user_id = auth.uid() AND l.shared_by = c.user_id AND l.permission IN ('edit', 'admin'))))
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_gestao_com_segundo_fator()', 'fn_tenho_papel()', 'fn_contato_editavel(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated, service_role', f);
  END LOOP;
END $acl$;

-- O ADD COLUMN IF NOT EXISTS nao vale para coluna que ja existe: em sales_tasks a
-- coluna nasceu sem default (20260321125738), e so o IF NOT EXISTS deixava o INSERT
-- do dono cair na regra de linha. O SET DEFAULT vale nos dois casos.
ALTER TABLE public.sales_tasks ADD COLUMN IF NOT EXISTS created_by uuid DEFAULT auth.uid();
ALTER TABLE public.sales_tasks ALTER COLUMN created_by SET DEFAULT auth.uid();
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS created_by uuid DEFAULT auth.uid();
ALTER TABLE public.clients ALTER COLUMN created_by SET DEFAULT auth.uid();
ALTER TABLE public.competitors ADD COLUMN IF NOT EXISTS created_by uuid DEFAULT auth.uid();
ALTER TABLE public.competitors ALTER COLUMN created_by SET DEFAULT auth.uid();

-- ── tarefas de venda e clientes avulsos ──
DROP POLICY IF EXISTS sales_tasks_all ON public.sales_tasks;
DROP POLICY IF EXISTS sales_tasks_ver ON public.sales_tasks;
CREATE POLICY sales_tasks_ver ON public.sales_tasks FOR SELECT TO authenticated
  USING (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator())
         OR salesperson_id IN (SELECT s.id FROM public.salespeople s WHERE s.auth_user_id = (SELECT auth.uid())));
DROP POLICY IF EXISTS sales_tasks_criar ON public.sales_tasks;
CREATE POLICY sales_tasks_criar ON public.sales_tasks FOR INSERT TO authenticated
  WITH CHECK (created_by = (SELECT auth.uid()) AND (SELECT public.fn_tenho_papel())
              AND (salesperson_id IS NULL OR (SELECT public.fn_gestao_com_segundo_fator())
                   OR salesperson_id IN (SELECT s.id FROM public.salespeople s WHERE s.auth_user_id = (SELECT auth.uid()))));
DROP POLICY IF EXISTS sales_tasks_alterar ON public.sales_tasks;
CREATE POLICY sales_tasks_alterar ON public.sales_tasks FOR UPDATE TO authenticated
  USING (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator())
         OR salesperson_id IN (SELECT s.id FROM public.salespeople s WHERE s.auth_user_id = (SELECT auth.uid())))
  WITH CHECK (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator())
         OR salesperson_id IN (SELECT s.id FROM public.salespeople s WHERE s.auth_user_id = (SELECT auth.uid())));

-- O que a regra de linha não enxerga (o valor de antes e o cliente apontado): fora da gestão, ninguém troca quem criou a tarefa,
-- entrega a outro vendedor, nem aponta para um cliente que não vê. Trocar o que já estava é que conta; o resto da tarefa segue livre.
CREATE OR REPLACE FUNCTION public.fn_sales_tasks_guarda()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_novo boolean := TG_OP = 'INSERT';
BEGIN
  IF current_user <> 'authenticated' OR public.fn_gestao_com_segundo_fator() THEN
    RETURN NEW;
  END IF;
  IF NOT v_novo AND NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'Quem criou a tarefa não muda' USING ERRCODE = '42501';
  END IF;
  IF NEW.salesperson_id IS NOT NULL AND (v_novo OR NEW.salesperson_id IS DISTINCT FROM OLD.salesperson_id)
     AND NOT EXISTS (SELECT 1 FROM public.salespeople s WHERE s.id = NEW.salesperson_id AND s.auth_user_id = auth.uid()) THEN
    RAISE EXCEPTION 'Só a gestão passa a tarefa a outro vendedor' USING ERRCODE = '42501';
  END IF;
  -- a leitura de clients é a da própria pessoa: o que ela não vê, não existe aqui
  IF NEW.client_id IS NOT NULL AND (v_novo OR NEW.client_id IS DISTINCT FROM OLD.client_id)
     AND NOT EXISTS (SELECT 1 FROM public.clients c WHERE c.id = NEW.client_id) THEN
    RAISE EXCEPTION 'Escolha um cliente seu para a tarefa' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_sales_tasks_guarda() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_sales_tasks_guarda() TO service_role;
DROP TRIGGER IF EXISTS trg_sales_tasks_guarda ON public.sales_tasks;
CREATE TRIGGER trg_sales_tasks_guarda BEFORE INSERT OR UPDATE OF created_by, salesperson_id, client_id ON public.sales_tasks
  FOR EACH ROW EXECUTE FUNCTION public.fn_sales_tasks_guarda();

DROP POLICY IF EXISTS clients_all ON public.clients;
DROP POLICY IF EXISTS clients_ver ON public.clients;
-- quem recebeu uma tarefa vê o cliente dela (a regra de sales_tasks decide quais tarefas a pessoa vê)
CREATE POLICY clients_ver ON public.clients FOR SELECT TO authenticated
  USING (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator())
         OR EXISTS (SELECT 1 FROM public.sales_tasks t WHERE t.client_id = clients.id));
DROP POLICY IF EXISTS clients_criar ON public.clients;
CREATE POLICY clients_criar ON public.clients FOR INSERT TO authenticated
  WITH CHECK (created_by = (SELECT auth.uid()) AND (SELECT public.fn_tenho_papel()));
DROP POLICY IF EXISTS clients_alterar ON public.clients;
CREATE POLICY clients_alterar ON public.clients FOR UPDATE TO authenticated
  USING (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator()))
  WITH CHECK (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator()));

-- ── concorrentes ──
DROP POLICY IF EXISTS competitors_all ON public.competitors;
DROP POLICY IF EXISTS competitors_ver ON public.competitors;
CREATE POLICY competitors_ver ON public.competitors FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS competitors_criar ON public.competitors;
CREATE POLICY competitors_criar ON public.competitors FOR INSERT TO authenticated
  WITH CHECK (created_by = (SELECT auth.uid()) AND (SELECT public.fn_tenho_papel()));
DROP POLICY IF EXISTS competitors_alterar ON public.competitors;
CREATE POLICY competitors_alterar ON public.competitors FOR UPDATE TO authenticated
  USING (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator()))
  WITH CHECK (created_by = (SELECT auth.uid()) OR (SELECT public.fn_gestao_com_segundo_fator()));

DROP POLICY IF EXISTS deal_competitors_all ON public.deal_competitors;
DROP POLICY IF EXISTS deal_competitors_admin_all ON public.deal_competitors;
DROP POLICY IF EXISTS deal_competitors_ver ON public.deal_competitors;
CREATE POLICY deal_competitors_ver ON public.deal_competitors FOR SELECT TO authenticated
  USING ((SELECT public.fn_gestao_com_segundo_fator()) OR EXISTS (SELECT 1 FROM public.deals d WHERE d.id = deal_id));
DROP POLICY IF EXISTS deal_competitors_criar ON public.deal_competitors;
CREATE POLICY deal_competitors_criar ON public.deal_competitors FOR INSERT TO authenticated
  WITH CHECK ((SELECT public.fn_gestao_com_segundo_fator()) OR EXISTS (SELECT 1 FROM public.deals d WHERE d.id = deal_id AND d.user_id = (SELECT auth.uid())));
DROP POLICY IF EXISTS deal_competitors_alterar ON public.deal_competitors;
CREATE POLICY deal_competitors_alterar ON public.deal_competitors FOR UPDATE TO authenticated
  USING ((SELECT public.fn_gestao_com_segundo_fator()) OR EXISTS (SELECT 1 FROM public.deals d WHERE d.id = deal_id AND d.user_id = (SELECT auth.uid())))
  WITH CHECK ((SELECT public.fn_gestao_com_segundo_fator()) OR EXISTS (SELECT 1 FROM public.deals d WHERE d.id = deal_id AND d.user_id = (SELECT auth.uid())));

-- ── desafios, conquistas e selos ──
DROP POLICY IF EXISTS achievements_all ON public.achievements;
DROP POLICY IF EXISTS badges_all ON public.badges;
DROP POLICY IF EXISTS badges_admin_all ON public.badges;
DROP POLICY IF EXISTS badges_read_authenticated ON public.badges;
DROP POLICY IF EXISTS daily_challenges_all ON public.daily_challenges;
DROP POLICY IF EXISTS challenges_all ON public.weekly_challenges;
DO $jogo$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['achievements', 'badges', 'daily_challenges', 'weekly_challenges'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_ver', t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO authenticated USING (true)', t || '_ver', t);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_criar', t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR INSERT TO authenticated WITH CHECK ((SELECT public.fn_gestao_com_segundo_fator()))', t || '_criar', t);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_alterar', t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR UPDATE TO authenticated USING ((SELECT public.fn_gestao_com_segundo_fator())) WITH CHECK ((SELECT public.fn_gestao_com_segundo_fator()))', t || '_alterar', t);
  END LOOP;
END $jogo$;

-- ── duplicados, inatividade e relatório do contato ──
DROP POLICY IF EXISTS duplicate_candidates_all ON public.duplicate_candidates;
DROP POLICY IF EXISTS duplicate_candidates_ver ON public.duplicate_candidates;
CREATE POLICY duplicate_candidates_ver ON public.duplicate_candidates FOR SELECT TO authenticated USING ((SELECT public.fn_pode_ver_reprovadas_ic()));
DROP POLICY IF EXISTS duplicate_candidates_alterar ON public.duplicate_candidates;
CREATE POLICY duplicate_candidates_alterar ON public.duplicate_candidates FOR UPDATE TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic())) WITH CHECK ((SELECT public.fn_pode_ver_reprovadas_ic()));

DROP POLICY IF EXISTS inactivity_alerts_all ON public.inactivity_alerts;
DROP POLICY IF EXISTS inactivity_alerts_ver ON public.inactivity_alerts;
CREATE POLICY inactivity_alerts_ver ON public.inactivity_alerts FOR SELECT TO authenticated
  USING ((SELECT public.fn_gestao_com_segundo_fator()) OR company_id IN (SELECT public.fn_carteira_minhas_empresas())
         OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_id));
DROP POLICY IF EXISTS inactivity_alerts_alterar ON public.inactivity_alerts;
CREATE POLICY inactivity_alerts_alterar ON public.inactivity_alerts FOR UPDATE TO authenticated
  USING ((SELECT public.fn_gestao_com_segundo_fator()) OR company_id IN (SELECT public.fn_carteira_minhas_empresas()) OR public.fn_contato_editavel(contact_id))
  WITH CHECK ((SELECT public.fn_gestao_com_segundo_fator()) OR company_id IN (SELECT public.fn_carteira_minhas_empresas()) OR public.fn_contato_editavel(contact_id));

DROP POLICY IF EXISTS "Users can view report overrides" ON public.contact_report_overrides;
DROP POLICY IF EXISTS "Users can insert report overrides" ON public.contact_report_overrides;
DROP POLICY IF EXISTS "Users can update report overrides" ON public.contact_report_overrides;
DROP POLICY IF EXISTS contact_report_overrides_ver ON public.contact_report_overrides;
CREATE POLICY contact_report_overrides_ver ON public.contact_report_overrides FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_id));
DROP POLICY IF EXISTS contact_report_overrides_criar ON public.contact_report_overrides;
CREATE POLICY contact_report_overrides_criar ON public.contact_report_overrides FOR INSERT TO authenticated WITH CHECK (public.fn_contato_editavel(contact_id));
DROP POLICY IF EXISTS contact_report_overrides_alterar ON public.contact_report_overrides;
CREATE POLICY contact_report_overrides_alterar ON public.contact_report_overrides FOR UPDATE TO authenticated
  USING (public.fn_contato_editavel(contact_id)) WITH CHECK (public.fn_contato_editavel(contact_id));

-- ── registros técnicos: só o servidor grava ──
DO $registros$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['email_logs', 'sync_log', 'guardrail_ml_logs', 'nlp_extractions', 'ragas_scores'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_insert', t);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_select', t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO authenticated USING ((SELECT public.fn_eh_gestor_ou_admin()))', t || '_select', t);
    EXECUTE format('REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON TABLE public.%I FROM anon, authenticated', t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['sales_tasks', 'clients', 'competitors', 'deal_competitors', 'achievements', 'badges', 'daily_challenges', 'weekly_challenges',
    'duplicate_candidates', 'inactivity_alerts', 'contact_report_overrides'] LOOP
    EXECUTE format('REVOKE DELETE, TRUNCATE ON TABLE public.%I FROM anon, authenticated', t);
  END LOOP;
  REVOKE INSERT ON TABLE public.duplicate_candidates, public.inactivity_alerts FROM anon, authenticated;
END $registros$;

RESET lock_timeout;

-- DOWN MIGRATION (manual, testada: devolve as regras e as permissões que valiam em produção em 28/12/2026). created_by fica, com o dado.
-- DROP TRIGGER IF EXISTS trg_sales_tasks_guarda ON public.sales_tasks;
-- DROP POLICY IF EXISTS sales_tasks_ver ON public.sales_tasks;
-- DROP POLICY IF EXISTS sales_tasks_criar ON public.sales_tasks;
-- DROP POLICY IF EXISTS sales_tasks_alterar ON public.sales_tasks;
-- DROP POLICY IF EXISTS clients_ver ON public.clients;
-- DROP POLICY IF EXISTS clients_criar ON public.clients;
-- DROP POLICY IF EXISTS clients_alterar ON public.clients;
-- DROP POLICY IF EXISTS competitors_ver ON public.competitors;
-- DROP POLICY IF EXISTS competitors_criar ON public.competitors;
-- DROP POLICY IF EXISTS competitors_alterar ON public.competitors;
-- DROP POLICY IF EXISTS deal_competitors_ver ON public.deal_competitors;
-- DROP POLICY IF EXISTS deal_competitors_criar ON public.deal_competitors;
-- DROP POLICY IF EXISTS deal_competitors_alterar ON public.deal_competitors;
-- DROP POLICY IF EXISTS duplicate_candidates_ver ON public.duplicate_candidates;
-- DROP POLICY IF EXISTS duplicate_candidates_alterar ON public.duplicate_candidates;
-- DROP POLICY IF EXISTS inactivity_alerts_ver ON public.inactivity_alerts;
-- DROP POLICY IF EXISTS inactivity_alerts_alterar ON public.inactivity_alerts;
-- DROP POLICY IF EXISTS contact_report_overrides_ver ON public.contact_report_overrides;
-- DROP POLICY IF EXISTS contact_report_overrides_criar ON public.contact_report_overrides;
-- DROP POLICY IF EXISTS contact_report_overrides_alterar ON public.contact_report_overrides;
-- DROP POLICY IF EXISTS achievements_ver ON public.achievements;
-- DROP POLICY IF EXISTS achievements_criar ON public.achievements;
-- DROP POLICY IF EXISTS achievements_alterar ON public.achievements;
-- DROP POLICY IF EXISTS badges_ver ON public.badges;
-- DROP POLICY IF EXISTS badges_criar ON public.badges;
-- DROP POLICY IF EXISTS badges_alterar ON public.badges;
-- DROP POLICY IF EXISTS daily_challenges_ver ON public.daily_challenges;
-- DROP POLICY IF EXISTS daily_challenges_criar ON public.daily_challenges;
-- DROP POLICY IF EXISTS daily_challenges_alterar ON public.daily_challenges;
-- DROP POLICY IF EXISTS weekly_challenges_ver ON public.weekly_challenges;
-- DROP POLICY IF EXISTS weekly_challenges_criar ON public.weekly_challenges;
-- DROP POLICY IF EXISTS weekly_challenges_alterar ON public.weekly_challenges;
-- DROP POLICY IF EXISTS email_logs_select ON public.email_logs;
-- DROP POLICY IF EXISTS sync_log_select ON public.sync_log;
-- DROP POLICY IF EXISTS guardrail_ml_logs_select ON public.guardrail_ml_logs;
-- DROP POLICY IF EXISTS nlp_extractions_select ON public.nlp_extractions;
-- DROP POLICY IF EXISTS ragas_scores_select ON public.ragas_scores;
-- CREATE POLICY achievements_all ON public.achievements FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY badges_all ON public.badges FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY clients_all ON public.clients FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY competitors_all ON public.competitors FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY daily_challenges_all ON public.daily_challenges FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY deal_competitors_all ON public.deal_competitors FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY duplicate_candidates_all ON public.duplicate_candidates FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY inactivity_alerts_all ON public.inactivity_alerts FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY sales_tasks_all ON public.sales_tasks FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY challenges_all ON public.weekly_challenges FOR ALL TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY badges_admin_all ON public.badges FOR ALL TO authenticated USING (public.has_role(auth.uid(), 'admin'::public.app_role)) WITH CHECK (public.has_role(auth.uid(), 'admin'::public.app_role));
-- CREATE POLICY deal_competitors_admin_all ON public.deal_competitors FOR ALL TO authenticated USING (public.has_role(auth.uid(), 'admin'::public.app_role)) WITH CHECK (public.has_role(auth.uid(), 'admin'::public.app_role));
-- CREATE POLICY badges_read_authenticated ON public.badges FOR SELECT TO authenticated USING (true);
-- CREATE POLICY "Users can view report overrides" ON public.contact_report_overrides FOR SELECT TO authenticated USING ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY "Users can insert report overrides" ON public.contact_report_overrides FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY "Users can update report overrides" ON public.contact_report_overrides FOR UPDATE TO authenticated USING ((SELECT auth.uid()) IS NOT NULL) WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY email_logs_select ON public.email_logs FOR SELECT TO authenticated USING ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY email_logs_insert ON public.email_logs FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY sync_log_select ON public.sync_log FOR SELECT TO authenticated USING ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY sync_log_insert ON public.sync_log FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY guardrail_ml_logs_select ON public.guardrail_ml_logs FOR SELECT TO authenticated USING ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY guardrail_ml_logs_insert ON public.guardrail_ml_logs FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY nlp_extractions_select ON public.nlp_extractions FOR SELECT TO authenticated USING ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY nlp_extractions_insert ON public.nlp_extractions FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY ragas_scores_select ON public.ragas_scores FOR SELECT TO authenticated USING ((SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY ragas_scores_insert ON public.ragas_scores FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
-- GRANT INSERT, UPDATE, DELETE ON TABLE public.sales_tasks, public.clients, public.competitors, public.deal_competitors, public.achievements, public.badges, public.daily_challenges, public.weekly_challenges, public.duplicate_candidates, public.inactivity_alerts, public.contact_report_overrides, public.email_logs, public.sync_log, public.guardrail_ml_logs, public.nlp_extractions, public.ragas_scores TO authenticated;
-- DROP FUNCTION IF EXISTS public.fn_sales_tasks_guarda(), public.fn_contato_editavel(uuid), public.fn_tenho_papel(), public.fn_gestao_com_segundo_fator();
