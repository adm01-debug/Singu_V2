-- Reconciliação repositório x produção, lote C (16/12/2026): POLICIES de RLS.
-- Nas 469 tabelas que têm policy nos dois lados, 224 policies existiam só na produção, 158 só no
-- repositório e 607 tinham definição diferente (papel, USING ou WITH CHECK). Esta migration leva o
-- repositório ao estado da produção. Cada bloco COMPARA a definição em pg_policies antes de agir:
-- só cria/troca/remove quando difere. Na produção tudo já bate, então ela não toca em tabela nenhuma.
-- Tabelas que só existem no repositório ficam para o lote D.
BEGIN;
DO $p1$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_account_plans' AND policyname = 'abm_plans_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c1$DROP POLICY IF EXISTS "abm_plans_insert" ON "public"."abm_account_plans"$c1$;
    EXECUTE $c1$CREATE POLICY "abm_plans_insert" ON "public"."abm_account_plans" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c1$;
  END IF;
END $p1$;
DO $p2$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_account_plans' AND policyname = 'abm_plans_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c2$DROP POLICY IF EXISTS "abm_plans_select" ON "public"."abm_account_plans"$c2$;
    EXECUTE $c2$CREATE POLICY "abm_plans_select" ON "public"."abm_account_plans" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c2$;
  END IF;
END $p2$;
DO $p3$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_account_plans' AND policyname = 'abm_plans_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c3$DROP POLICY IF EXISTS "abm_plans_update" ON "public"."abm_account_plans"$c3$;
    EXECUTE $c3$CREATE POLICY "abm_plans_update" ON "public"."abm_account_plans" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c3$;
  END IF;
END $p3$;
DO $p4$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_accounts' AND policyname = 'abm_accounts_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c4$DROP POLICY IF EXISTS "abm_accounts_delete" ON "public"."abm_accounts"$c4$;
    EXECUTE $c4$CREATE POLICY "abm_accounts_delete" ON "public"."abm_accounts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c4$;
  END IF;
END $p4$;
DO $p5$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_accounts' AND policyname = 'abm_accounts_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c5$DROP POLICY IF EXISTS "abm_accounts_insert" ON "public"."abm_accounts"$c5$;
    EXECUTE $c5$CREATE POLICY "abm_accounts_insert" ON "public"."abm_accounts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c5$;
  END IF;
END $p5$;
DO $p6$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_accounts' AND policyname = 'abm_accounts_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c6$DROP POLICY IF EXISTS "abm_accounts_select" ON "public"."abm_accounts"$c6$;
    EXECUTE $c6$CREATE POLICY "abm_accounts_select" ON "public"."abm_accounts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c6$;
  END IF;
END $p6$;
DO $p7$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_accounts' AND policyname = 'abm_accounts_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c7$DROP POLICY IF EXISTS "abm_accounts_update" ON "public"."abm_accounts"$c7$;
    EXECUTE $c7$CREATE POLICY "abm_accounts_update" ON "public"."abm_accounts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c7$;
  END IF;
END $p7$;
DO $p8$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_buying_committee' AND policyname = 'abm_committee_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c8$DROP POLICY IF EXISTS "abm_committee_delete" ON "public"."abm_buying_committee"$c8$;
    EXECUTE $c8$CREATE POLICY "abm_committee_delete" ON "public"."abm_buying_committee" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c8$;
  END IF;
END $p8$;
DO $p9$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_buying_committee' AND policyname = 'abm_committee_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c9$DROP POLICY IF EXISTS "abm_committee_insert" ON "public"."abm_buying_committee"$c9$;
    EXECUTE $c9$CREATE POLICY "abm_committee_insert" ON "public"."abm_buying_committee" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c9$;
  END IF;
END $p9$;
DO $p10$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_buying_committee' AND policyname = 'abm_committee_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c10$DROP POLICY IF EXISTS "abm_committee_select" ON "public"."abm_buying_committee"$c10$;
    EXECUTE $c10$CREATE POLICY "abm_committee_select" ON "public"."abm_buying_committee" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c10$;
  END IF;
END $p10$;
DO $p11$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_buying_committee' AND policyname = 'abm_committee_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c11$DROP POLICY IF EXISTS "abm_committee_update" ON "public"."abm_buying_committee"$c11$;
    EXECUTE $c11$CREATE POLICY "abm_committee_update" ON "public"."abm_buying_committee" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c11$;
  END IF;
END $p11$;
DO $p12$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_campaigns' AND policyname = 'abm_campaigns_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c12$DROP POLICY IF EXISTS "abm_campaigns_delete" ON "public"."abm_campaigns"$c12$;
    EXECUTE $c12$CREATE POLICY "abm_campaigns_delete" ON "public"."abm_campaigns" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c12$;
  END IF;
END $p12$;
DO $p13$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_campaigns' AND policyname = 'abm_campaigns_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c13$DROP POLICY IF EXISTS "abm_campaigns_insert" ON "public"."abm_campaigns"$c13$;
    EXECUTE $c13$CREATE POLICY "abm_campaigns_insert" ON "public"."abm_campaigns" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c13$;
  END IF;
END $p13$;
DO $p14$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_campaigns' AND policyname = 'abm_campaigns_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c14$DROP POLICY IF EXISTS "abm_campaigns_select" ON "public"."abm_campaigns"$c14$;
    EXECUTE $c14$CREATE POLICY "abm_campaigns_select" ON "public"."abm_campaigns" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c14$;
  END IF;
END $p14$;
DO $p15$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_campaigns' AND policyname = 'abm_campaigns_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c15$DROP POLICY IF EXISTS "abm_campaigns_update" ON "public"."abm_campaigns"$c15$;
    EXECUTE $c15$CREATE POLICY "abm_campaigns_update" ON "public"."abm_campaigns" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c15$;
  END IF;
END $p15$;
DO $p16$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_whitespace_opportunities' AND policyname = 'abm_whitespace_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c16$DROP POLICY IF EXISTS "abm_whitespace_delete" ON "public"."abm_whitespace_opportunities"$c16$;
    EXECUTE $c16$CREATE POLICY "abm_whitespace_delete" ON "public"."abm_whitespace_opportunities" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c16$;
  END IF;
END $p16$;
DO $p17$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_whitespace_opportunities' AND policyname = 'abm_whitespace_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c17$DROP POLICY IF EXISTS "abm_whitespace_insert" ON "public"."abm_whitespace_opportunities"$c17$;
    EXECUTE $c17$CREATE POLICY "abm_whitespace_insert" ON "public"."abm_whitespace_opportunities" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c17$;
  END IF;
END $p17$;
DO $p18$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_whitespace_opportunities' AND policyname = 'abm_whitespace_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c18$DROP POLICY IF EXISTS "abm_whitespace_select" ON "public"."abm_whitespace_opportunities"$c18$;
    EXECUTE $c18$CREATE POLICY "abm_whitespace_select" ON "public"."abm_whitespace_opportunities" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c18$;
  END IF;
END $p18$;
DO $p19$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'abm_whitespace_opportunities' AND policyname = 'abm_whitespace_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c19$DROP POLICY IF EXISTS "abm_whitespace_update" ON "public"."abm_whitespace_opportunities"$c19$;
    EXECUTE $c19$CREATE POLICY "abm_whitespace_update" ON "public"."abm_whitespace_opportunities" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c19$;
  END IF;
END $p19$;
DO $p20$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'achievements' AND policyname = 'achievements_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c20$DROP POLICY IF EXISTS "achievements_all" ON "public"."achievements"$c20$;
    EXECUTE $c20$CREATE POLICY "achievements_all" ON "public"."achievements" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c20$;
  END IF;
END $p20$;
DO $p21$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'activities' AND policyname = 'Users can insert their own activities'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c21$DROP POLICY IF EXISTS "Users can insert their own activities" ON "public"."activities"$c21$;
    EXECUTE $c21$CREATE POLICY "Users can insert their own activities" ON "public"."activities" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c21$;
  END IF;
END $p21$;
DO $p22$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'activities' AND policyname = 'Users can view their own activities'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c22$DROP POLICY IF EXISTS "Users can view their own activities" ON "public"."activities"$c22$;
    EXECUTE $c22$CREATE POLICY "Users can view their own activities" ON "public"."activities" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c22$;
  END IF;
END $p22$;
DO $p23$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'activities' AND policyname = 'historico_append_only_insercao_activities_2c4f2425'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c23$DROP POLICY IF EXISTS "historico_append_only_insercao_activities_2c4f2425" ON "public"."activities"$c23$;
    EXECUTE $c23$CREATE POLICY "historico_append_only_insercao_activities_2c4f2425" ON "public"."activities" AS PERMISSIVE FOR INSERT TO "service_role" WITH CHECK (true)$c23$;
  END IF;
END $p23$;
DO $p24$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'activities' AND policyname = 'historico_append_only_leitura_activities_2c4f2425'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c24$DROP POLICY IF EXISTS "historico_append_only_leitura_activities_2c4f2425" ON "public"."activities"$c24$;
    EXECUTE $c24$CREATE POLICY "historico_append_only_leitura_activities_2c4f2425" ON "public"."activities" AS PERMISSIVE FOR SELECT TO "service_role" USING (true)$c24$;
  END IF;
END $p24$;
DO $p25$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'activities' AND policyname = 'singu_activities_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c25$DROP POLICY IF EXISTS "singu_activities_insert" ON "public"."activities"$c25$;
    EXECUTE $c25$CREATE POLICY "singu_activities_insert" ON "public"."activities" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c25$;
  END IF;
END $p25$;
DO $p26$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'activities' AND policyname = 'singu_activities_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c26$DROP POLICY IF EXISTS "singu_activities_select" ON "public"."activities"$c26$;
    EXECUTE $c26$CREATE POLICY "singu_activities_select" ON "public"."activities" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c26$;
  END IF;
END $p26$;
DO $p27$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_chat_messages' AND policyname = 'Users manage own messages'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c27$DROP POLICY IF EXISTS "Users manage own messages" ON "public"."ai_chat_messages"$c27$;
    EXECUTE $c27$CREATE POLICY "Users manage own messages" ON "public"."ai_chat_messages" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c27$;
  END IF;
END $p27$;
DO $p28$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_chat_threads' AND policyname = 'Users manage own threads'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c28$DROP POLICY IF EXISTS "Users manage own threads" ON "public"."ai_chat_threads"$c28$;
    EXECUTE $c28$CREATE POLICY "Users manage own threads" ON "public"."ai_chat_threads" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c28$;
  END IF;
END $p28$;
DO $p29$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_recommendation_audit_logs' AND policyname = 'Users can insert their own recommendation audit logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c29$DROP POLICY IF EXISTS "Users can insert their own recommendation audit logs" ON "public"."ai_recommendation_audit_logs"$c29$;
    EXECUTE $c29$CREATE POLICY "Users can insert their own recommendation audit logs" ON "public"."ai_recommendation_audit_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c29$;
  END IF;
END $p29$;
DO $p30$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_recommendation_audit_logs' AND policyname = 'Users can update their own recommendation audit logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c30$DROP POLICY IF EXISTS "Users can update their own recommendation audit logs" ON "public"."ai_recommendation_audit_logs"$c30$;
    EXECUTE $c30$CREATE POLICY "Users can update their own recommendation audit logs" ON "public"."ai_recommendation_audit_logs" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c30$;
  END IF;
END $p30$;
DO $p31$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_recommendation_audit_logs' AND policyname = 'Users can view their own recommendation audit logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c31$DROP POLICY IF EXISTS "Users can view their own recommendation audit logs" ON "public"."ai_recommendation_audit_logs"$c31$;
    EXECUTE $c31$CREATE POLICY "Users can view their own recommendation audit logs" ON "public"."ai_recommendation_audit_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c31$;
  END IF;
END $p31$;
DO $p32$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_recommendation_audit_logs_v2' AND policyname = 'Users can manage their own recommendation logs v2'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c32$DROP POLICY IF EXISTS "Users can manage their own recommendation logs v2" ON "public"."ai_recommendation_audit_logs_v2"$c32$;
    EXECUTE $c32$CREATE POLICY "Users can manage their own recommendation logs v2" ON "public"."ai_recommendation_audit_logs_v2" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c32$;
  END IF;
END $p32$;
DO $p33$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_recommendation_logs' AND policyname = 'Users can create their own recommendation logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c33$DROP POLICY IF EXISTS "Users can create their own recommendation logs" ON "public"."ai_recommendation_logs"$c33$;
    EXECUTE $c33$CREATE POLICY "Users can create their own recommendation logs" ON "public"."ai_recommendation_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c33$;
  END IF;
END $p33$;
DO $p34$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_recommendation_logs' AND policyname = 'Users can update their own recommendation logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c34$DROP POLICY IF EXISTS "Users can update their own recommendation logs" ON "public"."ai_recommendation_logs"$c34$;
    EXECUTE $c34$CREATE POLICY "Users can update their own recommendation logs" ON "public"."ai_recommendation_logs" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c34$;
  END IF;
END $p34$;
DO $p35$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_recommendation_logs' AND policyname = 'Users can view their own recommendation logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c35$DROP POLICY IF EXISTS "Users can view their own recommendation logs" ON "public"."ai_recommendation_logs"$c35$;
    EXECUTE $c35$CREATE POLICY "Users can view their own recommendation logs" ON "public"."ai_recommendation_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c35$;
  END IF;
END $p35$;
DO $p36$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ai_tone_preferences' AND policyname = 'Users can manage their own tone preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c36$DROP POLICY IF EXISTS "Users can manage their own tone preferences" ON "public"."ai_tone_preferences"$c36$;
    EXECUTE $c36$CREATE POLICY "Users can manage their own tone preferences" ON "public"."ai_tone_preferences" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c36$;
  END IF;
END $p36$;
DO $p37$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alert_rules' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c37$DROP POLICY IF EXISTS "read_only_auth" ON "public"."alert_rules"$c37$;
    EXECUTE $c37$CREATE POLICY "read_only_auth" ON "public"."alert_rules" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c37$;
  END IF;
END $p37$;
DO $p38$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alert_rules' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c38$DROP POLICY IF EXISTS "service_full" ON "public"."alert_rules"$c38$;
    EXECUTE $c38$CREATE POLICY "service_full" ON "public"."alert_rules" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c38$;
  END IF;
END $p38$;
DO $p39$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'Users can delete their own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c39$DROP POLICY IF EXISTS "Users can delete their own alerts" ON "public"."alerts"$c39$;
    EXECUTE $c39$CREATE POLICY "Users can delete their own alerts" ON "public"."alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c39$;
  END IF;
END $p39$;
DO $p40$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'Users can insert their own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c40$DROP POLICY IF EXISTS "Users can insert their own alerts" ON "public"."alerts"$c40$;
    EXECUTE $c40$CREATE POLICY "Users can insert their own alerts" ON "public"."alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c40$;
  END IF;
END $p40$;
DO $p41$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'Users can update their own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c41$DROP POLICY IF EXISTS "Users can update their own alerts" ON "public"."alerts"$c41$;
    EXECUTE $c41$CREATE POLICY "Users can update their own alerts" ON "public"."alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c41$;
  END IF;
END $p41$;
DO $p42$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'service_role_full_alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c42$DROP POLICY IF EXISTS "service_role_full_alerts" ON "public"."alerts"$c42$;
    EXECUTE $c42$CREATE POLICY "service_role_full_alerts" ON "public"."alerts" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c42$;
  END IF;
END $p42$;
DO $p43$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'singu_alerts_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c43$DROP POLICY IF EXISTS "singu_alerts_delete" ON "public"."alerts"$c43$;
    EXECUTE $c43$CREATE POLICY "singu_alerts_delete" ON "public"."alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c43$;
  END IF;
END $p43$;
DO $p44$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'singu_alerts_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c44$DROP POLICY IF EXISTS "singu_alerts_insert" ON "public"."alerts"$c44$;
    EXECUTE $c44$CREATE POLICY "singu_alerts_insert" ON "public"."alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c44$;
  END IF;
END $p44$;
DO $p45$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'singu_alerts_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c45$DROP POLICY IF EXISTS "singu_alerts_select" ON "public"."alerts"$c45$;
    EXECUTE $c45$CREATE POLICY "singu_alerts_select" ON "public"."alerts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c45$;
  END IF;
END $p45$;
DO $p46$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'alerts' AND policyname = 'singu_alerts_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c46$DROP POLICY IF EXISTS "singu_alerts_update" ON "public"."alerts"$c46$;
    EXECUTE $c46$CREATE POLICY "singu_alerts_update" ON "public"."alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c46$;
  END IF;
END $p46$;
DO $p47$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'attribution_models_cache' AND policyname = 'amc_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c47$DROP POLICY IF EXISTS "amc_owner_all" ON "public"."attribution_models_cache"$c47$;
    EXECUTE $c47$CREATE POLICY "amc_owner_all" ON "public"."attribution_models_cache" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c47$;
  END IF;
END $p47$;
DO $p48$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'attribution_touchpoints' AND policyname = 'atp_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c48$DROP POLICY IF EXISTS "atp_owner_all" ON "public"."attribution_touchpoints"$c48$;
    EXECUTE $c48$CREATE POLICY "atp_owner_all" ON "public"."attribution_touchpoints" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c48$;
  END IF;
END $p48$;
DO $p49$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'audit_log' AND policyname = 'audit_log_service'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c49$DROP POLICY IF EXISTS "audit_log_service" ON "public"."audit_log"$c49$;
    EXECUTE $c49$CREATE POLICY "audit_log_service" ON "public"."audit_log" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c49$;
  END IF;
END $p49$;
DO $p50$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_logs' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c50$DROP POLICY IF EXISTS "Users can delete own" ON "public"."automation_logs"$c50$;
    EXECUTE $c50$CREATE POLICY "Users can delete own" ON "public"."automation_logs" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c50$;
  END IF;
END $p50$;
DO $p51$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_logs' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c51$DROP POLICY IF EXISTS "Users can insert own" ON "public"."automation_logs"$c51$;
    EXECUTE $c51$CREATE POLICY "Users can insert own" ON "public"."automation_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c51$;
  END IF;
END $p51$;
DO $p52$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_logs' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c52$DROP POLICY IF EXISTS "Users can update own" ON "public"."automation_logs"$c52$;
    EXECUTE $c52$CREATE POLICY "Users can update own" ON "public"."automation_logs" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c52$;
  END IF;
END $p52$;
DO $p53$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_logs' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c53$DROP POLICY IF EXISTS "Users can view own" ON "public"."automation_logs"$c53$;
    EXECUTE $c53$CREATE POLICY "Users can view own" ON "public"."automation_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c53$;
  END IF;
END $p53$;
DO $p54$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_rules' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c54$DROP POLICY IF EXISTS "Users can delete own" ON "public"."automation_rules"$c54$;
    EXECUTE $c54$CREATE POLICY "Users can delete own" ON "public"."automation_rules" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c54$;
  END IF;
END $p54$;
DO $p55$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_rules' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c55$DROP POLICY IF EXISTS "Users can insert own" ON "public"."automation_rules"$c55$;
    EXECUTE $c55$CREATE POLICY "Users can insert own" ON "public"."automation_rules" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c55$;
  END IF;
END $p55$;
DO $p56$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_rules' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c56$DROP POLICY IF EXISTS "Users can update own" ON "public"."automation_rules"$c56$;
    EXECUTE $c56$CREATE POLICY "Users can update own" ON "public"."automation_rules" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c56$;
  END IF;
END $p56$;
DO $p57$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automation_rules' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c57$DROP POLICY IF EXISTS "Users can view own" ON "public"."automation_rules"$c57$;
    EXECUTE $c57$CREATE POLICY "Users can view own" ON "public"."automation_rules" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c57$;
  END IF;
END $p57$;
DO $p58$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automations' AND policyname = 'automations_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = created_by)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c58$DROP POLICY IF EXISTS "automations_delete" ON "public"."automations"$c58$;
    EXECUTE $c58$CREATE POLICY "automations_delete" ON "public"."automations" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = created_by))$c58$;
  END IF;
END $p58$;
DO $p59$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automations' AND policyname = 'automations_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = created_by)') THEN
    EXECUTE $c59$DROP POLICY IF EXISTS "automations_insert" ON "public"."automations"$c59$;
    EXECUTE $c59$CREATE POLICY "automations_insert" ON "public"."automations" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = created_by))$c59$;
  END IF;
END $p59$;
DO $p60$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automations' AND policyname = 'automations_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = created_by)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c60$DROP POLICY IF EXISTS "automations_select" ON "public"."automations"$c60$;
    EXECUTE $c60$CREATE POLICY "automations_select" ON "public"."automations" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = created_by))$c60$;
  END IF;
END $p60$;
DO $p61$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'automations' AND policyname = 'automations_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = created_by)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = created_by)') THEN
    EXECUTE $c61$DROP POLICY IF EXISTS "automations_update" ON "public"."automations"$c61$;
    EXECUTE $c61$CREATE POLICY "automations_update" ON "public"."automations" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = created_by)) WITH CHECK ((( SELECT auth.uid() AS uid) = created_by))$c61$;
  END IF;
END $p61$;
DO $p62$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'badges' AND policyname = 'badges_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c62$DROP POLICY IF EXISTS "badges_all" ON "public"."badges"$c62$;
    EXECUTE $c62$CREATE POLICY "badges_all" ON "public"."badges" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c62$;
  END IF;
END $p62$;
DO $p63$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'battle_cards' AND policyname = 'battle_cards_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c63$DROP POLICY IF EXISTS "battle_cards_delete_own" ON "public"."battle_cards"$c63$;
    EXECUTE $c63$CREATE POLICY "battle_cards_delete_own" ON "public"."battle_cards" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c63$;
  END IF;
END $p63$;
DO $p64$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'battle_cards' AND policyname = 'battle_cards_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c64$DROP POLICY IF EXISTS "battle_cards_insert_own" ON "public"."battle_cards"$c64$;
    EXECUTE $c64$CREATE POLICY "battle_cards_insert_own" ON "public"."battle_cards" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c64$;
  END IF;
END $p64$;
DO $p65$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'battle_cards' AND policyname = 'battle_cards_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c65$DROP POLICY IF EXISTS "battle_cards_select_own" ON "public"."battle_cards"$c65$;
    EXECUTE $c65$CREATE POLICY "battle_cards_select_own" ON "public"."battle_cards" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c65$;
  END IF;
END $p65$;
DO $p66$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'battle_cards' AND policyname = 'battle_cards_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c66$DROP POLICY IF EXISTS "battle_cards_update_own" ON "public"."battle_cards"$c66$;
    EXECUTE $c66$CREATE POLICY "battle_cards_update_own" ON "public"."battle_cards" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c66$;
  END IF;
END $p66$;
DO $p67$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'brain_dominance_analysis' AND policyname = 'Users can update brain dominance analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = brain_dominance_analysis.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c67$DROP POLICY IF EXISTS "Users can update brain dominance analysis" ON "public"."brain_dominance_analysis"$c67$;
    EXECUTE $c67$CREATE POLICY "Users can update brain dominance analysis" ON "public"."brain_dominance_analysis" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = brain_dominance_analysis.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c67$;
  END IF;
END $p67$;
DO $p68$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'brain_dominance_analysis' AND policyname = 'Users can view brain dominance analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = brain_dominance_analysis.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c68$DROP POLICY IF EXISTS "Users can view brain dominance analysis" ON "public"."brain_dominance_analysis"$c68$;
    EXECUTE $c68$CREATE POLICY "Users can view brain dominance analysis" ON "public"."brain_dominance_analysis" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = brain_dominance_analysis.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c68$;
  END IF;
END $p68$;
DO $p69$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'call_logs' AND policyname = 'Users can manage their own call logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c69$DROP POLICY IF EXISTS "Users can manage their own call logs" ON "public"."call_logs"$c69$;
    EXECUTE $c69$CREATE POLICY "Users can manage their own call logs" ON "public"."call_logs" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c69$;
  END IF;
END $p69$;
DO $p70$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'campaign_members' AND policyname = 'Authenticated read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c70$DROP POLICY IF EXISTS "Authenticated read" ON "public"."campaign_members"$c70$;
    EXECUTE $c70$CREATE POLICY "Authenticated read" ON "public"."campaign_members" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c70$;
  END IF;
END $p70$;
DO $p71$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'campaign_recipients' AND policyname = 'Users manage campaign recipients'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM email_campaigns ec
  WHERE ((ec.id = campaign_recipients.campaign_id) AND (ec.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '(EXISTS ( SELECT 1
   FROM email_campaigns ec
  WHERE ((ec.id = campaign_recipients.campaign_id) AND (ec.user_id = ( SELECT auth.uid() AS uid)))))') THEN
    EXECUTE $c71$DROP POLICY IF EXISTS "Users manage campaign recipients" ON "public"."campaign_recipients"$c71$;
    EXECUTE $c71$CREATE POLICY "Users manage campaign recipients" ON "public"."campaign_recipients" AS PERMISSIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM email_campaigns ec
  WHERE ((ec.id = campaign_recipients.campaign_id) AND (ec.user_id = ( SELECT auth.uid() AS uid)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM email_campaigns ec
  WHERE ((ec.id = campaign_recipients.campaign_id) AND (ec.user_id = ( SELECT auth.uid() AS uid))))))$c71$;
  END IF;
END $p71$;
DO $p72$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'campaigns' AND policyname = 'Authenticated read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c72$DROP POLICY IF EXISTS "Authenticated read" ON "public"."campaigns"$c72$;
    EXECUTE $c72$CREATE POLICY "Authenticated read" ON "public"."campaigns" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c72$;
  END IF;
END $p72$;
DO $p73$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'canned_responses' AND policyname = 'Users manage own canned responses'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c73$DROP POLICY IF EXISTS "Users manage own canned responses" ON "public"."canned_responses"$c73$;
    EXECUTE $c73$CREATE POLICY "Users manage own canned responses" ON "public"."canned_responses" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c73$;
  END IF;
END $p73$;
DO $p74$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'carrier_evaluations' AND policyname = 'carrier_evaluations_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_evaluations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_evaluations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c74$DROP POLICY IF EXISTS "carrier_evaluations_owner_or_admin_mfa" ON "public"."carrier_evaluations"$c74$;
    EXECUTE $c74$CREATE POLICY "carrier_evaluations_owner_or_admin_mfa" ON "public"."carrier_evaluations" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_evaluations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_evaluations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c74$;
  END IF;
END $p74$;
DO $p75$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'carrier_homologations' AND policyname = 'carrier_homologations_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_homologations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_homologations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c75$DROP POLICY IF EXISTS "carrier_homologations_owner_or_admin_mfa" ON "public"."carrier_homologations"$c75$;
    EXECUTE $c75$CREATE POLICY "carrier_homologations_owner_or_admin_mfa" ON "public"."carrier_homologations" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_homologations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_homologations.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c75$;
  END IF;
END $p75$;
DO $p76$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'carrier_qualification_config' AND policyname = 'carrier_qualification_config_admin_write'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role)' AND coalesce(with_check, '') = '( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role)') THEN
    EXECUTE $c76$DROP POLICY IF EXISTS "carrier_qualification_config_admin_write" ON "public"."carrier_qualification_config"$c76$;
    EXECUTE $c76$CREATE POLICY "carrier_qualification_config_admin_write" ON "public"."carrier_qualification_config" AS PERMISSIVE FOR ALL TO "authenticated" USING (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role)) WITH CHECK (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role))$c76$;
  END IF;
END $p76$;
DO $p77$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'carrier_qualification_config' AND policyname = 'carrier_qualification_config_authenticated_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c77$DROP POLICY IF EXISTS "carrier_qualification_config_authenticated_read" ON "public"."carrier_qualification_config"$c77$;
    EXECUTE $c77$CREATE POLICY "carrier_qualification_config_authenticated_read" ON "public"."carrier_qualification_config" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c77$;
  END IF;
END $p77$;
DO $p78$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'carrier_score_history' AND policyname = 'carrier_score_history_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_score_history.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_score_history.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c78$DROP POLICY IF EXISTS "carrier_score_history_owner_or_admin_mfa" ON "public"."carrier_score_history"$c78$;
    EXECUTE $c78$CREATE POLICY "carrier_score_history_owner_or_admin_mfa" ON "public"."carrier_score_history" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_score_history.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_score_history.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c78$;
  END IF;
END $p78$;
DO $p79$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'carrier_scores' AND policyname = 'carrier_scores_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_scores.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_scores.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c79$DROP POLICY IF EXISTS "carrier_scores_owner_or_admin_mfa" ON "public"."carrier_scores"$c79$;
    EXECUTE $c79$CREATE POLICY "carrier_scores_owner_or_admin_mfa" ON "public"."carrier_scores" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_scores.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM (carriers ca
     JOIN companies c ON ((c.id = ca.company_id)))
  WHERE ((ca.id = carrier_scores.carrier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c79$;
  END IF;
END $p79$;
DO $p80$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'carriers' AND policyname = 'carriers_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = carriers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = carriers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c80$DROP POLICY IF EXISTS "carriers_owner_or_admin_mfa" ON "public"."carriers"$c80$;
    EXECUTE $c80$CREATE POLICY "carriers_owner_or_admin_mfa" ON "public"."carriers" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = carriers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = carriers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c80$;
  END IF;
END $p80$;
DO $p81$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'churn_predictions' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c81$DROP POLICY IF EXISTS "service_full" ON "public"."churn_predictions"$c81$;
    EXECUTE $c81$CREATE POLICY "service_full" ON "public"."churn_predictions" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c81$;
  END IF;
END $p81$;
DO $p82$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'churn_risk_scores' AND policyname = 'Users can create their own churn risks'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c82$DROP POLICY IF EXISTS "Users can create their own churn risks" ON "public"."churn_risk_scores"$c82$;
    EXECUTE $c82$CREATE POLICY "Users can create their own churn risks" ON "public"."churn_risk_scores" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c82$;
  END IF;
END $p82$;
DO $p83$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'churn_risk_scores' AND policyname = 'Users can delete their own churn risks'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c83$DROP POLICY IF EXISTS "Users can delete their own churn risks" ON "public"."churn_risk_scores"$c83$;
    EXECUTE $c83$CREATE POLICY "Users can delete their own churn risks" ON "public"."churn_risk_scores" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c83$;
  END IF;
END $p83$;
DO $p84$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'churn_risk_scores' AND policyname = 'Users can update their own churn risks'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c84$DROP POLICY IF EXISTS "Users can update their own churn risks" ON "public"."churn_risk_scores"$c84$;
    EXECUTE $c84$CREATE POLICY "Users can update their own churn risks" ON "public"."churn_risk_scores" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c84$;
  END IF;
END $p84$;
DO $p85$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'churn_risk_scores' AND policyname = 'Users can view their own churn risks'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c85$DROP POLICY IF EXISTS "Users can view their own churn risks" ON "public"."churn_risk_scores"$c85$;
    EXECUTE $c85$CREATE POLICY "Users can view their own churn risks" ON "public"."churn_risk_scores" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c85$;
  END IF;
END $p85$;
DO $p86$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can create their own client values'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c86$DROP POLICY IF EXISTS "Users can create their own client values" ON "public"."client_values"$c86$;
    EXECUTE $c86$CREATE POLICY "Users can create their own client values" ON "public"."client_values" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c86$;
  END IF;
END $p86$;
DO $p87$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c87$DROP POLICY IF EXISTS "Users can delete own" ON "public"."client_values"$c87$;
    EXECUTE $c87$CREATE POLICY "Users can delete own" ON "public"."client_values" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c87$;
  END IF;
END $p87$;
DO $p88$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can delete their own client values'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c88$DROP POLICY IF EXISTS "Users can delete their own client values" ON "public"."client_values"$c88$;
    EXECUTE $c88$CREATE POLICY "Users can delete their own client values" ON "public"."client_values" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c88$;
  END IF;
END $p88$;
DO $p89$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c89$DROP POLICY IF EXISTS "Users can insert own" ON "public"."client_values"$c89$;
    EXECUTE $c89$CREATE POLICY "Users can insert own" ON "public"."client_values" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c89$;
  END IF;
END $p89$;
DO $p90$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c90$DROP POLICY IF EXISTS "Users can update own" ON "public"."client_values"$c90$;
    EXECUTE $c90$CREATE POLICY "Users can update own" ON "public"."client_values" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c90$;
  END IF;
END $p90$;
DO $p91$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can update their own client values'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c91$DROP POLICY IF EXISTS "Users can update their own client values" ON "public"."client_values"$c91$;
    EXECUTE $c91$CREATE POLICY "Users can update their own client values" ON "public"."client_values" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c91$;
  END IF;
END $p91$;
DO $p92$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c92$DROP POLICY IF EXISTS "Users can view own" ON "public"."client_values"$c92$;
    EXECUTE $c92$CREATE POLICY "Users can view own" ON "public"."client_values" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c92$;
  END IF;
END $p92$;
DO $p93$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'client_values' AND policyname = 'Users can view their own client values'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c93$DROP POLICY IF EXISTS "Users can view their own client values" ON "public"."client_values"$c93$;
    EXECUTE $c93$CREATE POLICY "Users can view their own client values" ON "public"."client_values" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c93$;
  END IF;
END $p93$;
DO $p94$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'clients' AND policyname = 'clients_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c94$DROP POLICY IF EXISTS "clients_all" ON "public"."clients"$c94$;
    EXECUTE $c94$CREATE POLICY "clients_all" ON "public"."clients" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c94$;
  END IF;
END $p94$;
DO $p95$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cnaes' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c95$DROP POLICY IF EXISTS "read_only_auth" ON "public"."cnaes"$c95$;
    EXECUTE $c95$CREATE POLICY "read_only_auth" ON "public"."cnaes" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c95$;
  END IF;
END $p95$;
DO $p96$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cnaes' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c96$DROP POLICY IF EXISTS "service_full" ON "public"."cnaes"$c96$;
    EXECUTE $c96$CREATE POLICY "service_full" ON "public"."cnaes" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c96$;
  END IF;
END $p96$;
DO $p97$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'coaching_scorecards' AND policyname = 'coaching_scorecards_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c97$DROP POLICY IF EXISTS "coaching_scorecards_delete_own" ON "public"."coaching_scorecards"$c97$;
    EXECUTE $c97$CREATE POLICY "coaching_scorecards_delete_own" ON "public"."coaching_scorecards" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c97$;
  END IF;
END $p97$;
DO $p98$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'coaching_scorecards' AND policyname = 'coaching_scorecards_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c98$DROP POLICY IF EXISTS "coaching_scorecards_insert_own" ON "public"."coaching_scorecards"$c98$;
    EXECUTE $c98$CREATE POLICY "coaching_scorecards_insert_own" ON "public"."coaching_scorecards" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c98$;
  END IF;
END $p98$;
DO $p99$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'coaching_scorecards' AND policyname = 'coaching_scorecards_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c99$DROP POLICY IF EXISTS "coaching_scorecards_select_own" ON "public"."coaching_scorecards"$c99$;
    EXECUTE $c99$CREATE POLICY "coaching_scorecards_select_own" ON "public"."coaching_scorecards" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c99$;
  END IF;
END $p99$;
DO $p100$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'coaching_scorecards' AND policyname = 'coaching_scorecards_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c100$DROP POLICY IF EXISTS "coaching_scorecards_update_own" ON "public"."coaching_scorecards"$c100$;
    EXECUTE $c100$CREATE POLICY "coaching_scorecards_update_own" ON "public"."coaching_scorecards" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c100$;
  END IF;
END $p100$;
DO $p101$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can create their own cognitive bias history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c101$DROP POLICY IF EXISTS "Users can create their own cognitive bias history" ON "public"."cognitive_bias_history"$c101$;
    EXECUTE $c101$CREATE POLICY "Users can create their own cognitive bias history" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c101$;
  END IF;
END $p101$;
DO $p102$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c102$DROP POLICY IF EXISTS "Users can delete own" ON "public"."cognitive_bias_history"$c102$;
    EXECUTE $c102$CREATE POLICY "Users can delete own" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c102$;
  END IF;
END $p102$;
DO $p103$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can delete their own cognitive bias history'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c103$DROP POLICY IF EXISTS "Users can delete their own cognitive bias history" ON "public"."cognitive_bias_history"$c103$;
    EXECUTE $c103$CREATE POLICY "Users can delete their own cognitive bias history" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c103$;
  END IF;
END $p103$;
DO $p104$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c104$DROP POLICY IF EXISTS "Users can insert own" ON "public"."cognitive_bias_history"$c104$;
    EXECUTE $c104$CREATE POLICY "Users can insert own" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c104$;
  END IF;
END $p104$;
DO $p105$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c105$DROP POLICY IF EXISTS "Users can update own" ON "public"."cognitive_bias_history"$c105$;
    EXECUTE $c105$CREATE POLICY "Users can update own" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c105$;
  END IF;
END $p105$;
DO $p106$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can update their own cognitive_bias_history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c106$DROP POLICY IF EXISTS "Users can update their own cognitive_bias_history" ON "public"."cognitive_bias_history"$c106$;
    EXECUTE $c106$CREATE POLICY "Users can update their own cognitive_bias_history" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c106$;
  END IF;
END $p106$;
DO $p107$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c107$DROP POLICY IF EXISTS "Users can view own" ON "public"."cognitive_bias_history"$c107$;
    EXECUTE $c107$CREATE POLICY "Users can view own" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c107$;
  END IF;
END $p107$;
DO $p108$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can view their own cognitive bias history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c108$DROP POLICY IF EXISTS "Users can view their own cognitive bias history" ON "public"."cognitive_bias_history"$c108$;
    EXECUTE $c108$CREATE POLICY "Users can view their own cognitive bias history" ON "public"."cognitive_bias_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c108$;
  END IF;
END $p108$;
DO $p109$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c109$DROP POLICY IF EXISTS "Users can delete own" ON "public"."communication_preferences"$c109$;
    EXECUTE $c109$CREATE POLICY "Users can delete own" ON "public"."communication_preferences" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c109$;
  END IF;
END $p109$;
DO $p110$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can delete their own communication preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c110$DROP POLICY IF EXISTS "Users can delete their own communication preferences" ON "public"."communication_preferences"$c110$;
    EXECUTE $c110$CREATE POLICY "Users can delete their own communication preferences" ON "public"."communication_preferences" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c110$;
  END IF;
END $p110$;
DO $p111$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c111$DROP POLICY IF EXISTS "Users can insert own" ON "public"."communication_preferences"$c111$;
    EXECUTE $c111$CREATE POLICY "Users can insert own" ON "public"."communication_preferences" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c111$;
  END IF;
END $p111$;
DO $p112$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can insert their own communication preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c112$DROP POLICY IF EXISTS "Users can insert their own communication preferences" ON "public"."communication_preferences"$c112$;
    EXECUTE $c112$CREATE POLICY "Users can insert their own communication preferences" ON "public"."communication_preferences" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c112$;
  END IF;
END $p112$;
DO $p113$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c113$DROP POLICY IF EXISTS "Users can update own" ON "public"."communication_preferences"$c113$;
    EXECUTE $c113$CREATE POLICY "Users can update own" ON "public"."communication_preferences" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c113$;
  END IF;
END $p113$;
DO $p114$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can update their own communication preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c114$DROP POLICY IF EXISTS "Users can update their own communication preferences" ON "public"."communication_preferences"$c114$;
    EXECUTE $c114$CREATE POLICY "Users can update their own communication preferences" ON "public"."communication_preferences" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c114$;
  END IF;
END $p114$;
DO $p115$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c115$DROP POLICY IF EXISTS "Users can view own" ON "public"."communication_preferences"$c115$;
    EXECUTE $c115$CREATE POLICY "Users can view own" ON "public"."communication_preferences" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c115$;
  END IF;
END $p115$;
DO $p116$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'communication_preferences' AND policyname = 'Users can view their own communication preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c116$DROP POLICY IF EXISTS "Users can view their own communication preferences" ON "public"."communication_preferences"$c116$;
    EXECUTE $c116$CREATE POLICY "Users can view their own communication preferences" ON "public"."communication_preferences" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c116$;
  END IF;
END $p116$;
DO $p117$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'companies' AND policyname = 'Users can update their own companies'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c117$DROP POLICY IF EXISTS "Users can update their own companies" ON "public"."companies"$c117$;
    EXECUTE $c117$CREATE POLICY "Users can update their own companies" ON "public"."companies" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c117$;
  END IF;
END $p117$;
DO $p118$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'companies' AND policyname = 'Users can view their own companies'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c118$DROP POLICY IF EXISTS "Users can view their own companies" ON "public"."companies"$c118$;
    EXECUTE $c118$CREATE POLICY "Users can view their own companies" ON "public"."companies" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c118$;
  END IF;
END $p118$;
DO $p119$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'companies' AND policyname = 'service_role_full_companies'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c119$DROP POLICY IF EXISTS "service_role_full_companies" ON "public"."companies"$c119$;
    EXECUTE $c119$CREATE POLICY "service_role_full_companies" ON "public"."companies" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c119$;
  END IF;
END $p119$;
DO $p120$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'companies' AND policyname = 'singu_companies_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c120$DROP POLICY IF EXISTS "singu_companies_delete" ON "public"."companies"$c120$;
    EXECUTE $c120$CREATE POLICY "singu_companies_delete" ON "public"."companies" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c120$;
  END IF;
END $p120$;
DO $p121$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'companies' AND policyname = 'singu_companies_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c121$DROP POLICY IF EXISTS "singu_companies_insert" ON "public"."companies"$c121$;
    EXECUTE $c121$CREATE POLICY "singu_companies_insert" ON "public"."companies" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c121$;
  END IF;
END $p121$;
DO $p122$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'companies' AND policyname = 'singu_companies_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c122$DROP POLICY IF EXISTS "singu_companies_select" ON "public"."companies"$c122$;
    EXECUTE $c122$CREATE POLICY "singu_companies_select" ON "public"."companies" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c122$;
  END IF;
END $p122$;
DO $p123$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'companies' AND policyname = 'singu_companies_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c123$DROP POLICY IF EXISTS "singu_companies_update" ON "public"."companies"$c123$;
    EXECUTE $c123$CREATE POLICY "singu_companies_update" ON "public"."companies" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c123$;
  END IF;
END $p123$;
DO $p124$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_addresses' AND policyname = 'company_addresses_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c124$DROP POLICY IF EXISTS "company_addresses_delete" ON "public"."company_addresses"$c124$;
    EXECUTE $c124$CREATE POLICY "company_addresses_delete" ON "public"."company_addresses" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c124$;
  END IF;
END $p124$;
DO $p125$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_addresses' AND policyname = 'company_addresses_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c125$DROP POLICY IF EXISTS "company_addresses_insert" ON "public"."company_addresses"$c125$;
    EXECUTE $c125$CREATE POLICY "company_addresses_insert" ON "public"."company_addresses" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c125$;
  END IF;
END $p125$;
DO $p126$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_addresses' AND policyname = 'company_addresses_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c126$DROP POLICY IF EXISTS "company_addresses_select" ON "public"."company_addresses"$c126$;
    EXECUTE $c126$CREATE POLICY "company_addresses_select" ON "public"."company_addresses" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c126$;
  END IF;
END $p126$;
DO $p127$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_addresses' AND policyname = 'company_addresses_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c127$DROP POLICY IF EXISTS "company_addresses_update" ON "public"."company_addresses"$c127$;
    EXECUTE $c127$CREATE POLICY "company_addresses_update" ON "public"."company_addresses" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c127$;
  END IF;
END $p127$;
DO $p128$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_cnaes' AND policyname = 'company_cnaes_owner_or_admin_mfa_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_cnaes.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_cnaes.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c128$DROP POLICY IF EXISTS "company_cnaes_owner_or_admin_mfa_all" ON "public"."company_cnaes"$c128$;
    EXECUTE $c128$CREATE POLICY "company_cnaes_owner_or_admin_mfa_all" ON "public"."company_cnaes" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_cnaes.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_cnaes.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c128$;
  END IF;
END $p128$;
DO $p129$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_emails' AND policyname = 'company_emails_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c129$DROP POLICY IF EXISTS "company_emails_delete" ON "public"."company_emails"$c129$;
    EXECUTE $c129$CREATE POLICY "company_emails_delete" ON "public"."company_emails" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c129$;
  END IF;
END $p129$;
DO $p130$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_emails' AND policyname = 'company_emails_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c130$DROP POLICY IF EXISTS "company_emails_insert" ON "public"."company_emails"$c130$;
    EXECUTE $c130$CREATE POLICY "company_emails_insert" ON "public"."company_emails" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c130$;
  END IF;
END $p130$;
DO $p131$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_emails' AND policyname = 'company_emails_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c131$DROP POLICY IF EXISTS "company_emails_select" ON "public"."company_emails"$c131$;
    EXECUTE $c131$CREATE POLICY "company_emails_select" ON "public"."company_emails" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c131$;
  END IF;
END $p131$;
DO $p132$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_emails' AND policyname = 'company_emails_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c132$DROP POLICY IF EXISTS "company_emails_update" ON "public"."company_emails"$c132$;
    EXECUTE $c132$CREATE POLICY "company_emails_update" ON "public"."company_emails" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c132$;
  END IF;
END $p132$;
DO $p133$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'company_social_media' AND policyname = 'company_social_media_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_social_media.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_social_media.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c133$DROP POLICY IF EXISTS "company_social_media_owner_or_admin_mfa" ON "public"."company_social_media"$c133$;
    EXECUTE $c133$CREATE POLICY "company_social_media_owner_or_admin_mfa" ON "public"."company_social_media" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_social_media.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = company_social_media.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c133$;
  END IF;
END $p133$;
DO $p134$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can create their own compatibility alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c134$DROP POLICY IF EXISTS "Users can create their own compatibility alerts" ON "public"."compatibility_alerts"$c134$;
    EXECUTE $c134$CREATE POLICY "Users can create their own compatibility alerts" ON "public"."compatibility_alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c134$;
  END IF;
END $p134$;
DO $p135$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c135$DROP POLICY IF EXISTS "Users can delete own" ON "public"."compatibility_alerts"$c135$;
    EXECUTE $c135$CREATE POLICY "Users can delete own" ON "public"."compatibility_alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c135$;
  END IF;
END $p135$;
DO $p136$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can delete their own compatibility alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c136$DROP POLICY IF EXISTS "Users can delete their own compatibility alerts" ON "public"."compatibility_alerts"$c136$;
    EXECUTE $c136$CREATE POLICY "Users can delete their own compatibility alerts" ON "public"."compatibility_alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c136$;
  END IF;
END $p136$;
DO $p137$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c137$DROP POLICY IF EXISTS "Users can insert own" ON "public"."compatibility_alerts"$c137$;
    EXECUTE $c137$CREATE POLICY "Users can insert own" ON "public"."compatibility_alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c137$;
  END IF;
END $p137$;
DO $p138$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c138$DROP POLICY IF EXISTS "Users can update own" ON "public"."compatibility_alerts"$c138$;
    EXECUTE $c138$CREATE POLICY "Users can update own" ON "public"."compatibility_alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c138$;
  END IF;
END $p138$;
DO $p139$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can update their own compatibility alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c139$DROP POLICY IF EXISTS "Users can update their own compatibility alerts" ON "public"."compatibility_alerts"$c139$;
    EXECUTE $c139$CREATE POLICY "Users can update their own compatibility alerts" ON "public"."compatibility_alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c139$;
  END IF;
END $p139$;
DO $p140$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c140$DROP POLICY IF EXISTS "Users can view own" ON "public"."compatibility_alerts"$c140$;
    EXECUTE $c140$CREATE POLICY "Users can view own" ON "public"."compatibility_alerts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c140$;
  END IF;
END $p140$;
DO $p141$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_alerts' AND policyname = 'Users can view their own compatibility alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c141$DROP POLICY IF EXISTS "Users can view their own compatibility alerts" ON "public"."compatibility_alerts"$c141$;
    EXECUTE $c141$CREATE POLICY "Users can view their own compatibility alerts" ON "public"."compatibility_alerts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c141$;
  END IF;
END $p141$;
DO $p142$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can create their own compatibility settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c142$DROP POLICY IF EXISTS "Users can create their own compatibility settings" ON "public"."compatibility_settings"$c142$;
    EXECUTE $c142$CREATE POLICY "Users can create their own compatibility settings" ON "public"."compatibility_settings" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c142$;
  END IF;
END $p142$;
DO $p143$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c143$DROP POLICY IF EXISTS "Users can delete own" ON "public"."compatibility_settings"$c143$;
    EXECUTE $c143$CREATE POLICY "Users can delete own" ON "public"."compatibility_settings" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c143$;
  END IF;
END $p143$;
DO $p144$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can delete their own compatibility_settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c144$DROP POLICY IF EXISTS "Users can delete their own compatibility_settings" ON "public"."compatibility_settings"$c144$;
    EXECUTE $c144$CREATE POLICY "Users can delete their own compatibility_settings" ON "public"."compatibility_settings" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c144$;
  END IF;
END $p144$;
DO $p145$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c145$DROP POLICY IF EXISTS "Users can insert own" ON "public"."compatibility_settings"$c145$;
    EXECUTE $c145$CREATE POLICY "Users can insert own" ON "public"."compatibility_settings" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c145$;
  END IF;
END $p145$;
DO $p146$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c146$DROP POLICY IF EXISTS "Users can update own" ON "public"."compatibility_settings"$c146$;
    EXECUTE $c146$CREATE POLICY "Users can update own" ON "public"."compatibility_settings" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c146$;
  END IF;
END $p146$;
DO $p147$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can update their own compatibility settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c147$DROP POLICY IF EXISTS "Users can update their own compatibility settings" ON "public"."compatibility_settings"$c147$;
    EXECUTE $c147$CREATE POLICY "Users can update their own compatibility settings" ON "public"."compatibility_settings" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c147$;
  END IF;
END $p147$;
DO $p148$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c148$DROP POLICY IF EXISTS "Users can view own" ON "public"."compatibility_settings"$c148$;
    EXECUTE $c148$CREATE POLICY "Users can view own" ON "public"."compatibility_settings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c148$;
  END IF;
END $p148$;
DO $p149$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'compatibility_settings' AND policyname = 'Users can view their own compatibility settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c149$DROP POLICY IF EXISTS "Users can view their own compatibility settings" ON "public"."compatibility_settings"$c149$;
    EXECUTE $c149$CREATE POLICY "Users can view their own compatibility settings" ON "public"."compatibility_settings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c149$;
  END IF;
END $p149$;
DO $p150$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'competitors' AND policyname = 'competitors_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c150$DROP POLICY IF EXISTS "competitors_all" ON "public"."competitors"$c150$;
    EXECUTE $c150$CREATE POLICY "competitors_all" ON "public"."competitors" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c150$;
  END IF;
END $p150$;
DO $p151$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'connection_anomalies' AND policyname = 'Admins can delete anomalies'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c151$DROP POLICY IF EXISTS "Admins can delete anomalies" ON "public"."connection_anomalies"$c151$;
    EXECUTE $c151$CREATE POLICY "Admins can delete anomalies" ON "public"."connection_anomalies" AS PERMISSIVE FOR DELETE TO "authenticated" USING (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role))$c151$;
  END IF;
END $p151$;
DO $p152$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'connection_anomalies' AND policyname = 'Admins can update anomalies'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c152$DROP POLICY IF EXISTS "Admins can update anomalies" ON "public"."connection_anomalies"$c152$;
    EXECUTE $c152$CREATE POLICY "Admins can update anomalies" ON "public"."connection_anomalies" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role))$c152$;
  END IF;
END $p152$;
DO $p153$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'connection_anomalies' AND policyname = 'Admins can view anomalies'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c153$DROP POLICY IF EXISTS "Admins can view anomalies" ON "public"."connection_anomalies"$c153$;
    EXECUTE $c153$CREATE POLICY "Admins can view anomalies" ON "public"."connection_anomalies" AS PERMISSIVE FOR SELECT TO "authenticated" USING (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role))$c153$;
  END IF;
END $p153$;
DO $p154$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'connection_quotas' AND policyname = 'Admins manage connection quotas'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)' AND coalesce(with_check, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)') THEN
    EXECUTE $c154$DROP POLICY IF EXISTS "Admins manage connection quotas" ON "public"."connection_quotas"$c154$;
    EXECUTE $c154$CREATE POLICY "Admins manage connection quotas" ON "public"."connection_quotas" AS PERMISSIVE FOR ALL TO "authenticated" USING (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role)) WITH CHECK (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role))$c154$;
  END IF;
END $p154$;
DO $p155$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'connector_log' AND policyname = 'cl_admin_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c155$DROP POLICY IF EXISTS "cl_admin_read" ON "public"."connector_log"$c155$;
    EXECUTE $c155$CREATE POLICY "cl_admin_read" ON "public"."connector_log" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid)))))$c155$;
  END IF;
END $p155$;
DO $p156$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_addresses' AND policyname = 'contact_addresses_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_addresses.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_addresses.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c156$DROP POLICY IF EXISTS "contact_addresses_owner_or_admin_mfa" ON "public"."contact_addresses"$c156$;
    EXECUTE $c156$CREATE POLICY "contact_addresses_owner_or_admin_mfa" ON "public"."contact_addresses" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_addresses.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_addresses.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c156$;
  END IF;
END $p156$;
DO $p157$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_analytical_profiles' AND policyname = 'Users can manage analytical profiles of their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c157$DROP POLICY IF EXISTS "Users can manage analytical profiles of their contacts" ON "public"."contact_analytical_profiles"$c157$;
    EXECUTE $c157$CREATE POLICY "Users can manage analytical profiles of their contacts" ON "public"."contact_analytical_profiles" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c157$;
  END IF;
END $p157$;
DO $p158$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_analytical_profiles' AND policyname = 'Users can view analytical profiles of their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c158$DROP POLICY IF EXISTS "Users can view analytical profiles of their contacts" ON "public"."contact_analytical_profiles"$c158$;
    EXECUTE $c158$CREATE POLICY "Users can view analytical profiles of their contacts" ON "public"."contact_analytical_profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c158$;
  END IF;
END $p158$;
DO $p159$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_automation_settings' AND policyname = 'Users can manage their own contact automation settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c159$DROP POLICY IF EXISTS "Users can manage their own contact automation settings" ON "public"."contact_automation_settings"$c159$;
    EXECUTE $c159$CREATE POLICY "Users can manage their own contact automation settings" ON "public"."contact_automation_settings" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c159$;
  END IF;
END $p159$;
DO $p160$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can create their own contact cadence'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c160$DROP POLICY IF EXISTS "Users can create their own contact cadence" ON "public"."contact_cadence"$c160$;
    EXECUTE $c160$CREATE POLICY "Users can create their own contact cadence" ON "public"."contact_cadence" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c160$;
  END IF;
END $p160$;
DO $p161$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c161$DROP POLICY IF EXISTS "Users can delete own" ON "public"."contact_cadence"$c161$;
    EXECUTE $c161$CREATE POLICY "Users can delete own" ON "public"."contact_cadence" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c161$;
  END IF;
END $p161$;
DO $p162$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can delete their own contact cadence'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c162$DROP POLICY IF EXISTS "Users can delete their own contact cadence" ON "public"."contact_cadence"$c162$;
    EXECUTE $c162$CREATE POLICY "Users can delete their own contact cadence" ON "public"."contact_cadence" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c162$;
  END IF;
END $p162$;
DO $p163$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c163$DROP POLICY IF EXISTS "Users can insert own" ON "public"."contact_cadence"$c163$;
    EXECUTE $c163$CREATE POLICY "Users can insert own" ON "public"."contact_cadence" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c163$;
  END IF;
END $p163$;
DO $p164$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c164$DROP POLICY IF EXISTS "Users can update own" ON "public"."contact_cadence"$c164$;
    EXECUTE $c164$CREATE POLICY "Users can update own" ON "public"."contact_cadence" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c164$;
  END IF;
END $p164$;
DO $p165$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can update their own contact cadence'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c165$DROP POLICY IF EXISTS "Users can update their own contact cadence" ON "public"."contact_cadence"$c165$;
    EXECUTE $c165$CREATE POLICY "Users can update their own contact cadence" ON "public"."contact_cadence" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c165$;
  END IF;
END $p165$;
DO $p166$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c166$DROP POLICY IF EXISTS "Users can view own" ON "public"."contact_cadence"$c166$;
    EXECUTE $c166$CREATE POLICY "Users can view own" ON "public"."contact_cadence" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c166$;
  END IF;
END $p166$;
DO $p167$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence' AND policyname = 'Users can view their own contact cadence'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c167$DROP POLICY IF EXISTS "Users can view their own contact cadence" ON "public"."contact_cadence"$c167$;
    EXECUTE $c167$CREATE POLICY "Users can view their own contact cadence" ON "public"."contact_cadence" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c167$;
  END IF;
END $p167$;
DO $p168$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_cadence_audit' AND policyname = 'Users can view their own cadence audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c168$DROP POLICY IF EXISTS "Users can view their own cadence audit" ON "public"."contact_cadence_audit"$c168$;
    EXECUTE $c168$CREATE POLICY "Users can view their own cadence audit" ON "public"."contact_cadence_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c168$;
  END IF;
END $p168$;
DO $p169$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_emails' AND policyname = 'contact_emails_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c169$DROP POLICY IF EXISTS "contact_emails_delete" ON "public"."contact_emails"$c169$;
    EXECUTE $c169$CREATE POLICY "contact_emails_delete" ON "public"."contact_emails" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c169$;
  END IF;
END $p169$;
DO $p170$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_emails' AND policyname = 'contact_emails_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c170$DROP POLICY IF EXISTS "contact_emails_insert" ON "public"."contact_emails"$c170$;
    EXECUTE $c170$CREATE POLICY "contact_emails_insert" ON "public"."contact_emails" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c170$;
  END IF;
END $p170$;
DO $p171$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_emails' AND policyname = 'contact_emails_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c171$DROP POLICY IF EXISTS "contact_emails_select" ON "public"."contact_emails"$c171$;
    EXECUTE $c171$CREATE POLICY "contact_emails_select" ON "public"."contact_emails" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c171$;
  END IF;
END $p171$;
DO $p172$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_emails' AND policyname = 'contact_emails_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c172$DROP POLICY IF EXISTS "contact_emails_update" ON "public"."contact_emails"$c172$;
    EXECUTE $c172$CREATE POLICY "contact_emails_update" ON "public"."contact_emails" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c172$;
  END IF;
END $p172$;
DO $p173$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_family_history' AND policyname = 'contact_family_history_owner_or_admin_mfa_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_family_history.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c173$DROP POLICY IF EXISTS "contact_family_history_owner_or_admin_mfa_insert" ON "public"."contact_family_history"$c173$;
    EXECUTE $c173$CREATE POLICY "contact_family_history_owner_or_admin_mfa_insert" ON "public"."contact_family_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_family_history.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c173$;
  END IF;
END $p173$;
DO $p174$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_family_history' AND policyname = 'contact_family_history_owner_or_admin_mfa_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_family_history.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c174$DROP POLICY IF EXISTS "contact_family_history_owner_or_admin_mfa_select" ON "public"."contact_family_history"$c174$;
    EXECUTE $c174$CREATE POLICY "contact_family_history_owner_or_admin_mfa_select" ON "public"."contact_family_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_family_history.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c174$;
  END IF;
END $p174$;
DO $p175$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_next_actions' AND policyname = 'Users can delete their own next actions'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c175$DROP POLICY IF EXISTS "Users can delete their own next actions" ON "public"."contact_next_actions"$c175$;
    EXECUTE $c175$CREATE POLICY "Users can delete their own next actions" ON "public"."contact_next_actions" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c175$;
  END IF;
END $p175$;
DO $p176$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_next_actions' AND policyname = 'Users can insert their own next actions'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c176$DROP POLICY IF EXISTS "Users can insert their own next actions" ON "public"."contact_next_actions"$c176$;
    EXECUTE $c176$CREATE POLICY "Users can insert their own next actions" ON "public"."contact_next_actions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c176$;
  END IF;
END $p176$;
DO $p177$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_next_actions' AND policyname = 'Users can update their own next actions'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c177$DROP POLICY IF EXISTS "Users can update their own next actions" ON "public"."contact_next_actions"$c177$;
    EXECUTE $c177$CREATE POLICY "Users can update their own next actions" ON "public"."contact_next_actions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c177$;
  END IF;
END $p177$;
DO $p178$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_next_actions' AND policyname = 'Users can view their own next actions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c178$DROP POLICY IF EXISTS "Users can view their own next actions" ON "public"."contact_next_actions"$c178$;
    EXECUTE $c178$CREATE POLICY "Users can view their own next actions" ON "public"."contact_next_actions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c178$;
  END IF;
END $p178$;
DO $p179$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_notes' AND policyname = 'contact_notes_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c179$DROP POLICY IF EXISTS "contact_notes_delete" ON "public"."contact_notes"$c179$;
    EXECUTE $c179$CREATE POLICY "contact_notes_delete" ON "public"."contact_notes" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c179$;
  END IF;
END $p179$;
DO $p180$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_notes' AND policyname = 'contact_notes_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c180$DROP POLICY IF EXISTS "contact_notes_insert" ON "public"."contact_notes"$c180$;
    EXECUTE $c180$CREATE POLICY "contact_notes_insert" ON "public"."contact_notes" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c180$;
  END IF;
END $p180$;
DO $p181$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_notes' AND policyname = 'contact_notes_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c181$DROP POLICY IF EXISTS "contact_notes_select" ON "public"."contact_notes"$c181$;
    EXECUTE $c181$CREATE POLICY "contact_notes_select" ON "public"."contact_notes" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c181$;
  END IF;
END $p181$;
DO $p182$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_notes' AND policyname = 'contact_notes_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c182$DROP POLICY IF EXISTS "contact_notes_update" ON "public"."contact_notes"$c182$;
    EXECUTE $c182$CREATE POLICY "contact_notes_update" ON "public"."contact_notes" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c182$;
  END IF;
END $p182$;
DO $p183$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_objection_scripts' AND policyname = 'Users can insert objection scripts for their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c183$DROP POLICY IF EXISTS "Users can insert objection scripts for their contacts" ON "public"."contact_objection_scripts"$c183$;
    EXECUTE $c183$CREATE POLICY "Users can insert objection scripts for their contacts" ON "public"."contact_objection_scripts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c183$;
  END IF;
END $p183$;
DO $p184$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_objection_scripts' AND policyname = 'Users can view objection scripts for their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c184$DROP POLICY IF EXISTS "Users can view objection scripts for their contacts" ON "public"."contact_objection_scripts"$c184$;
    EXECUTE $c184$CREATE POLICY "Users can view objection scripts for their contacts" ON "public"."contact_objection_scripts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c184$;
  END IF;
END $p184$;
DO $p185$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_predictive_roadmap' AND policyname = 'System can manage predictive roadmap'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((( SELECT auth.jwt() AS jwt) ->> ''role''::text) = ''service_role''::text)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c185$DROP POLICY IF EXISTS "System can manage predictive roadmap" ON "public"."contact_predictive_roadmap"$c185$;
    EXECUTE $c185$CREATE POLICY "System can manage predictive roadmap" ON "public"."contact_predictive_roadmap" AS PERMISSIVE FOR ALL TO "authenticated" USING (((( SELECT auth.jwt() AS jwt) ->> 'role'::text) = 'service_role'::text))$c185$;
  END IF;
END $p185$;
DO $p186$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_predictive_roadmap' AND policyname = 'Users can insert roadmap for their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c186$DROP POLICY IF EXISTS "Users can insert roadmap for their contacts" ON "public"."contact_predictive_roadmap"$c186$;
    EXECUTE $c186$CREATE POLICY "Users can insert roadmap for their contacts" ON "public"."contact_predictive_roadmap" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c186$;
  END IF;
END $p186$;
DO $p187$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_predictive_roadmap' AND policyname = 'Users can update roadmap for their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c187$DROP POLICY IF EXISTS "Users can update roadmap for their contacts" ON "public"."contact_predictive_roadmap"$c187$;
    EXECUTE $c187$CREATE POLICY "Users can update roadmap for their contacts" ON "public"."contact_predictive_roadmap" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c187$;
  END IF;
END $p187$;
DO $p188$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_predictive_roadmap' AND policyname = 'Users can view predictive roadmap for their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_predictive_roadmap.contact_id) AND ((c.user_id = ( SELECT auth.uid() AS uid)) OR ((( SELECT auth.jwt() AS jwt) ->> ''role''::text) = ''service_role''::text)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c188$DROP POLICY IF EXISTS "Users can view predictive roadmap for their contacts" ON "public"."contact_predictive_roadmap"$c188$;
    EXECUTE $c188$CREATE POLICY "Users can view predictive roadmap for their contacts" ON "public"."contact_predictive_roadmap" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_predictive_roadmap.contact_id) AND ((c.user_id = ( SELECT auth.uid() AS uid)) OR ((( SELECT auth.jwt() AS jwt) ->> 'role'::text) = 'service_role'::text))))))$c188$;
  END IF;
END $p188$;
DO $p189$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_predictive_roadmap' AND policyname = 'Users can view roadmap for their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c189$DROP POLICY IF EXISTS "Users can view roadmap for their contacts" ON "public"."contact_predictive_roadmap"$c189$;
    EXECUTE $c189$CREATE POLICY "Users can view roadmap for their contacts" ON "public"."contact_predictive_roadmap" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c189$;
  END IF;
END $p189$;
DO $p190$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can create their own contact preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c190$DROP POLICY IF EXISTS "Users can create their own contact preferences" ON "public"."contact_preferences"$c190$;
    EXECUTE $c190$CREATE POLICY "Users can create their own contact preferences" ON "public"."contact_preferences" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c190$;
  END IF;
END $p190$;
DO $p191$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c191$DROP POLICY IF EXISTS "Users can delete own" ON "public"."contact_preferences"$c191$;
    EXECUTE $c191$CREATE POLICY "Users can delete own" ON "public"."contact_preferences" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c191$;
  END IF;
END $p191$;
DO $p192$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can delete their own contact preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c192$DROP POLICY IF EXISTS "Users can delete their own contact preferences" ON "public"."contact_preferences"$c192$;
    EXECUTE $c192$CREATE POLICY "Users can delete their own contact preferences" ON "public"."contact_preferences" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c192$;
  END IF;
END $p192$;
DO $p193$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c193$DROP POLICY IF EXISTS "Users can insert own" ON "public"."contact_preferences"$c193$;
    EXECUTE $c193$CREATE POLICY "Users can insert own" ON "public"."contact_preferences" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c193$;
  END IF;
END $p193$;
DO $p194$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c194$DROP POLICY IF EXISTS "Users can update own" ON "public"."contact_preferences"$c194$;
    EXECUTE $c194$CREATE POLICY "Users can update own" ON "public"."contact_preferences" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c194$;
  END IF;
END $p194$;
DO $p195$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can update their own contact preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c195$DROP POLICY IF EXISTS "Users can update their own contact preferences" ON "public"."contact_preferences"$c195$;
    EXECUTE $c195$CREATE POLICY "Users can update their own contact preferences" ON "public"."contact_preferences" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c195$;
  END IF;
END $p195$;
DO $p196$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c196$DROP POLICY IF EXISTS "Users can view own" ON "public"."contact_preferences"$c196$;
    EXECUTE $c196$CREATE POLICY "Users can view own" ON "public"."contact_preferences" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c196$;
  END IF;
END $p196$;
DO $p197$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences' AND policyname = 'Users can view their own contact preferences'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c197$DROP POLICY IF EXISTS "Users can view their own contact preferences" ON "public"."contact_preferences"$c197$;
    EXECUTE $c197$CREATE POLICY "Users can view their own contact preferences" ON "public"."contact_preferences" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c197$;
  END IF;
END $p197$;
DO $p198$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_preferences_audit' AND policyname = 'Users can view their own preferences audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c198$DROP POLICY IF EXISTS "Users can view their own preferences audit" ON "public"."contact_preferences_audit"$c198$;
    EXECUTE $c198$CREATE POLICY "Users can view their own preferences audit" ON "public"."contact_preferences_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c198$;
  END IF;
END $p198$;
DO $p199$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c199$DROP POLICY IF EXISTS "Users can delete own" ON "public"."contact_relatives"$c199$;
    EXECUTE $c199$CREATE POLICY "Users can delete own" ON "public"."contact_relatives" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c199$;
  END IF;
END $p199$;
DO $p200$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can delete their own contact_relatives'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c200$DROP POLICY IF EXISTS "Users can delete their own contact_relatives" ON "public"."contact_relatives"$c200$;
    EXECUTE $c200$CREATE POLICY "Users can delete their own contact_relatives" ON "public"."contact_relatives" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c200$;
  END IF;
END $p200$;
DO $p201$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c201$DROP POLICY IF EXISTS "Users can insert own" ON "public"."contact_relatives"$c201$;
    EXECUTE $c201$CREATE POLICY "Users can insert own" ON "public"."contact_relatives" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c201$;
  END IF;
END $p201$;
DO $p202$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can insert their own contact_relatives'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c202$DROP POLICY IF EXISTS "Users can insert their own contact_relatives" ON "public"."contact_relatives"$c202$;
    EXECUTE $c202$CREATE POLICY "Users can insert their own contact_relatives" ON "public"."contact_relatives" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c202$;
  END IF;
END $p202$;
DO $p203$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c203$DROP POLICY IF EXISTS "Users can update own" ON "public"."contact_relatives"$c203$;
    EXECUTE $c203$CREATE POLICY "Users can update own" ON "public"."contact_relatives" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c203$;
  END IF;
END $p203$;
DO $p204$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can update their own contact_relatives'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c204$DROP POLICY IF EXISTS "Users can update their own contact_relatives" ON "public"."contact_relatives"$c204$;
    EXECUTE $c204$CREATE POLICY "Users can update their own contact_relatives" ON "public"."contact_relatives" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c204$;
  END IF;
END $p204$;
DO $p205$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c205$DROP POLICY IF EXISTS "Users can view own" ON "public"."contact_relatives"$c205$;
    EXECUTE $c205$CREATE POLICY "Users can view own" ON "public"."contact_relatives" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c205$;
  END IF;
END $p205$;
DO $p206$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives' AND policyname = 'Users can view their own contact_relatives'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c206$DROP POLICY IF EXISTS "Users can view their own contact_relatives" ON "public"."contact_relatives"$c206$;
    EXECUTE $c206$CREATE POLICY "Users can view their own contact_relatives" ON "public"."contact_relatives" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c206$;
  END IF;
END $p206$;
DO $p207$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_relatives_audit' AND policyname = 'Users can view their own relatives audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c207$DROP POLICY IF EXISTS "Users can view their own relatives audit" ON "public"."contact_relatives_audit"$c207$;
    EXECUTE $c207$CREATE POLICY "Users can view their own relatives audit" ON "public"."contact_relatives_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c207$;
  END IF;
END $p207$;
DO $p208$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_report_overrides' AND policyname = 'Users can insert report overrides'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c208$DROP POLICY IF EXISTS "Users can insert report overrides" ON "public"."contact_report_overrides"$c208$;
    EXECUTE $c208$CREATE POLICY "Users can insert report overrides" ON "public"."contact_report_overrides" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c208$;
  END IF;
END $p208$;
DO $p209$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_report_overrides' AND policyname = 'Users can update report overrides'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c209$DROP POLICY IF EXISTS "Users can update report overrides" ON "public"."contact_report_overrides"$c209$;
    EXECUTE $c209$CREATE POLICY "Users can update report overrides" ON "public"."contact_report_overrides" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c209$;
  END IF;
END $p209$;
DO $p210$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_report_overrides' AND policyname = 'Users can view report overrides'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c210$DROP POLICY IF EXISTS "Users can view report overrides" ON "public"."contact_report_overrides"$c210$;
    EXECUTE $c210$CREATE POLICY "Users can view report overrides" ON "public"."contact_report_overrides" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c210$;
  END IF;
END $p210$;
DO $p211$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_social_media' AND policyname = 'contact_social_media_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_social_media.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_social_media.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c211$DROP POLICY IF EXISTS "contact_social_media_owner_or_admin_mfa" ON "public"."contact_social_media"$c211$;
    EXECUTE $c211$CREATE POLICY "contact_social_media_owner_or_admin_mfa" ON "public"."contact_social_media" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_social_media.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = contact_social_media.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c211$;
  END IF;
END $p211$;
DO $p212$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c212$DROP POLICY IF EXISTS "Users can delete own" ON "public"."contact_time_analysis"$c212$;
    EXECUTE $c212$CREATE POLICY "Users can delete own" ON "public"."contact_time_analysis" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c212$;
  END IF;
END $p212$;
DO $p213$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can delete their own contact time analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c213$DROP POLICY IF EXISTS "Users can delete their own contact time analysis" ON "public"."contact_time_analysis"$c213$;
    EXECUTE $c213$CREATE POLICY "Users can delete their own contact time analysis" ON "public"."contact_time_analysis" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c213$;
  END IF;
END $p213$;
DO $p214$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c214$DROP POLICY IF EXISTS "Users can insert own" ON "public"."contact_time_analysis"$c214$;
    EXECUTE $c214$CREATE POLICY "Users can insert own" ON "public"."contact_time_analysis" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c214$;
  END IF;
END $p214$;
DO $p215$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can insert their own contact time analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c215$DROP POLICY IF EXISTS "Users can insert their own contact time analysis" ON "public"."contact_time_analysis"$c215$;
    EXECUTE $c215$CREATE POLICY "Users can insert their own contact time analysis" ON "public"."contact_time_analysis" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c215$;
  END IF;
END $p215$;
DO $p216$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c216$DROP POLICY IF EXISTS "Users can update own" ON "public"."contact_time_analysis"$c216$;
    EXECUTE $c216$CREATE POLICY "Users can update own" ON "public"."contact_time_analysis" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c216$;
  END IF;
END $p216$;
DO $p217$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can update their own contact time analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c217$DROP POLICY IF EXISTS "Users can update their own contact time analysis" ON "public"."contact_time_analysis"$c217$;
    EXECUTE $c217$CREATE POLICY "Users can update their own contact time analysis" ON "public"."contact_time_analysis" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c217$;
  END IF;
END $p217$;
DO $p218$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c218$DROP POLICY IF EXISTS "Users can view own" ON "public"."contact_time_analysis"$c218$;
    EXECUTE $c218$CREATE POLICY "Users can view own" ON "public"."contact_time_analysis" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c218$;
  END IF;
END $p218$;
DO $p219$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis' AND policyname = 'Users can view their own contact time analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c219$DROP POLICY IF EXISTS "Users can view their own contact time analysis" ON "public"."contact_time_analysis"$c219$;
    EXECUTE $c219$CREATE POLICY "Users can view their own contact time analysis" ON "public"."contact_time_analysis" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c219$;
  END IF;
END $p219$;
DO $p220$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contact_time_analysis_audit' AND policyname = 'Users can view their own analysis audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c220$DROP POLICY IF EXISTS "Users can view their own analysis audit" ON "public"."contact_time_analysis_audit"$c220$;
    EXECUTE $c220$CREATE POLICY "Users can view their own analysis audit" ON "public"."contact_time_analysis_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c220$;
  END IF;
END $p220$;
DO $p221$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'Users can access their own contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c221$DROP POLICY IF EXISTS "Users can access their own contacts" ON "public"."contacts"$c221$;
    EXECUTE $c221$CREATE POLICY "Users can access their own contacts" ON "public"."contacts" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c221$;
  END IF;
END $p221$;
DO $p222$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'Users can delete their own contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c222$DROP POLICY IF EXISTS "Users can delete their own contacts" ON "public"."contacts"$c222$;
    EXECUTE $c222$CREATE POLICY "Users can delete their own contacts" ON "public"."contacts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c222$;
  END IF;
END $p222$;
DO $p223$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'Users can insert their own contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c223$DROP POLICY IF EXISTS "Users can insert their own contacts" ON "public"."contacts"$c223$;
    EXECUTE $c223$CREATE POLICY "Users can insert their own contacts" ON "public"."contacts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c223$;
  END IF;
END $p223$;
DO $p224$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'Users can update their own contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c224$DROP POLICY IF EXISTS "Users can update their own contacts" ON "public"."contacts"$c224$;
    EXECUTE $c224$CREATE POLICY "Users can update their own contacts" ON "public"."contacts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c224$;
  END IF;
END $p224$;
DO $p225$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'Users can view their own contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c225$DROP POLICY IF EXISTS "Users can view their own contacts" ON "public"."contacts"$c225$;
    EXECUTE $c225$CREATE POLICY "Users can view their own contacts" ON "public"."contacts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c225$;
  END IF;
END $p225$;
DO $p226$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'service_role_full_contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c226$DROP POLICY IF EXISTS "service_role_full_contacts" ON "public"."contacts"$c226$;
    EXECUTE $c226$CREATE POLICY "service_role_full_contacts" ON "public"."contacts" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c226$;
  END IF;
END $p226$;
DO $p227$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'singu_contacts_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c227$DROP POLICY IF EXISTS "singu_contacts_delete" ON "public"."contacts"$c227$;
    EXECUTE $c227$CREATE POLICY "singu_contacts_delete" ON "public"."contacts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c227$;
  END IF;
END $p227$;
DO $p228$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'singu_contacts_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c228$DROP POLICY IF EXISTS "singu_contacts_insert" ON "public"."contacts"$c228$;
    EXECUTE $c228$CREATE POLICY "singu_contacts_insert" ON "public"."contacts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c228$;
  END IF;
END $p228$;
DO $p229$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'singu_contacts_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c229$DROP POLICY IF EXISTS "singu_contacts_select" ON "public"."contacts"$c229$;
    EXECUTE $c229$CREATE POLICY "singu_contacts_select" ON "public"."contacts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c229$;
  END IF;
END $p229$;
DO $p230$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'contacts' AND policyname = 'singu_contacts_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c230$DROP POLICY IF EXISTS "singu_contacts_update" ON "public"."contacts"$c230$;
    EXECUTE $c230$CREATE POLICY "singu_contacts_update" ON "public"."contacts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c230$;
  END IF;
END $p230$;
DO $p231$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_analyses' AND policyname = 'conv_analyses_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c231$DROP POLICY IF EXISTS "conv_analyses_delete_own" ON "public"."conversation_analyses"$c231$;
    EXECUTE $c231$CREATE POLICY "conv_analyses_delete_own" ON "public"."conversation_analyses" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c231$;
  END IF;
END $p231$;
DO $p232$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_analyses' AND policyname = 'conv_analyses_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c232$DROP POLICY IF EXISTS "conv_analyses_insert_own" ON "public"."conversation_analyses"$c232$;
    EXECUTE $c232$CREATE POLICY "conv_analyses_insert_own" ON "public"."conversation_analyses" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c232$;
  END IF;
END $p232$;
DO $p233$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_analyses' AND policyname = 'conv_analyses_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c233$DROP POLICY IF EXISTS "conv_analyses_select_own" ON "public"."conversation_analyses"$c233$;
    EXECUTE $c233$CREATE POLICY "conv_analyses_select_own" ON "public"."conversation_analyses" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c233$;
  END IF;
END $p233$;
DO $p234$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_analyses' AND policyname = 'conv_analyses_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c234$DROP POLICY IF EXISTS "conv_analyses_update_own" ON "public"."conversation_analyses"$c234$;
    EXECUTE $c234$CREATE POLICY "conv_analyses_update_own" ON "public"."conversation_analyses" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c234$;
  END IF;
END $p234$;
DO $p235$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_topics_catalog' AND policyname = 'conv_topics_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c235$DROP POLICY IF EXISTS "conv_topics_delete_own" ON "public"."conversation_topics_catalog"$c235$;
    EXECUTE $c235$CREATE POLICY "conv_topics_delete_own" ON "public"."conversation_topics_catalog" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c235$;
  END IF;
END $p235$;
DO $p236$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_topics_catalog' AND policyname = 'conv_topics_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c236$DROP POLICY IF EXISTS "conv_topics_insert_own" ON "public"."conversation_topics_catalog"$c236$;
    EXECUTE $c236$CREATE POLICY "conv_topics_insert_own" ON "public"."conversation_topics_catalog" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c236$;
  END IF;
END $p236$;
DO $p237$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_topics_catalog' AND policyname = 'conv_topics_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c237$DROP POLICY IF EXISTS "conv_topics_select_own" ON "public"."conversation_topics_catalog"$c237$;
    EXECUTE $c237$CREATE POLICY "conv_topics_select_own" ON "public"."conversation_topics_catalog" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c237$;
  END IF;
END $p237$;
DO $p238$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversation_topics_catalog' AND policyname = 'conv_topics_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c238$DROP POLICY IF EXISTS "conv_topics_update_own" ON "public"."conversation_topics_catalog"$c238$;
    EXECUTE $c238$CREATE POLICY "conv_topics_update_own" ON "public"."conversation_topics_catalog" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c238$;
  END IF;
END $p238$;
DO $p239$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversational_search_cache' AND policyname = 'users delete own conv cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c239$DROP POLICY IF EXISTS "users delete own conv cache" ON "public"."conversational_search_cache"$c239$;
    EXECUTE $c239$CREATE POLICY "users delete own conv cache" ON "public"."conversational_search_cache" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c239$;
  END IF;
END $p239$;
DO $p240$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversational_search_cache' AND policyname = 'users insert own conv cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c240$DROP POLICY IF EXISTS "users insert own conv cache" ON "public"."conversational_search_cache"$c240$;
    EXECUTE $c240$CREATE POLICY "users insert own conv cache" ON "public"."conversational_search_cache" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c240$;
  END IF;
END $p240$;
DO $p241$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversational_search_cache' AND policyname = 'users read own conv cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c241$DROP POLICY IF EXISTS "users read own conv cache" ON "public"."conversational_search_cache"$c241$;
    EXECUTE $c241$CREATE POLICY "users read own conv cache" ON "public"."conversational_search_cache" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c241$;
  END IF;
END $p241$;
DO $p242$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'conversational_search_cache' AND policyname = 'users update own conv cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c242$DROP POLICY IF EXISTS "users update own conv cache" ON "public"."conversational_search_cache"$c242$;
    EXECUTE $c242$CREATE POLICY "users update own conv cache" ON "public"."conversational_search_cache" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c242$;
  END IF;
END $p242$;
DO $p243$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_alerts' AND policyname = 'Users can manage their own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c243$DROP POLICY IF EXISTS "Users can manage their own alerts" ON "public"."crm_alerts"$c243$;
    EXECUTE $c243$CREATE POLICY "Users can manage their own alerts" ON "public"."crm_alerts" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c243$;
  END IF;
END $p243$;
DO $p244$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_automation_logs' AND policyname = 'Users can view their own automation logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c244$DROP POLICY IF EXISTS "Users can view their own automation logs" ON "public"."crm_automation_logs"$c244$;
    EXECUTE $c244$CREATE POLICY "Users can view their own automation logs" ON "public"."crm_automation_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c244$;
  END IF;
END $p244$;
DO $p245$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_automation_reprocess_queue' AND policyname = 'Users can view their own reprocess queue'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IN ( SELECT crm_automation_logs.user_id
   FROM crm_automation_logs
  WHERE (crm_automation_logs.id = crm_automation_reprocess_queue.log_id)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c245$DROP POLICY IF EXISTS "Users can view their own reprocess queue" ON "public"."crm_automation_reprocess_queue"$c245$;
    EXECUTE $c245$CREATE POLICY "Users can view their own reprocess queue" ON "public"."crm_automation_reprocess_queue" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IN ( SELECT crm_automation_logs.user_id
   FROM crm_automation_logs
  WHERE (crm_automation_logs.id = crm_automation_reprocess_queue.log_id))))$c245$;
  END IF;
END $p245$;
DO $p246$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_cadence_rules' AND policyname = 'Users can manage their own cadence rules'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c246$DROP POLICY IF EXISTS "Users can manage their own cadence rules" ON "public"."crm_cadence_rules"$c246$;
    EXECUTE $c246$CREATE POLICY "Users can manage their own cadence rules" ON "public"."crm_cadence_rules" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c246$;
  END IF;
END $p246$;
DO $p247$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_consent_audit_logs' AND policyname = 'Users can insert their own consent logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c247$DROP POLICY IF EXISTS "Users can insert their own consent logs" ON "public"."crm_consent_audit_logs"$c247$;
    EXECUTE $c247$CREATE POLICY "Users can insert their own consent logs" ON "public"."crm_consent_audit_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c247$;
  END IF;
END $p247$;
DO $p248$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_metric_overrides' AND policyname = 'Users can manage their own overrides'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c248$DROP POLICY IF EXISTS "Users can manage their own overrides" ON "public"."crm_metric_overrides"$c248$;
    EXECUTE $c248$CREATE POLICY "Users can manage their own overrides" ON "public"."crm_metric_overrides" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c248$;
  END IF;
END $p248$;
DO $p249$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_objection_intelligence' AND policyname = 'crm_objection_intelligence_contact_owner_or_admin'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = crm_objection_intelligence.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = crm_objection_intelligence.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role))') THEN
    EXECUTE $c249$DROP POLICY IF EXISTS "crm_objection_intelligence_contact_owner_or_admin" ON "public"."crm_objection_intelligence"$c249$;
    EXECUTE $c249$CREATE POLICY "crm_objection_intelligence_contact_owner_or_admin" ON "public"."crm_objection_intelligence" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = crm_objection_intelligence.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role))) WITH CHECK (((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = crm_objection_intelligence.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role)))$c249$;
  END IF;
END $p249$;
DO $p250$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'crm_relationship_audit_logs' AND policyname = 'Users can view their own relationship audit logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c250$DROP POLICY IF EXISTS "Users can view their own relationship audit logs" ON "public"."crm_relationship_audit_logs"$c250$;
    EXECUTE $c250$CREATE POLICY "Users can view their own relationship audit logs" ON "public"."crm_relationship_audit_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c250$;
  END IF;
END $p250$;
DO $p251$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_accounts' AND policyname = 'cs_accounts_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c251$DROP POLICY IF EXISTS "cs_accounts_delete" ON "public"."cs_accounts"$c251$;
    EXECUTE $c251$CREATE POLICY "cs_accounts_delete" ON "public"."cs_accounts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c251$;
  END IF;
END $p251$;
DO $p252$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_accounts' AND policyname = 'cs_accounts_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c252$DROP POLICY IF EXISTS "cs_accounts_insert" ON "public"."cs_accounts"$c252$;
    EXECUTE $c252$CREATE POLICY "cs_accounts_insert" ON "public"."cs_accounts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c252$;
  END IF;
END $p252$;
DO $p253$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_accounts' AND policyname = 'cs_accounts_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c253$DROP POLICY IF EXISTS "cs_accounts_select" ON "public"."cs_accounts"$c253$;
    EXECUTE $c253$CREATE POLICY "cs_accounts_select" ON "public"."cs_accounts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c253$;
  END IF;
END $p253$;
DO $p254$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_accounts' AND policyname = 'cs_accounts_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c254$DROP POLICY IF EXISTS "cs_accounts_update" ON "public"."cs_accounts"$c254$;
    EXECUTE $c254$CREATE POLICY "cs_accounts_update" ON "public"."cs_accounts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c254$;
  END IF;
END $p254$;
DO $p255$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_health_signals' AND policyname = 'cs_signals_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c255$DROP POLICY IF EXISTS "cs_signals_delete" ON "public"."cs_health_signals"$c255$;
    EXECUTE $c255$CREATE POLICY "cs_signals_delete" ON "public"."cs_health_signals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c255$;
  END IF;
END $p255$;
DO $p256$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_health_signals' AND policyname = 'cs_signals_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c256$DROP POLICY IF EXISTS "cs_signals_insert" ON "public"."cs_health_signals"$c256$;
    EXECUTE $c256$CREATE POLICY "cs_signals_insert" ON "public"."cs_health_signals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c256$;
  END IF;
END $p256$;
DO $p257$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_health_signals' AND policyname = 'cs_signals_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c257$DROP POLICY IF EXISTS "cs_signals_select" ON "public"."cs_health_signals"$c257$;
    EXECUTE $c257$CREATE POLICY "cs_signals_select" ON "public"."cs_health_signals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c257$;
  END IF;
END $p257$;
DO $p258$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_health_signals' AND policyname = 'cs_signals_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c258$DROP POLICY IF EXISTS "cs_signals_update" ON "public"."cs_health_signals"$c258$;
    EXECUTE $c258$CREATE POLICY "cs_signals_update" ON "public"."cs_health_signals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c258$;
  END IF;
END $p258$;
DO $p259$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_nps_responses' AND policyname = 'cs_nps_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c259$DROP POLICY IF EXISTS "cs_nps_delete" ON "public"."cs_nps_responses"$c259$;
    EXECUTE $c259$CREATE POLICY "cs_nps_delete" ON "public"."cs_nps_responses" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c259$;
  END IF;
END $p259$;
DO $p260$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_nps_responses' AND policyname = 'cs_nps_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c260$DROP POLICY IF EXISTS "cs_nps_insert" ON "public"."cs_nps_responses"$c260$;
    EXECUTE $c260$CREATE POLICY "cs_nps_insert" ON "public"."cs_nps_responses" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c260$;
  END IF;
END $p260$;
DO $p261$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_nps_responses' AND policyname = 'cs_nps_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c261$DROP POLICY IF EXISTS "cs_nps_select" ON "public"."cs_nps_responses"$c261$;
    EXECUTE $c261$CREATE POLICY "cs_nps_select" ON "public"."cs_nps_responses" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c261$;
  END IF;
END $p261$;
DO $p262$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_nps_responses' AND policyname = 'cs_nps_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c262$DROP POLICY IF EXISTS "cs_nps_update" ON "public"."cs_nps_responses"$c262$;
    EXECUTE $c262$CREATE POLICY "cs_nps_update" ON "public"."cs_nps_responses" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c262$;
  END IF;
END $p262$;
DO $p263$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_qbrs' AND policyname = 'cs_qbrs_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c263$DROP POLICY IF EXISTS "cs_qbrs_delete" ON "public"."cs_qbrs"$c263$;
    EXECUTE $c263$CREATE POLICY "cs_qbrs_delete" ON "public"."cs_qbrs" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c263$;
  END IF;
END $p263$;
DO $p264$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_qbrs' AND policyname = 'cs_qbrs_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c264$DROP POLICY IF EXISTS "cs_qbrs_insert" ON "public"."cs_qbrs"$c264$;
    EXECUTE $c264$CREATE POLICY "cs_qbrs_insert" ON "public"."cs_qbrs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c264$;
  END IF;
END $p264$;
DO $p265$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_qbrs' AND policyname = 'cs_qbrs_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c265$DROP POLICY IF EXISTS "cs_qbrs_select" ON "public"."cs_qbrs"$c265$;
    EXECUTE $c265$CREATE POLICY "cs_qbrs_select" ON "public"."cs_qbrs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c265$;
  END IF;
END $p265$;
DO $p266$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_qbrs' AND policyname = 'cs_qbrs_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c266$DROP POLICY IF EXISTS "cs_qbrs_update" ON "public"."cs_qbrs"$c266$;
    EXECUTE $c266$CREATE POLICY "cs_qbrs_update" ON "public"."cs_qbrs" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c266$;
  END IF;
END $p266$;
DO $p267$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_renewals' AND policyname = 'cs_renewals_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c267$DROP POLICY IF EXISTS "cs_renewals_delete" ON "public"."cs_renewals"$c267$;
    EXECUTE $c267$CREATE POLICY "cs_renewals_delete" ON "public"."cs_renewals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c267$;
  END IF;
END $p267$;
DO $p268$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_renewals' AND policyname = 'cs_renewals_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c268$DROP POLICY IF EXISTS "cs_renewals_insert" ON "public"."cs_renewals"$c268$;
    EXECUTE $c268$CREATE POLICY "cs_renewals_insert" ON "public"."cs_renewals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c268$;
  END IF;
END $p268$;
DO $p269$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_renewals' AND policyname = 'cs_renewals_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c269$DROP POLICY IF EXISTS "cs_renewals_select" ON "public"."cs_renewals"$c269$;
    EXECUTE $c269$CREATE POLICY "cs_renewals_select" ON "public"."cs_renewals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c269$;
  END IF;
END $p269$;
DO $p270$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'cs_renewals' AND policyname = 'cs_renewals_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c270$DROP POLICY IF EXISTS "cs_renewals_update" ON "public"."cs_renewals"$c270$;
    EXECUTE $c270$CREATE POLICY "cs_renewals_update" ON "public"."cs_renewals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c270$;
  END IF;
END $p270$;
DO $p271$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'csat_surveys' AND policyname = 'Users manage own csat surveys'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c271$DROP POLICY IF EXISTS "Users manage own csat surveys" ON "public"."csat_surveys"$c271$;
    EXECUTE $c271$CREATE POLICY "Users manage own csat surveys" ON "public"."csat_surveys" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c271$;
  END IF;
END $p271$;
DO $p272$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_field_values' AND policyname = 'Users manage own custom field values'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c272$DROP POLICY IF EXISTS "Users manage own custom field values" ON "public"."custom_field_values"$c272$;
    EXECUTE $c272$CREATE POLICY "Users manage own custom field values" ON "public"."custom_field_values" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c272$;
  END IF;
END $p272$;
DO $p273$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_field_values' AND policyname = 'custom_field_values_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c273$DROP POLICY IF EXISTS "custom_field_values_delete" ON "public"."custom_field_values"$c273$;
    EXECUTE $c273$CREATE POLICY "custom_field_values_delete" ON "public"."custom_field_values" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c273$;
  END IF;
END $p273$;
DO $p274$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_field_values' AND policyname = 'custom_field_values_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c274$DROP POLICY IF EXISTS "custom_field_values_insert" ON "public"."custom_field_values"$c274$;
    EXECUTE $c274$CREATE POLICY "custom_field_values_insert" ON "public"."custom_field_values" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c274$;
  END IF;
END $p274$;
DO $p275$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_field_values' AND policyname = 'custom_field_values_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c275$DROP POLICY IF EXISTS "custom_field_values_update" ON "public"."custom_field_values"$c275$;
    EXECUTE $c275$CREATE POLICY "custom_field_values_update" ON "public"."custom_field_values" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c275$;
  END IF;
END $p275$;
DO $p276$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_fields' AND policyname = 'Users manage own custom fields'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c276$DROP POLICY IF EXISTS "Users manage own custom fields" ON "public"."custom_fields"$c276$;
    EXECUTE $c276$CREATE POLICY "Users manage own custom fields" ON "public"."custom_fields" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c276$;
  END IF;
END $p276$;
DO $p277$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_fields' AND policyname = 'custom_fields_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c277$DROP POLICY IF EXISTS "custom_fields_delete" ON "public"."custom_fields"$c277$;
    EXECUTE $c277$CREATE POLICY "custom_fields_delete" ON "public"."custom_fields" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c277$;
  END IF;
END $p277$;
DO $p278$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_fields' AND policyname = 'custom_fields_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c278$DROP POLICY IF EXISTS "custom_fields_insert" ON "public"."custom_fields"$c278$;
    EXECUTE $c278$CREATE POLICY "custom_fields_insert" ON "public"."custom_fields" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c278$;
  END IF;
END $p278$;
DO $p279$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'custom_fields' AND policyname = 'custom_fields_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c279$DROP POLICY IF EXISTS "custom_fields_update" ON "public"."custom_fields"$c279$;
    EXECUTE $c279$CREATE POLICY "custom_fields_update" ON "public"."custom_fields" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c279$;
  END IF;
END $p279$;
DO $p280$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_ownership_history' AND policyname = 'customer_ownership_history_admin_mfa_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c280$DROP POLICY IF EXISTS "customer_ownership_history_admin_mfa_delete" ON "public"."customer_ownership_history"$c280$;
    EXECUTE $c280$CREATE POLICY "customer_ownership_history_admin_mfa_delete" ON "public"."customer_ownership_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))$c280$;
  END IF;
END $p280$;
DO $p281$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_ownership_history' AND policyname = 'customer_ownership_history_admin_mfa_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))') THEN
    EXECUTE $c281$DROP POLICY IF EXISTS "customer_ownership_history_admin_mfa_insert" ON "public"."customer_ownership_history"$c281$;
    EXECUTE $c281$CREATE POLICY "customer_ownership_history_admin_mfa_insert" ON "public"."customer_ownership_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))$c281$;
  END IF;
END $p281$;
DO $p282$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_ownership_history' AND policyname = 'customer_ownership_history_admin_mfa_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))' AND coalesce(with_check, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))') THEN
    EXECUTE $c282$DROP POLICY IF EXISTS "customer_ownership_history_admin_mfa_update" ON "public"."customer_ownership_history"$c282$;
    EXECUTE $c282$CREATE POLICY "customer_ownership_history_admin_mfa_update" ON "public"."customer_ownership_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))) WITH CHECK ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))$c282$;
  END IF;
END $p282$;
DO $p283$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_ownership_history' AND policyname = 'customer_ownership_history_owner_or_admin_mfa_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((((customer_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((customer_id IS NULL) OR (EXISTS ( SELECT 1
   FROM (customers cu
     JOIN companies co ON ((co.id = cu.company_id)))
  WHERE ((cu.id = customer_ownership_history.customer_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid)))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM companies co
  WHERE ((co.id = customer_ownership_history.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c283$DROP POLICY IF EXISTS "customer_ownership_history_owner_or_admin_mfa_select" ON "public"."customer_ownership_history"$c283$;
    EXECUTE $c283$CREATE POLICY "customer_ownership_history_owner_or_admin_mfa_select" ON "public"."customer_ownership_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((((customer_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((customer_id IS NULL) OR (EXISTS ( SELECT 1
   FROM (customers cu
     JOIN companies co ON ((co.id = cu.company_id)))
  WHERE ((cu.id = customer_ownership_history.customer_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid)))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM companies co
  WHERE ((co.id = customer_ownership_history.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c283$;
  END IF;
END $p283$;
DO $p284$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_ownership_history' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c284$DROP POLICY IF EXISTS "service_full" ON "public"."customer_ownership_history"$c284$;
    EXECUTE $c284$CREATE POLICY "service_full" ON "public"."customer_ownership_history" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c284$;
  END IF;
END $p284$;
DO $p285$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_sdr_history' AND policyname = 'customer_sdr_history_admin_mfa_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c285$DROP POLICY IF EXISTS "customer_sdr_history_admin_mfa_delete" ON "public"."customer_sdr_history"$c285$;
    EXECUTE $c285$CREATE POLICY "customer_sdr_history_admin_mfa_delete" ON "public"."customer_sdr_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))$c285$;
  END IF;
END $p285$;
DO $p286$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_sdr_history' AND policyname = 'customer_sdr_history_admin_mfa_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))') THEN
    EXECUTE $c286$DROP POLICY IF EXISTS "customer_sdr_history_admin_mfa_insert" ON "public"."customer_sdr_history"$c286$;
    EXECUTE $c286$CREATE POLICY "customer_sdr_history_admin_mfa_insert" ON "public"."customer_sdr_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))$c286$;
  END IF;
END $p286$;
DO $p287$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_sdr_history' AND policyname = 'customer_sdr_history_admin_mfa_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))' AND coalesce(with_check, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))') THEN
    EXECUTE $c287$DROP POLICY IF EXISTS "customer_sdr_history_admin_mfa_update" ON "public"."customer_sdr_history"$c287$;
    EXECUTE $c287$CREATE POLICY "customer_sdr_history_admin_mfa_update" ON "public"."customer_sdr_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))) WITH CHECK ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))$c287$;
  END IF;
END $p287$;
DO $p288$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_sdr_history' AND policyname = 'customer_sdr_history_owner_or_admin_mfa_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((((customer_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((customer_id IS NULL) OR (EXISTS ( SELECT 1
   FROM (customers cu
     JOIN companies co ON ((co.id = cu.company_id)))
  WHERE ((cu.id = customer_sdr_history.customer_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid)))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM companies co
  WHERE ((co.id = customer_sdr_history.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c288$DROP POLICY IF EXISTS "customer_sdr_history_owner_or_admin_mfa_select" ON "public"."customer_sdr_history"$c288$;
    EXECUTE $c288$CREATE POLICY "customer_sdr_history_owner_or_admin_mfa_select" ON "public"."customer_sdr_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((((customer_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((customer_id IS NULL) OR (EXISTS ( SELECT 1
   FROM (customers cu
     JOIN companies co ON ((co.id = cu.company_id)))
  WHERE ((cu.id = customer_sdr_history.customer_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid)))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM companies co
  WHERE ((co.id = customer_sdr_history.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c288$;
  END IF;
END $p288$;
DO $p289$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'customer_sdr_history' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c289$DROP POLICY IF EXISTS "service_full" ON "public"."customer_sdr_history"$c289$;
    EXECUTE $c289$CREATE POLICY "service_full" ON "public"."customer_sdr_history" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c289$;
  END IF;
END $p289$;
DO $p290$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'daily_challenges' AND policyname = 'daily_challenges_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c290$DROP POLICY IF EXISTS "daily_challenges_all" ON "public"."daily_challenges"$c290$;
    EXECUTE $c290$CREATE POLICY "daily_challenges_all" ON "public"."daily_challenges" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c290$;
  END IF;
END $p290$;
DO $p291$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'data_quality_audits' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c291$DROP POLICY IF EXISTS "read_only_auth" ON "public"."data_quality_audits"$c291$;
    EXECUTE $c291$CREATE POLICY "read_only_auth" ON "public"."data_quality_audits" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c291$;
  END IF;
END $p291$;
DO $p292$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'data_quality_audits' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c292$DROP POLICY IF EXISTS "service_full" ON "public"."data_quality_audits"$c292$;
    EXECUTE $c292$CREATE POLICY "service_full" ON "public"."data_quality_audits" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c292$;
  END IF;
END $p292$;
DO $p293$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_competitors' AND policyname = 'deal_competitors_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c293$DROP POLICY IF EXISTS "deal_competitors_all" ON "public"."deal_competitors"$c293$;
    EXECUTE $c293$CREATE POLICY "deal_competitors_all" ON "public"."deal_competitors" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c293$;
  END IF;
END $p293$;
DO $p294$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_forecasts' AND policyname = 'own deal_forecasts delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c294$DROP POLICY IF EXISTS "own deal_forecasts delete" ON "public"."deal_forecasts"$c294$;
    EXECUTE $c294$CREATE POLICY "own deal_forecasts delete" ON "public"."deal_forecasts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c294$;
  END IF;
END $p294$;
DO $p295$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_forecasts' AND policyname = 'own deal_forecasts insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c295$DROP POLICY IF EXISTS "own deal_forecasts insert" ON "public"."deal_forecasts"$c295$;
    EXECUTE $c295$CREATE POLICY "own deal_forecasts insert" ON "public"."deal_forecasts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c295$;
  END IF;
END $p295$;
DO $p296$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_forecasts' AND policyname = 'own deal_forecasts select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c296$DROP POLICY IF EXISTS "own deal_forecasts select" ON "public"."deal_forecasts"$c296$;
    EXECUTE $c296$CREATE POLICY "own deal_forecasts select" ON "public"."deal_forecasts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c296$;
  END IF;
END $p296$;
DO $p297$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_forecasts' AND policyname = 'own deal_forecasts update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c297$DROP POLICY IF EXISTS "own deal_forecasts update" ON "public"."deal_forecasts"$c297$;
    EXECUTE $c297$CREATE POLICY "own deal_forecasts update" ON "public"."deal_forecasts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c297$;
  END IF;
END $p297$;
DO $p298$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_room_activities' AND policyname = 'owner_all_act'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c298$DROP POLICY IF EXISTS "owner_all_act" ON "public"."deal_room_activities"$c298$;
    EXECUTE $c298$CREATE POLICY "owner_all_act" ON "public"."deal_room_activities" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c298$;
  END IF;
END $p298$;
DO $p299$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_room_comments' AND policyname = 'owner_all_cmt'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c299$DROP POLICY IF EXISTS "owner_all_cmt" ON "public"."deal_room_comments"$c299$;
    EXECUTE $c299$CREATE POLICY "owner_all_cmt" ON "public"."deal_room_comments" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c299$;
  END IF;
END $p299$;
DO $p300$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_room_documents' AND policyname = 'owner_all_docs'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c300$DROP POLICY IF EXISTS "owner_all_docs" ON "public"."deal_room_documents"$c300$;
    EXECUTE $c300$CREATE POLICY "owner_all_docs" ON "public"."deal_room_documents" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c300$;
  END IF;
END $p300$;
DO $p301$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_room_milestones' AND policyname = 'owner_all_ms'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c301$DROP POLICY IF EXISTS "owner_all_ms" ON "public"."deal_room_milestones"$c301$;
    EXECUTE $c301$CREATE POLICY "owner_all_ms" ON "public"."deal_room_milestones" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c301$;
  END IF;
END $p301$;
DO $p302$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_room_stakeholders' AND policyname = 'owner_all_sh'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c302$DROP POLICY IF EXISTS "owner_all_sh" ON "public"."deal_room_stakeholders"$c302$;
    EXECUTE $c302$CREATE POLICY "owner_all_sh" ON "public"."deal_room_stakeholders" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c302$;
  END IF;
END $p302$;
DO $p303$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_rooms' AND policyname = 'owner_all_rooms'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c303$DROP POLICY IF EXISTS "owner_all_rooms" ON "public"."deal_rooms"$c303$;
    EXECUTE $c303$CREATE POLICY "owner_all_rooms" ON "public"."deal_rooms" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c303$;
  END IF;
END $p303$;
DO $p304$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deal_velocity_analysis' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c304$DROP POLICY IF EXISTS "service_full" ON "public"."deal_velocity_analysis"$c304$;
    EXECUTE $c304$CREATE POLICY "service_full" ON "public"."deal_velocity_analysis" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c304$;
  END IF;
END $p304$;
DO $p305$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'Users can delete their own deals'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c305$DROP POLICY IF EXISTS "Users can delete their own deals" ON "public"."deals"$c305$;
    EXECUTE $c305$CREATE POLICY "Users can delete their own deals" ON "public"."deals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c305$;
  END IF;
END $p305$;
DO $p306$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'Users can insert their own deals'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c306$DROP POLICY IF EXISTS "Users can insert their own deals" ON "public"."deals"$c306$;
    EXECUTE $c306$CREATE POLICY "Users can insert their own deals" ON "public"."deals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c306$;
  END IF;
END $p306$;
DO $p307$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'Users can update their own deals'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c307$DROP POLICY IF EXISTS "Users can update their own deals" ON "public"."deals"$c307$;
    EXECUTE $c307$CREATE POLICY "Users can update their own deals" ON "public"."deals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c307$;
  END IF;
END $p307$;
DO $p308$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'Users can view their own deals'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c308$DROP POLICY IF EXISTS "Users can view their own deals" ON "public"."deals"$c308$;
    EXECUTE $c308$CREATE POLICY "Users can view their own deals" ON "public"."deals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c308$;
  END IF;
END $p308$;
DO $p309$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'deals_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c309$DROP POLICY IF EXISTS "deals_delete" ON "public"."deals"$c309$;
    EXECUTE $c309$CREATE POLICY "deals_delete" ON "public"."deals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c309$;
  END IF;
END $p309$;
DO $p310$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'deals_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c310$DROP POLICY IF EXISTS "deals_insert" ON "public"."deals"$c310$;
    EXECUTE $c310$CREATE POLICY "deals_insert" ON "public"."deals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c310$;
  END IF;
END $p310$;
DO $p311$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'deals_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c311$DROP POLICY IF EXISTS "deals_select" ON "public"."deals"$c311$;
    EXECUTE $c311$CREATE POLICY "deals_select" ON "public"."deals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c311$;
  END IF;
END $p311$;
DO $p312$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'deals' AND policyname = 'deals_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c312$DROP POLICY IF EXISTS "deals_update" ON "public"."deals"$c312$;
    EXECUTE $c312$CREATE POLICY "deals_update" ON "public"."deals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c312$;
  END IF;
END $p312$;
DO $p313$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can create their own decision criteria'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c313$DROP POLICY IF EXISTS "Users can create their own decision criteria" ON "public"."decision_criteria"$c313$;
    EXECUTE $c313$CREATE POLICY "Users can create their own decision criteria" ON "public"."decision_criteria" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c313$;
  END IF;
END $p313$;
DO $p314$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c314$DROP POLICY IF EXISTS "Users can delete own" ON "public"."decision_criteria"$c314$;
    EXECUTE $c314$CREATE POLICY "Users can delete own" ON "public"."decision_criteria" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c314$;
  END IF;
END $p314$;
DO $p315$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can delete their own decision criteria'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c315$DROP POLICY IF EXISTS "Users can delete their own decision criteria" ON "public"."decision_criteria"$c315$;
    EXECUTE $c315$CREATE POLICY "Users can delete their own decision criteria" ON "public"."decision_criteria" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c315$;
  END IF;
END $p315$;
DO $p316$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c316$DROP POLICY IF EXISTS "Users can insert own" ON "public"."decision_criteria"$c316$;
    EXECUTE $c316$CREATE POLICY "Users can insert own" ON "public"."decision_criteria" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c316$;
  END IF;
END $p316$;
DO $p317$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c317$DROP POLICY IF EXISTS "Users can update own" ON "public"."decision_criteria"$c317$;
    EXECUTE $c317$CREATE POLICY "Users can update own" ON "public"."decision_criteria" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c317$;
  END IF;
END $p317$;
DO $p318$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can update their own decision criteria'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c318$DROP POLICY IF EXISTS "Users can update their own decision criteria" ON "public"."decision_criteria"$c318$;
    EXECUTE $c318$CREATE POLICY "Users can update their own decision criteria" ON "public"."decision_criteria" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c318$;
  END IF;
END $p318$;
DO $p319$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c319$DROP POLICY IF EXISTS "Users can view own" ON "public"."decision_criteria"$c319$;
    EXECUTE $c319$CREATE POLICY "Users can view own" ON "public"."decision_criteria" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c319$;
  END IF;
END $p319$;
DO $p320$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'decision_criteria' AND policyname = 'Users can view their own decision criteria'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c320$DROP POLICY IF EXISTS "Users can view their own decision criteria" ON "public"."decision_criteria"$c320$;
    EXECUTE $c320$CREATE POLICY "Users can view their own decision criteria" ON "public"."decision_criteria" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c320$;
  END IF;
END $p320$;
DO $p321$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_analysis_history' AND policyname = 'Users can create their own DISC analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c321$DROP POLICY IF EXISTS "Users can create their own DISC analysis" ON "public"."disc_analysis_history"$c321$;
    EXECUTE $c321$CREATE POLICY "Users can create their own DISC analysis" ON "public"."disc_analysis_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c321$;
  END IF;
END $p321$;
DO $p322$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_analysis_history' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c322$DROP POLICY IF EXISTS "Users can insert own" ON "public"."disc_analysis_history"$c322$;
    EXECUTE $c322$CREATE POLICY "Users can insert own" ON "public"."disc_analysis_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c322$;
  END IF;
END $p322$;
DO $p323$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_analysis_history' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c323$DROP POLICY IF EXISTS "Users can view own" ON "public"."disc_analysis_history"$c323$;
    EXECUTE $c323$CREATE POLICY "Users can view own" ON "public"."disc_analysis_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c323$;
  END IF;
END $p323$;
DO $p324$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_analysis_history' AND policyname = 'Users can view their own DISC analysis history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c324$DROP POLICY IF EXISTS "Users can view their own DISC analysis history" ON "public"."disc_analysis_history"$c324$;
    EXECUTE $c324$CREATE POLICY "Users can view their own DISC analysis history" ON "public"."disc_analysis_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c324$;
  END IF;
END $p324$;
DO $p325$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_analysis_history_audit' AND policyname = 'Users can view their own DISC audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c325$DROP POLICY IF EXISTS "Users can view their own DISC audit" ON "public"."disc_analysis_history_audit"$c325$;
    EXECUTE $c325$CREATE POLICY "Users can view their own DISC audit" ON "public"."disc_analysis_history_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c325$;
  END IF;
END $p325$;
DO $p326$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can create their own DISC communication logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c326$DROP POLICY IF EXISTS "Users can create their own DISC communication logs" ON "public"."disc_communication_logs"$c326$;
    EXECUTE $c326$CREATE POLICY "Users can create their own DISC communication logs" ON "public"."disc_communication_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c326$;
  END IF;
END $p326$;
DO $p327$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c327$DROP POLICY IF EXISTS "Users can delete own" ON "public"."disc_communication_logs"$c327$;
    EXECUTE $c327$CREATE POLICY "Users can delete own" ON "public"."disc_communication_logs" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c327$;
  END IF;
END $p327$;
DO $p328$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can delete their own disc_communication_logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c328$DROP POLICY IF EXISTS "Users can delete their own disc_communication_logs" ON "public"."disc_communication_logs"$c328$;
    EXECUTE $c328$CREATE POLICY "Users can delete their own disc_communication_logs" ON "public"."disc_communication_logs" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c328$;
  END IF;
END $p328$;
DO $p329$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c329$DROP POLICY IF EXISTS "Users can insert own" ON "public"."disc_communication_logs"$c329$;
    EXECUTE $c329$CREATE POLICY "Users can insert own" ON "public"."disc_communication_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c329$;
  END IF;
END $p329$;
DO $p330$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c330$DROP POLICY IF EXISTS "Users can update own" ON "public"."disc_communication_logs"$c330$;
    EXECUTE $c330$CREATE POLICY "Users can update own" ON "public"."disc_communication_logs" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c330$;
  END IF;
END $p330$;
DO $p331$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can update their own DISC communication logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c331$DROP POLICY IF EXISTS "Users can update their own DISC communication logs" ON "public"."disc_communication_logs"$c331$;
    EXECUTE $c331$CREATE POLICY "Users can update their own DISC communication logs" ON "public"."disc_communication_logs" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c331$;
  END IF;
END $p331$;
DO $p332$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c332$DROP POLICY IF EXISTS "Users can view own" ON "public"."disc_communication_logs"$c332$;
    EXECUTE $c332$CREATE POLICY "Users can view own" ON "public"."disc_communication_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c332$;
  END IF;
END $p332$;
DO $p333$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_communication_logs' AND policyname = 'Users can view their own DISC communication logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c333$DROP POLICY IF EXISTS "Users can view their own DISC communication logs" ON "public"."disc_communication_logs"$c333$;
    EXECUTE $c333$CREATE POLICY "Users can view their own DISC communication logs" ON "public"."disc_communication_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c333$;
  END IF;
END $p333$;
DO $p334$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_conversion_metrics' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c334$DROP POLICY IF EXISTS "Users can delete own" ON "public"."disc_conversion_metrics"$c334$;
    EXECUTE $c334$CREATE POLICY "Users can delete own" ON "public"."disc_conversion_metrics" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c334$;
  END IF;
END $p334$;
DO $p335$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_conversion_metrics' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c335$DROP POLICY IF EXISTS "Users can insert own" ON "public"."disc_conversion_metrics"$c335$;
    EXECUTE $c335$CREATE POLICY "Users can insert own" ON "public"."disc_conversion_metrics" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c335$;
  END IF;
END $p335$;
DO $p336$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_conversion_metrics' AND policyname = 'Users can manage their own DISC conversion metrics'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c336$DROP POLICY IF EXISTS "Users can manage their own DISC conversion metrics" ON "public"."disc_conversion_metrics"$c336$;
    EXECUTE $c336$CREATE POLICY "Users can manage their own DISC conversion metrics" ON "public"."disc_conversion_metrics" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id))$c336$;
  END IF;
END $p336$;
DO $p337$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_conversion_metrics' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c337$DROP POLICY IF EXISTS "Users can update own" ON "public"."disc_conversion_metrics"$c337$;
    EXECUTE $c337$CREATE POLICY "Users can update own" ON "public"."disc_conversion_metrics" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c337$;
  END IF;
END $p337$;
DO $p338$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_conversion_metrics' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c338$DROP POLICY IF EXISTS "Users can view own" ON "public"."disc_conversion_metrics"$c338$;
    EXECUTE $c338$CREATE POLICY "Users can view own" ON "public"."disc_conversion_metrics" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c338$;
  END IF;
END $p338$;
DO $p339$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_conversion_metrics' AND policyname = 'Users can view their own DISC conversion metrics'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c339$DROP POLICY IF EXISTS "Users can view their own DISC conversion metrics" ON "public"."disc_conversion_metrics"$c339$;
    EXECUTE $c339$CREATE POLICY "Users can view their own DISC conversion metrics" ON "public"."disc_conversion_metrics" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c339$;
  END IF;
END $p339$;
DO $p340$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_profile_config' AND policyname = 'Authenticated can read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c340$DROP POLICY IF EXISTS "Authenticated can read" ON "public"."disc_profile_config"$c340$;
    EXECUTE $c340$CREATE POLICY "Authenticated can read" ON "public"."disc_profile_config" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c340$;
  END IF;
END $p340$;
DO $p341$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_profile_config' AND policyname = 'Authenticated users can view DISC profile configs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c341$DROP POLICY IF EXISTS "Authenticated users can view DISC profile configs" ON "public"."disc_profile_config"$c341$;
    EXECUTE $c341$CREATE POLICY "Authenticated users can view DISC profile configs" ON "public"."disc_profile_config" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true)$c341$;
  END IF;
END $p341$;
DO $p342$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_templates' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c342$DROP POLICY IF EXISTS "read_only_auth" ON "public"."disc_templates"$c342$;
    EXECUTE $c342$CREATE POLICY "read_only_auth" ON "public"."disc_templates" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c342$;
  END IF;
END $p342$;
DO $p343$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'disc_templates' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c343$DROP POLICY IF EXISTS "service_full" ON "public"."disc_templates"$c343$;
    EXECUTE $c343$CREATE POLICY "service_full" ON "public"."disc_templates" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c343$;
  END IF;
END $p343$;
DO $p344$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_signatures' AND policyname = 'Users delete own signatures'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c344$DROP POLICY IF EXISTS "Users delete own signatures" ON "public"."document_signatures"$c344$;
    EXECUTE $c344$CREATE POLICY "Users delete own signatures" ON "public"."document_signatures" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c344$;
  END IF;
END $p344$;
DO $p345$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_signatures' AND policyname = 'Users insert own signatures'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c345$DROP POLICY IF EXISTS "Users insert own signatures" ON "public"."document_signatures"$c345$;
    EXECUTE $c345$CREATE POLICY "Users insert own signatures" ON "public"."document_signatures" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c345$;
  END IF;
END $p345$;
DO $p346$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_signatures' AND policyname = 'Users update own signatures'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c346$DROP POLICY IF EXISTS "Users update own signatures" ON "public"."document_signatures"$c346$;
    EXECUTE $c346$CREATE POLICY "Users update own signatures" ON "public"."document_signatures" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c346$;
  END IF;
END $p346$;
DO $p347$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_signatures' AND policyname = 'Users view own signatures'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c347$DROP POLICY IF EXISTS "Users view own signatures" ON "public"."document_signatures"$c347$;
    EXECUTE $c347$CREATE POLICY "Users view own signatures" ON "public"."document_signatures" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c347$;
  END IF;
END $p347$;
DO $p348$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_templates' AND policyname = 'Users delete own templates'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c348$DROP POLICY IF EXISTS "Users delete own templates" ON "public"."document_templates"$c348$;
    EXECUTE $c348$CREATE POLICY "Users delete own templates" ON "public"."document_templates" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c348$;
  END IF;
END $p348$;
DO $p349$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_templates' AND policyname = 'Users insert own templates'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c349$DROP POLICY IF EXISTS "Users insert own templates" ON "public"."document_templates"$c349$;
    EXECUTE $c349$CREATE POLICY "Users insert own templates" ON "public"."document_templates" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c349$;
  END IF;
END $p349$;
DO $p350$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_templates' AND policyname = 'Users update own templates'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c350$DROP POLICY IF EXISTS "Users update own templates" ON "public"."document_templates"$c350$;
    EXECUTE $c350$CREATE POLICY "Users update own templates" ON "public"."document_templates" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c350$;
  END IF;
END $p350$;
DO $p351$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_templates' AND policyname = 'Users view own templates'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c351$DROP POLICY IF EXISTS "Users view own templates" ON "public"."document_templates"$c351$;
    EXECUTE $c351$CREATE POLICY "Users view own templates" ON "public"."document_templates" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c351$;
  END IF;
END $p351$;
DO $p352$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'document_views' AND policyname = 'Owner views document_views via signature'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM document_signatures s
  WHERE ((s.id = document_views.signature_id) AND (s.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c352$DROP POLICY IF EXISTS "Owner views document_views via signature" ON "public"."document_views"$c352$;
    EXECUTE $c352$CREATE POLICY "Owner views document_views via signature" ON "public"."document_views" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM document_signatures s
  WHERE ((s.id = document_views.signature_id) AND (s.user_id = ( SELECT auth.uid() AS uid))))))$c352$;
  END IF;
END $p352$;
DO $p353$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'documents' AND policyname = 'Users manage own documents'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c353$DROP POLICY IF EXISTS "Users manage own documents" ON "public"."documents"$c353$;
    EXECUTE $c353$CREATE POLICY "Users manage own documents" ON "public"."documents" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c353$;
  END IF;
END $p353$;
DO $p354$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'documents' AND policyname = 'documents_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c354$DROP POLICY IF EXISTS "documents_delete" ON "public"."documents"$c354$;
    EXECUTE $c354$CREATE POLICY "documents_delete" ON "public"."documents" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c354$;
  END IF;
END $p354$;
DO $p355$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'documents' AND policyname = 'documents_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c355$DROP POLICY IF EXISTS "documents_insert" ON "public"."documents"$c355$;
    EXECUTE $c355$CREATE POLICY "documents_insert" ON "public"."documents" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c355$;
  END IF;
END $p355$;
DO $p356$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'documents' AND policyname = 'documents_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c356$DROP POLICY IF EXISTS "documents_select" ON "public"."documents"$c356$;
    EXECUTE $c356$CREATE POLICY "documents_select" ON "public"."documents" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c356$;
  END IF;
END $p356$;
DO $p357$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'documents' AND policyname = 'documents_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c357$DROP POLICY IF EXISTS "documents_update" ON "public"."documents"$c357$;
    EXECUTE $c357$CREATE POLICY "documents_update" ON "public"."documents" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c357$;
  END IF;
END $p357$;
DO $p358$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'economic_group_members' AND policyname = 'Authenticated read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c358$DROP POLICY IF EXISTS "Authenticated read" ON "public"."economic_group_members"$c358$;
    EXECUTE $c358$CREATE POLICY "Authenticated read" ON "public"."economic_group_members" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c358$;
  END IF;
END $p358$;
DO $p359$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'economic_groups' AND policyname = 'Authenticated read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c359$DROP POLICY IF EXISTS "Authenticated read" ON "public"."economic_groups"$c359$;
    EXECUTE $c359$CREATE POLICY "Authenticated read" ON "public"."economic_groups" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c359$;
  END IF;
END $p359$;
DO $p360$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_campaigns' AND policyname = 'Users manage own campaigns'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c360$DROP POLICY IF EXISTS "Users manage own campaigns" ON "public"."email_campaigns"$c360$;
    EXECUTE $c360$CREATE POLICY "Users manage own campaigns" ON "public"."email_campaigns" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c360$;
  END IF;
END $p360$;
DO $p361$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_finder_results' AND policyname = 'efr_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c361$DROP POLICY IF EXISTS "efr_delete_own" ON "public"."email_finder_results"$c361$;
    EXECUTE $c361$CREATE POLICY "efr_delete_own" ON "public"."email_finder_results" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c361$;
  END IF;
END $p361$;
DO $p362$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_finder_results' AND policyname = 'efr_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c362$DROP POLICY IF EXISTS "efr_insert_own" ON "public"."email_finder_results"$c362$;
    EXECUTE $c362$CREATE POLICY "efr_insert_own" ON "public"."email_finder_results" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c362$;
  END IF;
END $p362$;
DO $p363$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_finder_results' AND policyname = 'efr_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c363$DROP POLICY IF EXISTS "efr_select_own" ON "public"."email_finder_results"$c363$;
    EXECUTE $c363$CREATE POLICY "efr_select_own" ON "public"."email_finder_results" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c363$;
  END IF;
END $p363$;
DO $p364$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_finder_results' AND policyname = 'efr_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c364$DROP POLICY IF EXISTS "efr_update_own" ON "public"."email_finder_results"$c364$;
    EXECUTE $c364$CREATE POLICY "efr_update_own" ON "public"."email_finder_results" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c364$;
  END IF;
END $p364$;
DO $p365$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_logs' AND policyname = 'email_logs_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c365$DROP POLICY IF EXISTS "email_logs_insert" ON "public"."email_logs"$c365$;
    EXECUTE $c365$CREATE POLICY "email_logs_insert" ON "public"."email_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c365$;
  END IF;
END $p365$;
DO $p366$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_logs' AND policyname = 'email_logs_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c366$DROP POLICY IF EXISTS "email_logs_select" ON "public"."email_logs"$c366$;
    EXECUTE $c366$CREATE POLICY "email_logs_select" ON "public"."email_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c366$;
  END IF;
END $p366$;
DO $p367$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_thread_summaries' AND policyname = 'Users delete own email thread summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c367$DROP POLICY IF EXISTS "Users delete own email thread summaries" ON "public"."email_thread_summaries"$c367$;
    EXECUTE $c367$CREATE POLICY "Users delete own email thread summaries" ON "public"."email_thread_summaries" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c367$;
  END IF;
END $p367$;
DO $p368$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_thread_summaries' AND policyname = 'Users insert own email thread summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c368$DROP POLICY IF EXISTS "Users insert own email thread summaries" ON "public"."email_thread_summaries"$c368$;
    EXECUTE $c368$CREATE POLICY "Users insert own email thread summaries" ON "public"."email_thread_summaries" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c368$;
  END IF;
END $p368$;
DO $p369$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_thread_summaries' AND policyname = 'Users update own email thread summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c369$DROP POLICY IF EXISTS "Users update own email thread summaries" ON "public"."email_thread_summaries"$c369$;
    EXECUTE $c369$CREATE POLICY "Users update own email thread summaries" ON "public"."email_thread_summaries" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c369$;
  END IF;
END $p369$;
DO $p370$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_thread_summaries' AND policyname = 'Users view own email thread summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c370$DROP POLICY IF EXISTS "Users view own email thread summaries" ON "public"."email_thread_summaries"$c370$;
    EXECUTE $c370$CREATE POLICY "Users view own email thread summaries" ON "public"."email_thread_summaries" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c370$;
  END IF;
END $p370$;
DO $p371$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_verifications' AND policyname = 'ev_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c371$DROP POLICY IF EXISTS "ev_delete_own" ON "public"."email_verifications"$c371$;
    EXECUTE $c371$CREATE POLICY "ev_delete_own" ON "public"."email_verifications" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c371$;
  END IF;
END $p371$;
DO $p372$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_verifications' AND policyname = 'ev_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c372$DROP POLICY IF EXISTS "ev_insert_own" ON "public"."email_verifications"$c372$;
    EXECUTE $c372$CREATE POLICY "ev_insert_own" ON "public"."email_verifications" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c372$;
  END IF;
END $p372$;
DO $p373$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_verifications' AND policyname = 'ev_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c373$DROP POLICY IF EXISTS "ev_select_own" ON "public"."email_verifications"$c373$;
    EXECUTE $c373$CREATE POLICY "ev_select_own" ON "public"."email_verifications" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c373$;
  END IF;
END $p373$;
DO $p374$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'email_verifications' AND policyname = 'ev_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c374$DROP POLICY IF EXISTS "ev_update_own" ON "public"."email_verifications"$c374$;
    EXECUTE $c374$CREATE POLICY "ev_update_own" ON "public"."email_verifications" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c374$;
  END IF;
END $p374$;
DO $p375$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'embedding_configs' AND policyname = 'embedding_configs_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c375$DROP POLICY IF EXISTS "embedding_configs_select" ON "public"."embedding_configs"$c375$;
    EXECUTE $c375$CREATE POLICY "embedding_configs_select" ON "public"."embedding_configs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c375$;
  END IF;
END $p375$;
DO $p376$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can create their own emotional anchors'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c376$DROP POLICY IF EXISTS "Users can create their own emotional anchors" ON "public"."emotional_anchors"$c376$;
    EXECUTE $c376$CREATE POLICY "Users can create their own emotional anchors" ON "public"."emotional_anchors" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c376$;
  END IF;
END $p376$;
DO $p377$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c377$DROP POLICY IF EXISTS "Users can delete own" ON "public"."emotional_anchors"$c377$;
    EXECUTE $c377$CREATE POLICY "Users can delete own" ON "public"."emotional_anchors" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c377$;
  END IF;
END $p377$;
DO $p378$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can delete their own emotional anchors'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c378$DROP POLICY IF EXISTS "Users can delete their own emotional anchors" ON "public"."emotional_anchors"$c378$;
    EXECUTE $c378$CREATE POLICY "Users can delete their own emotional anchors" ON "public"."emotional_anchors" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c378$;
  END IF;
END $p378$;
DO $p379$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c379$DROP POLICY IF EXISTS "Users can insert own" ON "public"."emotional_anchors"$c379$;
    EXECUTE $c379$CREATE POLICY "Users can insert own" ON "public"."emotional_anchors" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c379$;
  END IF;
END $p379$;
DO $p380$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c380$DROP POLICY IF EXISTS "Users can update own" ON "public"."emotional_anchors"$c380$;
    EXECUTE $c380$CREATE POLICY "Users can update own" ON "public"."emotional_anchors" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c380$;
  END IF;
END $p380$;
DO $p381$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can update their own emotional anchors'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c381$DROP POLICY IF EXISTS "Users can update their own emotional anchors" ON "public"."emotional_anchors"$c381$;
    EXECUTE $c381$CREATE POLICY "Users can update their own emotional anchors" ON "public"."emotional_anchors" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c381$;
  END IF;
END $p381$;
DO $p382$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c382$DROP POLICY IF EXISTS "Users can view own" ON "public"."emotional_anchors"$c382$;
    EXECUTE $c382$CREATE POLICY "Users can view own" ON "public"."emotional_anchors" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c382$;
  END IF;
END $p382$;
DO $p383$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_anchors' AND policyname = 'Users can view their own emotional anchors'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c383$DROP POLICY IF EXISTS "Users can view their own emotional anchors" ON "public"."emotional_anchors"$c383$;
    EXECUTE $c383$CREATE POLICY "Users can view their own emotional anchors" ON "public"."emotional_anchors" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c383$;
  END IF;
END $p383$;
DO $p384$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can create their own emotional states history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c384$DROP POLICY IF EXISTS "Users can create their own emotional states history" ON "public"."emotional_states_history"$c384$;
    EXECUTE $c384$CREATE POLICY "Users can create their own emotional states history" ON "public"."emotional_states_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c384$;
  END IF;
END $p384$;
DO $p385$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c385$DROP POLICY IF EXISTS "Users can delete own" ON "public"."emotional_states_history"$c385$;
    EXECUTE $c385$CREATE POLICY "Users can delete own" ON "public"."emotional_states_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c385$;
  END IF;
END $p385$;
DO $p386$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can delete their own emotional states history'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c386$DROP POLICY IF EXISTS "Users can delete their own emotional states history" ON "public"."emotional_states_history"$c386$;
    EXECUTE $c386$CREATE POLICY "Users can delete their own emotional states history" ON "public"."emotional_states_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c386$;
  END IF;
END $p386$;
DO $p387$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c387$DROP POLICY IF EXISTS "Users can insert own" ON "public"."emotional_states_history"$c387$;
    EXECUTE $c387$CREATE POLICY "Users can insert own" ON "public"."emotional_states_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c387$;
  END IF;
END $p387$;
DO $p388$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c388$DROP POLICY IF EXISTS "Users can update own" ON "public"."emotional_states_history"$c388$;
    EXECUTE $c388$CREATE POLICY "Users can update own" ON "public"."emotional_states_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c388$;
  END IF;
END $p388$;
DO $p389$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can update their own emotional_states_history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c389$DROP POLICY IF EXISTS "Users can update their own emotional_states_history" ON "public"."emotional_states_history"$c389$;
    EXECUTE $c389$CREATE POLICY "Users can update their own emotional_states_history" ON "public"."emotional_states_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c389$;
  END IF;
END $p389$;
DO $p390$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c390$DROP POLICY IF EXISTS "Users can view own" ON "public"."emotional_states_history"$c390$;
    EXECUTE $c390$CREATE POLICY "Users can view own" ON "public"."emotional_states_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c390$;
  END IF;
END $p390$;
DO $p391$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'emotional_states_history' AND policyname = 'Users can view their own emotional states history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c391$DROP POLICY IF EXISTS "Users can view their own emotional states history" ON "public"."emotional_states_history"$c391$;
    EXECUTE $c391$CREATE POLICY "Users can view their own emotional states history" ON "public"."emotional_states_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c391$;
  END IF;
END $p391$;
DO $p392$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'entity_relationships' AND policyname = 'auth users read entity_relationships'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c392$DROP POLICY IF EXISTS "auth users read entity_relationships" ON "public"."entity_relationships"$c392$;
    EXECUTE $c392$CREATE POLICY "auth users read entity_relationships" ON "public"."entity_relationships" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true)$c392$;
  END IF;
END $p392$;
DO $p393$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can create their own EQ analysis history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c393$DROP POLICY IF EXISTS "Users can create their own EQ analysis history" ON "public"."eq_analysis_history"$c393$;
    EXECUTE $c393$CREATE POLICY "Users can create their own EQ analysis history" ON "public"."eq_analysis_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c393$;
  END IF;
END $p393$;
DO $p394$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c394$DROP POLICY IF EXISTS "Users can delete own" ON "public"."eq_analysis_history"$c394$;
    EXECUTE $c394$CREATE POLICY "Users can delete own" ON "public"."eq_analysis_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c394$;
  END IF;
END $p394$;
DO $p395$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can delete their own EQ analysis history'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c395$DROP POLICY IF EXISTS "Users can delete their own EQ analysis history" ON "public"."eq_analysis_history"$c395$;
    EXECUTE $c395$CREATE POLICY "Users can delete their own EQ analysis history" ON "public"."eq_analysis_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c395$;
  END IF;
END $p395$;
DO $p396$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c396$DROP POLICY IF EXISTS "Users can insert own" ON "public"."eq_analysis_history"$c396$;
    EXECUTE $c396$CREATE POLICY "Users can insert own" ON "public"."eq_analysis_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c396$;
  END IF;
END $p396$;
DO $p397$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c397$DROP POLICY IF EXISTS "Users can update own" ON "public"."eq_analysis_history"$c397$;
    EXECUTE $c397$CREATE POLICY "Users can update own" ON "public"."eq_analysis_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c397$;
  END IF;
END $p397$;
DO $p398$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can update their own eq_analysis_history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c398$DROP POLICY IF EXISTS "Users can update their own eq_analysis_history" ON "public"."eq_analysis_history"$c398$;
    EXECUTE $c398$CREATE POLICY "Users can update their own eq_analysis_history" ON "public"."eq_analysis_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c398$;
  END IF;
END $p398$;
DO $p399$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c399$DROP POLICY IF EXISTS "Users can view own" ON "public"."eq_analysis_history"$c399$;
    EXECUTE $c399$CREATE POLICY "Users can view own" ON "public"."eq_analysis_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c399$;
  END IF;
END $p399$;
DO $p400$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'eq_analysis_history' AND policyname = 'Users can view their own EQ analysis history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c400$DROP POLICY IF EXISTS "Users can view their own EQ analysis history" ON "public"."eq_analysis_history"$c400$;
    EXECUTE $c400$CREATE POLICY "Users can view their own EQ analysis history" ON "public"."eq_analysis_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c400$;
  END IF;
END $p400$;
DO $p401$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'error_logs' AND policyname = 'Admins can view error logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c401$DROP POLICY IF EXISTS "Admins can view error logs" ON "public"."error_logs"$c401$;
    EXECUTE $c401$CREATE POLICY "Admins can view error logs" ON "public"."error_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role))$c401$;
  END IF;
END $p401$;
DO $p402$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'external_data_audit_log' AND policyname = 'admin_only_select_external_data_audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'has_role(auth.uid(), ''admin''::app_role)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c402$DROP POLICY IF EXISTS "admin_only_select_external_data_audit" ON "public"."external_data_audit_log"$c402$;
    EXECUTE $c402$CREATE POLICY "admin_only_select_external_data_audit" ON "public"."external_data_audit_log" AS PERMISSIVE FOR SELECT TO "authenticated" USING (has_role(auth.uid(), 'admin'::app_role))$c402$;
  END IF;
END $p402$;
DO $p403$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'favorite_templates' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c403$DROP POLICY IF EXISTS "Users can delete own" ON "public"."favorite_templates"$c403$;
    EXECUTE $c403$CREATE POLICY "Users can delete own" ON "public"."favorite_templates" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c403$;
  END IF;
END $p403$;
DO $p404$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'favorite_templates' AND policyname = 'Users can delete their own favorites'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c404$DROP POLICY IF EXISTS "Users can delete their own favorites" ON "public"."favorite_templates"$c404$;
    EXECUTE $c404$CREATE POLICY "Users can delete their own favorites" ON "public"."favorite_templates" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c404$;
  END IF;
END $p404$;
DO $p405$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'favorite_templates' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c405$DROP POLICY IF EXISTS "Users can insert own" ON "public"."favorite_templates"$c405$;
    EXECUTE $c405$CREATE POLICY "Users can insert own" ON "public"."favorite_templates" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c405$;
  END IF;
END $p405$;
DO $p406$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'favorite_templates' AND policyname = 'Users can insert their own favorites'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c406$DROP POLICY IF EXISTS "Users can insert their own favorites" ON "public"."favorite_templates"$c406$;
    EXECUTE $c406$CREATE POLICY "Users can insert their own favorites" ON "public"."favorite_templates" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c406$;
  END IF;
END $p406$;
DO $p407$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'favorite_templates' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c407$DROP POLICY IF EXISTS "Users can update own" ON "public"."favorite_templates"$c407$;
    EXECUTE $c407$CREATE POLICY "Users can update own" ON "public"."favorite_templates" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c407$;
  END IF;
END $p407$;
DO $p408$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'favorite_templates' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c408$DROP POLICY IF EXISTS "Users can view own" ON "public"."favorite_templates"$c408$;
    EXECUTE $c408$CREATE POLICY "Users can view own" ON "public"."favorite_templates" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c408$;
  END IF;
END $p408$;
DO $p409$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'favorite_templates' AND policyname = 'Users can view their own favorites'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c409$DROP POLICY IF EXISTS "Users can view their own favorites" ON "public"."favorite_templates"$c409$;
    EXECUTE $c409$CREATE POLICY "Users can view their own favorites" ON "public"."favorite_templates" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c409$;
  END IF;
END $p409$;
DO $p410$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'feature_flags' AND policyname = 'Authenticated can read feature flags'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c410$DROP POLICY IF EXISTS "Authenticated can read feature flags" ON "public"."feature_flags"$c410$;
    EXECUTE $c410$CREATE POLICY "Authenticated can read feature flags" ON "public"."feature_flags" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true)$c410$;
  END IF;
END $p410$;
DO $p411$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ficha360_conversation_summaries' AND policyname = 'Users delete own f360 summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c411$DROP POLICY IF EXISTS "Users delete own f360 summaries" ON "public"."ficha360_conversation_summaries"$c411$;
    EXECUTE $c411$CREATE POLICY "Users delete own f360 summaries" ON "public"."ficha360_conversation_summaries" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c411$;
  END IF;
END $p411$;
DO $p412$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ficha360_conversation_summaries' AND policyname = 'Users insert own f360 summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c412$DROP POLICY IF EXISTS "Users insert own f360 summaries" ON "public"."ficha360_conversation_summaries"$c412$;
    EXECUTE $c412$CREATE POLICY "Users insert own f360 summaries" ON "public"."ficha360_conversation_summaries" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c412$;
  END IF;
END $p412$;
DO $p413$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ficha360_conversation_summaries' AND policyname = 'Users see own f360 summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c413$DROP POLICY IF EXISTS "Users see own f360 summaries" ON "public"."ficha360_conversation_summaries"$c413$;
    EXECUTE $c413$CREATE POLICY "Users see own f360 summaries" ON "public"."ficha360_conversation_summaries" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c413$;
  END IF;
END $p413$;
DO $p414$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'follow_up_approvals' AND policyname = 'Users can create their own follow-up approvals'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c414$DROP POLICY IF EXISTS "Users can create their own follow-up approvals" ON "public"."follow_up_approvals"$c414$;
    EXECUTE $c414$CREATE POLICY "Users can create their own follow-up approvals" ON "public"."follow_up_approvals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c414$;
  END IF;
END $p414$;
DO $p415$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'follow_up_approvals' AND policyname = 'Users can delete their own follow-up approvals'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c415$DROP POLICY IF EXISTS "Users can delete their own follow-up approvals" ON "public"."follow_up_approvals"$c415$;
    EXECUTE $c415$CREATE POLICY "Users can delete their own follow-up approvals" ON "public"."follow_up_approvals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c415$;
  END IF;
END $p415$;
DO $p416$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'follow_up_approvals' AND policyname = 'Users can manage their follow-up approvals'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c416$DROP POLICY IF EXISTS "Users can manage their follow-up approvals" ON "public"."follow_up_approvals"$c416$;
    EXECUTE $c416$CREATE POLICY "Users can manage their follow-up approvals" ON "public"."follow_up_approvals" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c416$;
  END IF;
END $p416$;
DO $p417$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'follow_up_approvals' AND policyname = 'Users can update their own follow-up approvals'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c417$DROP POLICY IF EXISTS "Users can update their own follow-up approvals" ON "public"."follow_up_approvals"$c417$;
    EXECUTE $c417$CREATE POLICY "Users can update their own follow-up approvals" ON "public"."follow_up_approvals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c417$;
  END IF;
END $p417$;
DO $p418$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'follow_up_approvals' AND policyname = 'Users can view their own follow-up approvals'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c418$DROP POLICY IF EXISTS "Users can view their own follow-up approvals" ON "public"."follow_up_approvals"$c418$;
    EXECUTE $c418$CREATE POLICY "Users can view their own follow-up approvals" ON "public"."follow_up_approvals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c418$;
  END IF;
END $p418$;
DO $p419$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'follow_up_approvals_v2' AND policyname = 'Users can manage their own follow-up approvals'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c419$DROP POLICY IF EXISTS "Users can manage their own follow-up approvals" ON "public"."follow_up_approvals_v2"$c419$;
    EXECUTE $c419$CREATE POLICY "Users can manage their own follow-up approvals" ON "public"."follow_up_approvals_v2" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c419$;
  END IF;
END $p419$;
DO $p420$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'follow_up_approvals_v2' AND policyname = 'Users can manage their own follow-up approvals v2'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c420$DROP POLICY IF EXISTS "Users can manage their own follow-up approvals v2" ON "public"."follow_up_approvals_v2"$c420$;
    EXECUTE $c420$CREATE POLICY "Users can manage their own follow-up approvals v2" ON "public"."follow_up_approvals_v2" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c420$;
  END IF;
END $p420$;
DO $p421$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_categories_history' AND policyname = 'own forecast_cat_history insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c421$DROP POLICY IF EXISTS "own forecast_cat_history insert" ON "public"."forecast_categories_history"$c421$;
    EXECUTE $c421$CREATE POLICY "own forecast_cat_history insert" ON "public"."forecast_categories_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c421$;
  END IF;
END $p421$;
DO $p422$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_categories_history' AND policyname = 'own forecast_cat_history select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c422$DROP POLICY IF EXISTS "own forecast_cat_history select" ON "public"."forecast_categories_history"$c422$;
    EXECUTE $c422$CREATE POLICY "own forecast_cat_history select" ON "public"."forecast_categories_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c422$;
  END IF;
END $p422$;
DO $p423$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_periods' AND policyname = 'own forecast_periods delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c423$DROP POLICY IF EXISTS "own forecast_periods delete" ON "public"."forecast_periods"$c423$;
    EXECUTE $c423$CREATE POLICY "own forecast_periods delete" ON "public"."forecast_periods" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c423$;
  END IF;
END $p423$;
DO $p424$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_periods' AND policyname = 'own forecast_periods insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c424$DROP POLICY IF EXISTS "own forecast_periods insert" ON "public"."forecast_periods"$c424$;
    EXECUTE $c424$CREATE POLICY "own forecast_periods insert" ON "public"."forecast_periods" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c424$;
  END IF;
END $p424$;
DO $p425$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_periods' AND policyname = 'own forecast_periods select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c425$DROP POLICY IF EXISTS "own forecast_periods select" ON "public"."forecast_periods"$c425$;
    EXECUTE $c425$CREATE POLICY "own forecast_periods select" ON "public"."forecast_periods" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c425$;
  END IF;
END $p425$;
DO $p426$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_periods' AND policyname = 'own forecast_periods update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c426$DROP POLICY IF EXISTS "own forecast_periods update" ON "public"."forecast_periods"$c426$;
    EXECUTE $c426$CREATE POLICY "own forecast_periods update" ON "public"."forecast_periods" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c426$;
  END IF;
END $p426$;
DO $p427$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_quota_settings' AND policyname = 'own quota_settings insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c427$DROP POLICY IF EXISTS "own quota_settings insert" ON "public"."forecast_quota_settings"$c427$;
    EXECUTE $c427$CREATE POLICY "own quota_settings insert" ON "public"."forecast_quota_settings" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c427$;
  END IF;
END $p427$;
DO $p428$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_quota_settings' AND policyname = 'own quota_settings select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c428$DROP POLICY IF EXISTS "own quota_settings select" ON "public"."forecast_quota_settings"$c428$;
    EXECUTE $c428$CREATE POLICY "own quota_settings select" ON "public"."forecast_quota_settings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c428$;
  END IF;
END $p428$;
DO $p429$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_quota_settings' AND policyname = 'own quota_settings update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c429$DROP POLICY IF EXISTS "own quota_settings update" ON "public"."forecast_quota_settings"$c429$;
    EXECUTE $c429$CREATE POLICY "own quota_settings update" ON "public"."forecast_quota_settings" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c429$;
  END IF;
END $p429$;
DO $p430$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_snapshots' AND policyname = 'own forecast_snapshots delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c430$DROP POLICY IF EXISTS "own forecast_snapshots delete" ON "public"."forecast_snapshots"$c430$;
    EXECUTE $c430$CREATE POLICY "own forecast_snapshots delete" ON "public"."forecast_snapshots" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c430$;
  END IF;
END $p430$;
DO $p431$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_snapshots' AND policyname = 'own forecast_snapshots insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c431$DROP POLICY IF EXISTS "own forecast_snapshots insert" ON "public"."forecast_snapshots"$c431$;
    EXECUTE $c431$CREATE POLICY "own forecast_snapshots insert" ON "public"."forecast_snapshots" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c431$;
  END IF;
END $p431$;
DO $p432$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forecast_snapshots' AND policyname = 'own forecast_snapshots select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c432$DROP POLICY IF EXISTS "own forecast_snapshots select" ON "public"."forecast_snapshots"$c432$;
    EXECUTE $c432$CREATE POLICY "own forecast_snapshots select" ON "public"."forecast_snapshots" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c432$;
  END IF;
END $p432$;
DO $p433$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'form_submissions' AND policyname = 'fs_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c433$DROP POLICY IF EXISTS "fs_owner_all" ON "public"."form_submissions"$c433$;
    EXECUTE $c433$CREATE POLICY "fs_owner_all" ON "public"."form_submissions" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c433$;
  END IF;
END $p433$;
DO $p434$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'form_submissions' AND policyname = 'fs_public_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(EXISTS ( SELECT 1
   FROM forms f
  WHERE ((f.id = form_submissions.form_id) AND (f.is_published = true) AND (f.user_id = form_submissions.user_id))))') THEN
    EXECUTE $c434$DROP POLICY IF EXISTS "fs_public_insert" ON "public"."form_submissions"$c434$;
    EXECUTE $c434$CREATE POLICY "fs_public_insert" ON "public"."form_submissions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM forms f
  WHERE ((f.id = form_submissions.form_id) AND (f.is_published = true) AND (f.user_id = form_submissions.user_id)))))$c434$;
  END IF;
END $p434$;
DO $p435$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forms' AND policyname = 'forms_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c435$DROP POLICY IF EXISTS "forms_owner_all" ON "public"."forms"$c435$;
    EXECUTE $c435$CREATE POLICY "forms_owner_all" ON "public"."forms" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c435$;
  END IF;
END $p435$;
DO $p436$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'forms' AND policyname = 'forms_public_read_published'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(is_published = true)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c436$DROP POLICY IF EXISTS "forms_public_read_published" ON "public"."forms"$c436$;
    EXECUTE $c436$CREATE POLICY "forms_public_read_published" ON "public"."forms" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((is_published = true))$c436$;
  END IF;
END $p436$;
DO $p437$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'guardrail_ml_logs' AND policyname = 'guardrail_ml_logs_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c437$DROP POLICY IF EXISTS "guardrail_ml_logs_insert" ON "public"."guardrail_ml_logs"$c437$;
    EXECUTE $c437$CREATE POLICY "guardrail_ml_logs_insert" ON "public"."guardrail_ml_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c437$;
  END IF;
END $p437$;
DO $p438$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'guardrail_ml_logs' AND policyname = 'guardrail_ml_logs_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c438$DROP POLICY IF EXISTS "guardrail_ml_logs_select" ON "public"."guardrail_ml_logs"$c438$;
    EXECUTE $c438$CREATE POLICY "guardrail_ml_logs_select" ON "public"."guardrail_ml_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c438$;
  END IF;
END $p438$;
DO $p439$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can create their own health settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c439$DROP POLICY IF EXISTS "Users can create their own health settings" ON "public"."health_alert_settings"$c439$;
    EXECUTE $c439$CREATE POLICY "Users can create their own health settings" ON "public"."health_alert_settings" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c439$;
  END IF;
END $p439$;
DO $p440$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c440$DROP POLICY IF EXISTS "Users can delete own" ON "public"."health_alert_settings"$c440$;
    EXECUTE $c440$CREATE POLICY "Users can delete own" ON "public"."health_alert_settings" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c440$;
  END IF;
END $p440$;
DO $p441$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can delete their own health_alert_settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c441$DROP POLICY IF EXISTS "Users can delete their own health_alert_settings" ON "public"."health_alert_settings"$c441$;
    EXECUTE $c441$CREATE POLICY "Users can delete their own health_alert_settings" ON "public"."health_alert_settings" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c441$;
  END IF;
END $p441$;
DO $p442$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c442$DROP POLICY IF EXISTS "Users can insert own" ON "public"."health_alert_settings"$c442$;
    EXECUTE $c442$CREATE POLICY "Users can insert own" ON "public"."health_alert_settings" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c442$;
  END IF;
END $p442$;
DO $p443$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c443$DROP POLICY IF EXISTS "Users can update own" ON "public"."health_alert_settings"$c443$;
    EXECUTE $c443$CREATE POLICY "Users can update own" ON "public"."health_alert_settings" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c443$;
  END IF;
END $p443$;
DO $p444$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can update their own health settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c444$DROP POLICY IF EXISTS "Users can update their own health settings" ON "public"."health_alert_settings"$c444$;
    EXECUTE $c444$CREATE POLICY "Users can update their own health settings" ON "public"."health_alert_settings" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c444$;
  END IF;
END $p444$;
DO $p445$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c445$DROP POLICY IF EXISTS "Users can view own" ON "public"."health_alert_settings"$c445$;
    EXECUTE $c445$CREATE POLICY "Users can view own" ON "public"."health_alert_settings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c445$;
  END IF;
END $p445$;
DO $p446$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alert_settings' AND policyname = 'Users can view their own health settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c446$DROP POLICY IF EXISTS "Users can view their own health settings" ON "public"."health_alert_settings"$c446$;
    EXECUTE $c446$CREATE POLICY "Users can view their own health settings" ON "public"."health_alert_settings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c446$;
  END IF;
END $p446$;
DO $p447$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can create their own health alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c447$DROP POLICY IF EXISTS "Users can create their own health alerts" ON "public"."health_alerts"$c447$;
    EXECUTE $c447$CREATE POLICY "Users can create their own health alerts" ON "public"."health_alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c447$;
  END IF;
END $p447$;
DO $p448$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c448$DROP POLICY IF EXISTS "Users can delete own" ON "public"."health_alerts"$c448$;
    EXECUTE $c448$CREATE POLICY "Users can delete own" ON "public"."health_alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c448$;
  END IF;
END $p448$;
DO $p449$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can delete their own health alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c449$DROP POLICY IF EXISTS "Users can delete their own health alerts" ON "public"."health_alerts"$c449$;
    EXECUTE $c449$CREATE POLICY "Users can delete their own health alerts" ON "public"."health_alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c449$;
  END IF;
END $p449$;
DO $p450$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c450$DROP POLICY IF EXISTS "Users can insert own" ON "public"."health_alerts"$c450$;
    EXECUTE $c450$CREATE POLICY "Users can insert own" ON "public"."health_alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c450$;
  END IF;
END $p450$;
DO $p451$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c451$DROP POLICY IF EXISTS "Users can update own" ON "public"."health_alerts"$c451$;
    EXECUTE $c451$CREATE POLICY "Users can update own" ON "public"."health_alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c451$;
  END IF;
END $p451$;
DO $p452$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can update their own health alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c452$DROP POLICY IF EXISTS "Users can update their own health alerts" ON "public"."health_alerts"$c452$;
    EXECUTE $c452$CREATE POLICY "Users can update their own health alerts" ON "public"."health_alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c452$;
  END IF;
END $p452$;
DO $p453$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c453$DROP POLICY IF EXISTS "Users can view own" ON "public"."health_alerts"$c453$;
    EXECUTE $c453$CREATE POLICY "Users can view own" ON "public"."health_alerts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c453$;
  END IF;
END $p453$;
DO $p454$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'health_alerts' AND policyname = 'Users can view their own health alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c454$DROP POLICY IF EXISTS "Users can view their own health alerts" ON "public"."health_alerts"$c454$;
    EXECUTE $c454$CREATE POLICY "Users can view their own health alerts" ON "public"."health_alerts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c454$;
  END IF;
END $p454$;
DO $p455$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can create their own hidden objections'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c455$DROP POLICY IF EXISTS "Users can create their own hidden objections" ON "public"."hidden_objections"$c455$;
    EXECUTE $c455$CREATE POLICY "Users can create their own hidden objections" ON "public"."hidden_objections" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c455$;
  END IF;
END $p455$;
DO $p456$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c456$DROP POLICY IF EXISTS "Users can delete own" ON "public"."hidden_objections"$c456$;
    EXECUTE $c456$CREATE POLICY "Users can delete own" ON "public"."hidden_objections" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c456$;
  END IF;
END $p456$;
DO $p457$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can delete their own hidden objections'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c457$DROP POLICY IF EXISTS "Users can delete their own hidden objections" ON "public"."hidden_objections"$c457$;
    EXECUTE $c457$CREATE POLICY "Users can delete their own hidden objections" ON "public"."hidden_objections" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c457$;
  END IF;
END $p457$;
DO $p458$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c458$DROP POLICY IF EXISTS "Users can insert own" ON "public"."hidden_objections"$c458$;
    EXECUTE $c458$CREATE POLICY "Users can insert own" ON "public"."hidden_objections" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c458$;
  END IF;
END $p458$;
DO $p459$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c459$DROP POLICY IF EXISTS "Users can update own" ON "public"."hidden_objections"$c459$;
    EXECUTE $c459$CREATE POLICY "Users can update own" ON "public"."hidden_objections" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c459$;
  END IF;
END $p459$;
DO $p460$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can update their own hidden objections'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c460$DROP POLICY IF EXISTS "Users can update their own hidden objections" ON "public"."hidden_objections"$c460$;
    EXECUTE $c460$CREATE POLICY "Users can update their own hidden objections" ON "public"."hidden_objections" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c460$;
  END IF;
END $p460$;
DO $p461$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c461$DROP POLICY IF EXISTS "Users can view own" ON "public"."hidden_objections"$c461$;
    EXECUTE $c461$CREATE POLICY "Users can view own" ON "public"."hidden_objections" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c461$;
  END IF;
END $p461$;
DO $p462$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'hidden_objections' AND policyname = 'Users can view their own hidden objections'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c462$DROP POLICY IF EXISTS "Users can view their own hidden objections" ON "public"."hidden_objections"$c462$;
    EXECUTE $c462$CREATE POLICY "Users can view their own hidden objections" ON "public"."hidden_objections" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c462$;
  END IF;
END $p462$;
DO $p463$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'incoming_webhook_dlq' AND policyname = 'Admins manage DLQ'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)' AND coalesce(with_check, '') = 'has_role(( SELECT auth.uid() AS uid), ''admin''::app_role)') THEN
    EXECUTE $c463$DROP POLICY IF EXISTS "Admins manage DLQ" ON "public"."incoming_webhook_dlq"$c463$;
    EXECUTE $c463$CREATE POLICY "Admins manage DLQ" ON "public"."incoming_webhook_dlq" AS PERMISSIVE FOR ALL TO "authenticated" USING (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role)) WITH CHECK (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role))$c463$;
  END IF;
END $p463$;
DO $p464$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c464$DROP POLICY IF EXISTS "Users can delete own" ON "public"."insights"$c464$;
    EXECUTE $c464$CREATE POLICY "Users can delete own" ON "public"."insights" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c464$;
  END IF;
END $p464$;
DO $p465$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can delete their own insights'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c465$DROP POLICY IF EXISTS "Users can delete their own insights" ON "public"."insights"$c465$;
    EXECUTE $c465$CREATE POLICY "Users can delete their own insights" ON "public"."insights" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c465$;
  END IF;
END $p465$;
DO $p466$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c466$DROP POLICY IF EXISTS "Users can insert own" ON "public"."insights"$c466$;
    EXECUTE $c466$CREATE POLICY "Users can insert own" ON "public"."insights" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c466$;
  END IF;
END $p466$;
DO $p467$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can insert their own insights'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c467$DROP POLICY IF EXISTS "Users can insert their own insights" ON "public"."insights"$c467$;
    EXECUTE $c467$CREATE POLICY "Users can insert their own insights" ON "public"."insights" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c467$;
  END IF;
END $p467$;
DO $p468$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c468$DROP POLICY IF EXISTS "Users can update own" ON "public"."insights"$c468$;
    EXECUTE $c468$CREATE POLICY "Users can update own" ON "public"."insights" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c468$;
  END IF;
END $p468$;
DO $p469$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can update their own insights'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c469$DROP POLICY IF EXISTS "Users can update their own insights" ON "public"."insights"$c469$;
    EXECUTE $c469$CREATE POLICY "Users can update their own insights" ON "public"."insights" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c469$;
  END IF;
END $p469$;
DO $p470$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c470$DROP POLICY IF EXISTS "Users can view own" ON "public"."insights"$c470$;
    EXECUTE $c470$CREATE POLICY "Users can view own" ON "public"."insights" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c470$;
  END IF;
END $p470$;
DO $p471$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'insights' AND policyname = 'Users can view their own insights'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c471$DROP POLICY IF EXISTS "Users can view their own insights" ON "public"."insights"$c471$;
    EXECUTE $c471$CREATE POLICY "Users can view their own insights" ON "public"."insights" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c471$;
  END IF;
END $p471$;
DO $p472$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_scores' AND policyname = 'Users delete own intent scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c472$DROP POLICY IF EXISTS "Users delete own intent scores" ON "public"."intent_scores"$c472$;
    EXECUTE $c472$CREATE POLICY "Users delete own intent scores" ON "public"."intent_scores" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c472$;
  END IF;
END $p472$;
DO $p473$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_scores' AND policyname = 'Users insert own intent scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c473$DROP POLICY IF EXISTS "Users insert own intent scores" ON "public"."intent_scores"$c473$;
    EXECUTE $c473$CREATE POLICY "Users insert own intent scores" ON "public"."intent_scores" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c473$;
  END IF;
END $p473$;
DO $p474$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_scores' AND policyname = 'Users update own intent scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c474$DROP POLICY IF EXISTS "Users update own intent scores" ON "public"."intent_scores"$c474$;
    EXECUTE $c474$CREATE POLICY "Users update own intent scores" ON "public"."intent_scores" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c474$;
  END IF;
END $p474$;
DO $p475$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_scores' AND policyname = 'Users view own intent scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c475$DROP POLICY IF EXISTS "Users view own intent scores" ON "public"."intent_scores"$c475$;
    EXECUTE $c475$CREATE POLICY "Users view own intent scores" ON "public"."intent_scores" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c475$;
  END IF;
END $p475$;
DO $p476$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_signals' AND policyname = 'Users delete own intent signals'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c476$DROP POLICY IF EXISTS "Users delete own intent signals" ON "public"."intent_signals"$c476$;
    EXECUTE $c476$CREATE POLICY "Users delete own intent signals" ON "public"."intent_signals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c476$;
  END IF;
END $p476$;
DO $p477$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_signals' AND policyname = 'Users insert own intent signals'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c477$DROP POLICY IF EXISTS "Users insert own intent signals" ON "public"."intent_signals"$c477$;
    EXECUTE $c477$CREATE POLICY "Users insert own intent signals" ON "public"."intent_signals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c477$;
  END IF;
END $p477$;
DO $p478$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_signals' AND policyname = 'Users update own intent signals'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c478$DROP POLICY IF EXISTS "Users update own intent signals" ON "public"."intent_signals"$c478$;
    EXECUTE $c478$CREATE POLICY "Users update own intent signals" ON "public"."intent_signals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c478$;
  END IF;
END $p478$;
DO $p479$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_signals' AND policyname = 'Users view own intent signals'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c479$DROP POLICY IF EXISTS "Users view own intent signals" ON "public"."intent_signals"$c479$;
    EXECUTE $c479$CREATE POLICY "Users view own intent signals" ON "public"."intent_signals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c479$;
  END IF;
END $p479$;
DO $p480$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_tracking_pixels' AND policyname = 'Users delete own pixels'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c480$DROP POLICY IF EXISTS "Users delete own pixels" ON "public"."intent_tracking_pixels"$c480$;
    EXECUTE $c480$CREATE POLICY "Users delete own pixels" ON "public"."intent_tracking_pixels" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c480$;
  END IF;
END $p480$;
DO $p481$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_tracking_pixels' AND policyname = 'Users insert own pixels'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c481$DROP POLICY IF EXISTS "Users insert own pixels" ON "public"."intent_tracking_pixels"$c481$;
    EXECUTE $c481$CREATE POLICY "Users insert own pixels" ON "public"."intent_tracking_pixels" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c481$;
  END IF;
END $p481$;
DO $p482$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_tracking_pixels' AND policyname = 'Users update own pixels'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c482$DROP POLICY IF EXISTS "Users update own pixels" ON "public"."intent_tracking_pixels"$c482$;
    EXECUTE $c482$CREATE POLICY "Users update own pixels" ON "public"."intent_tracking_pixels" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c482$;
  END IF;
END $p482$;
DO $p483$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'intent_tracking_pixels' AND policyname = 'Users view own pixels'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c483$DROP POLICY IF EXISTS "Users view own pixels" ON "public"."intent_tracking_pixels"$c483$;
    EXECUTE $c483$CREATE POLICY "Users view own pixels" ON "public"."intent_tracking_pixels" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c483$;
  END IF;
END $p483$;
DO $p484$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interaction_summaries' AND policyname = 'Users can manage summaries of their entities'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c484$DROP POLICY IF EXISTS "Users can manage summaries of their entities" ON "public"."interaction_summaries"$c484$;
    EXECUTE $c484$CREATE POLICY "Users can manage summaries of their entities" ON "public"."interaction_summaries" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c484$;
  END IF;
END $p484$;
DO $p485$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interaction_summaries' AND policyname = 'Users can view summaries of their entities'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c485$DROP POLICY IF EXISTS "Users can view summaries of their entities" ON "public"."interaction_summaries"$c485$;
    EXECUTE $c485$CREATE POLICY "Users can view summaries of their entities" ON "public"."interaction_summaries" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c485$;
  END IF;
END $p485$;
DO $p486$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'Users can access their own interactions'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c486$DROP POLICY IF EXISTS "Users can access their own interactions" ON "public"."interactions"$c486$;
    EXECUTE $c486$CREATE POLICY "Users can access their own interactions" ON "public"."interactions" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c486$;
  END IF;
END $p486$;
DO $p487$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'Users can delete their own interactions'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c487$DROP POLICY IF EXISTS "Users can delete their own interactions" ON "public"."interactions"$c487$;
    EXECUTE $c487$CREATE POLICY "Users can delete their own interactions" ON "public"."interactions" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c487$;
  END IF;
END $p487$;
DO $p488$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'Users can insert their own interactions'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c488$DROP POLICY IF EXISTS "Users can insert their own interactions" ON "public"."interactions"$c488$;
    EXECUTE $c488$CREATE POLICY "Users can insert their own interactions" ON "public"."interactions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c488$;
  END IF;
END $p488$;
DO $p489$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'Users can update their own interactions'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c489$DROP POLICY IF EXISTS "Users can update their own interactions" ON "public"."interactions"$c489$;
    EXECUTE $c489$CREATE POLICY "Users can update their own interactions" ON "public"."interactions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c489$;
  END IF;
END $p489$;
DO $p490$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'Users can view their own interactions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c490$DROP POLICY IF EXISTS "Users can view their own interactions" ON "public"."interactions"$c490$;
    EXECUTE $c490$CREATE POLICY "Users can view their own interactions" ON "public"."interactions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c490$;
  END IF;
END $p490$;
DO $p491$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'service_role_full_interactions'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c491$DROP POLICY IF EXISTS "service_role_full_interactions" ON "public"."interactions"$c491$;
    EXECUTE $c491$CREATE POLICY "service_role_full_interactions" ON "public"."interactions" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c491$;
  END IF;
END $p491$;
DO $p492$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'singu_interactions_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c492$DROP POLICY IF EXISTS "singu_interactions_delete" ON "public"."interactions"$c492$;
    EXECUTE $c492$CREATE POLICY "singu_interactions_delete" ON "public"."interactions" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c492$;
  END IF;
END $p492$;
DO $p493$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'singu_interactions_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c493$DROP POLICY IF EXISTS "singu_interactions_insert" ON "public"."interactions"$c493$;
    EXECUTE $c493$CREATE POLICY "singu_interactions_insert" ON "public"."interactions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c493$;
  END IF;
END $p493$;
DO $p494$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'singu_interactions_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c494$DROP POLICY IF EXISTS "singu_interactions_select" ON "public"."interactions"$c494$;
    EXECUTE $c494$CREATE POLICY "singu_interactions_select" ON "public"."interactions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c494$;
  END IF;
END $p494$;
DO $p495$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions' AND policyname = 'singu_interactions_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c495$DROP POLICY IF EXISTS "singu_interactions_update" ON "public"."interactions"$c495$;
    EXECUTE $c495$CREATE POLICY "singu_interactions_update" ON "public"."interactions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c495$;
  END IF;
END $p495$;
DO $p496$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'interactions_audit' AND policyname = 'Users can view their own interactions audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c496$DROP POLICY IF EXISTS "Users can view their own interactions audit" ON "public"."interactions_audit"$c496$;
    EXECUTE $c496$CREATE POLICY "Users can view their own interactions audit" ON "public"."interactions_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c496$;
  END IF;
END $p496$;
DO $p497$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'knowledge_base_articles' AND policyname = 'Users manage own kb articles'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c497$DROP POLICY IF EXISTS "Users manage own kb articles" ON "public"."knowledge_base_articles"$c497$;
    EXECUTE $c497$CREATE POLICY "Users manage own kb articles" ON "public"."knowledge_base_articles" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c497$;
  END IF;
END $p497$;
DO $p498$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_magnet_downloads' AND policyname = 'lmd_owner_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c498$DROP POLICY IF EXISTS "lmd_owner_read" ON "public"."lead_magnet_downloads"$c498$;
    EXECUTE $c498$CREATE POLICY "lmd_owner_read" ON "public"."lead_magnet_downloads" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c498$;
  END IF;
END $p498$;
DO $p499$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_magnet_downloads' AND policyname = 'lmd_public_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(EXISTS ( SELECT 1
   FROM lead_magnets m
  WHERE ((m.id = lead_magnet_downloads.magnet_id) AND (m.is_published = true) AND (m.user_id = lead_magnet_downloads.user_id))))') THEN
    EXECUTE $c499$DROP POLICY IF EXISTS "lmd_public_insert" ON "public"."lead_magnet_downloads"$c499$;
    EXECUTE $c499$CREATE POLICY "lmd_public_insert" ON "public"."lead_magnet_downloads" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM lead_magnets m
  WHERE ((m.id = lead_magnet_downloads.magnet_id) AND (m.is_published = true) AND (m.user_id = lead_magnet_downloads.user_id)))))$c499$;
  END IF;
END $p499$;
DO $p500$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_magnets' AND policyname = 'lm_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c500$DROP POLICY IF EXISTS "lm_owner_all" ON "public"."lead_magnets"$c500$;
    EXECUTE $c500$CREATE POLICY "lm_owner_all" ON "public"."lead_magnets" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c500$;
  END IF;
END $p500$;
DO $p501$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_magnets' AND policyname = 'lm_public_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(is_published = true)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c501$DROP POLICY IF EXISTS "lm_public_read" ON "public"."lead_magnets"$c501$;
    EXECUTE $c501$CREATE POLICY "lm_public_read" ON "public"."lead_magnets" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((is_published = true))$c501$;
  END IF;
END $p501$;
DO $p502$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_config' AND policyname = 'Users can insert their own config'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c502$DROP POLICY IF EXISTS "Users can insert their own config" ON "public"."lead_score_config"$c502$;
    EXECUTE $c502$CREATE POLICY "Users can insert their own config" ON "public"."lead_score_config" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c502$;
  END IF;
END $p502$;
DO $p503$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_config' AND policyname = 'Users can update their own config'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c503$DROP POLICY IF EXISTS "Users can update their own config" ON "public"."lead_score_config"$c503$;
    EXECUTE $c503$CREATE POLICY "Users can update their own config" ON "public"."lead_score_config" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c503$;
  END IF;
END $p503$;
DO $p504$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_config' AND policyname = 'Users can view their own config'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c504$DROP POLICY IF EXISTS "Users can view their own config" ON "public"."lead_score_config"$c504$;
    EXECUTE $c504$CREATE POLICY "Users can view their own config" ON "public"."lead_score_config" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c504$;
  END IF;
END $p504$;
DO $p505$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_history' AND policyname = 'Users can insert their own score history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c505$DROP POLICY IF EXISTS "Users can insert their own score history" ON "public"."lead_score_history"$c505$;
    EXECUTE $c505$CREATE POLICY "Users can insert their own score history" ON "public"."lead_score_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c505$;
  END IF;
END $p505$;
DO $p506$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_history' AND policyname = 'Users can view their own score history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c506$DROP POLICY IF EXISTS "Users can view their own score history" ON "public"."lead_score_history"$c506$;
    EXECUTE $c506$CREATE POLICY "Users can view their own score history" ON "public"."lead_score_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c506$;
  END IF;
END $p506$;
DO $p507$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_recompute_queue' AND policyname = 'lead_score_queue_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c507$DROP POLICY IF EXISTS "lead_score_queue_insert_own" ON "public"."lead_score_recompute_queue"$c507$;
    EXECUTE $c507$CREATE POLICY "lead_score_queue_insert_own" ON "public"."lead_score_recompute_queue" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c507$;
  END IF;
END $p507$;
DO $p508$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_recompute_queue' AND policyname = 'lead_score_queue_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c508$DROP POLICY IF EXISTS "lead_score_queue_select_own" ON "public"."lead_score_recompute_queue"$c508$;
    EXECUTE $c508$CREATE POLICY "lead_score_queue_select_own" ON "public"."lead_score_recompute_queue" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c508$;
  END IF;
END $p508$;
DO $p509$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_rules' AND policyname = 'lead_score_rules_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c509$DROP POLICY IF EXISTS "lead_score_rules_delete_own" ON "public"."lead_score_rules"$c509$;
    EXECUTE $c509$CREATE POLICY "lead_score_rules_delete_own" ON "public"."lead_score_rules" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c509$;
  END IF;
END $p509$;
DO $p510$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_rules' AND policyname = 'lead_score_rules_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c510$DROP POLICY IF EXISTS "lead_score_rules_insert_own" ON "public"."lead_score_rules"$c510$;
    EXECUTE $c510$CREATE POLICY "lead_score_rules_insert_own" ON "public"."lead_score_rules" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c510$;
  END IF;
END $p510$;
DO $p511$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_rules' AND policyname = 'lead_score_rules_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c511$DROP POLICY IF EXISTS "lead_score_rules_select_own" ON "public"."lead_score_rules"$c511$;
    EXECUTE $c511$CREATE POLICY "lead_score_rules_select_own" ON "public"."lead_score_rules" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c511$;
  END IF;
END $p511$;
DO $p512$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_rules' AND policyname = 'lead_score_rules_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c512$DROP POLICY IF EXISTS "lead_score_rules_update_own" ON "public"."lead_score_rules"$c512$;
    EXECUTE $c512$CREATE POLICY "lead_score_rules_update_own" ON "public"."lead_score_rules" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c512$;
  END IF;
END $p512$;
DO $p513$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_threshold_automations' AND policyname = 'auto delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c513$DROP POLICY IF EXISTS "auto delete own" ON "public"."lead_score_threshold_automations"$c513$;
    EXECUTE $c513$CREATE POLICY "auto delete own" ON "public"."lead_score_threshold_automations" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c513$;
  END IF;
END $p513$;
DO $p514$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_threshold_automations' AND policyname = 'auto insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c514$DROP POLICY IF EXISTS "auto insert own" ON "public"."lead_score_threshold_automations"$c514$;
    EXECUTE $c514$CREATE POLICY "auto insert own" ON "public"."lead_score_threshold_automations" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c514$;
  END IF;
END $p514$;
DO $p515$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_threshold_automations' AND policyname = 'auto select own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c515$DROP POLICY IF EXISTS "auto select own" ON "public"."lead_score_threshold_automations"$c515$;
    EXECUTE $c515$CREATE POLICY "auto select own" ON "public"."lead_score_threshold_automations" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c515$;
  END IF;
END $p515$;
DO $p516$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_threshold_automations' AND policyname = 'auto update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c516$DROP POLICY IF EXISTS "auto update own" ON "public"."lead_score_threshold_automations"$c516$;
    EXECUTE $c516$CREATE POLICY "auto update own" ON "public"."lead_score_threshold_automations" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c516$;
  END IF;
END $p516$;
DO $p517$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_threshold_log' AND policyname = 'log insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c517$DROP POLICY IF EXISTS "log insert own" ON "public"."lead_score_threshold_log"$c517$;
    EXECUTE $c517$CREATE POLICY "log insert own" ON "public"."lead_score_threshold_log" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c517$;
  END IF;
END $p517$;
DO $p518$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_threshold_log' AND policyname = 'log select own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c518$DROP POLICY IF EXISTS "log select own" ON "public"."lead_score_threshold_log"$c518$;
    EXECUTE $c518$CREATE POLICY "log select own" ON "public"."lead_score_threshold_log" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c518$;
  END IF;
END $p518$;
DO $p519$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_thresholds' AND policyname = 'lead_score_thresholds_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c519$DROP POLICY IF EXISTS "lead_score_thresholds_delete_own" ON "public"."lead_score_thresholds"$c519$;
    EXECUTE $c519$CREATE POLICY "lead_score_thresholds_delete_own" ON "public"."lead_score_thresholds" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c519$;
  END IF;
END $p519$;
DO $p520$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_thresholds' AND policyname = 'lead_score_thresholds_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c520$DROP POLICY IF EXISTS "lead_score_thresholds_insert_own" ON "public"."lead_score_thresholds"$c520$;
    EXECUTE $c520$CREATE POLICY "lead_score_thresholds_insert_own" ON "public"."lead_score_thresholds" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c520$;
  END IF;
END $p520$;
DO $p521$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_thresholds' AND policyname = 'lead_score_thresholds_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c521$DROP POLICY IF EXISTS "lead_score_thresholds_select_own" ON "public"."lead_score_thresholds"$c521$;
    EXECUTE $c521$CREATE POLICY "lead_score_thresholds_select_own" ON "public"."lead_score_thresholds" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c521$;
  END IF;
END $p521$;
DO $p522$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_score_thresholds' AND policyname = 'lead_score_thresholds_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c522$DROP POLICY IF EXISTS "lead_score_thresholds_update_own" ON "public"."lead_score_thresholds"$c522$;
    EXECUTE $c522$CREATE POLICY "lead_score_thresholds_update_own" ON "public"."lead_score_thresholds" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c522$;
  END IF;
END $p522$;
DO $p523$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_scores' AND policyname = 'Users can delete their own lead scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c523$DROP POLICY IF EXISTS "Users can delete their own lead scores" ON "public"."lead_scores"$c523$;
    EXECUTE $c523$CREATE POLICY "Users can delete their own lead scores" ON "public"."lead_scores" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c523$;
  END IF;
END $p523$;
DO $p524$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_scores' AND policyname = 'Users can insert their own lead scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c524$DROP POLICY IF EXISTS "Users can insert their own lead scores" ON "public"."lead_scores"$c524$;
    EXECUTE $c524$CREATE POLICY "Users can insert their own lead scores" ON "public"."lead_scores" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c524$;
  END IF;
END $p524$;
DO $p525$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_scores' AND policyname = 'Users can update their own lead scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c525$DROP POLICY IF EXISTS "Users can update their own lead scores" ON "public"."lead_scores"$c525$;
    EXECUTE $c525$CREATE POLICY "Users can update their own lead scores" ON "public"."lead_scores" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c525$;
  END IF;
END $p525$;
DO $p526$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_scores' AND policyname = 'Users can view their own lead scores'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c526$DROP POLICY IF EXISTS "Users can view their own lead scores" ON "public"."lead_scores"$c526$;
    EXECUTE $c526$CREATE POLICY "Users can view their own lead scores" ON "public"."lead_scores" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c526$;
  END IF;
END $p526$;
DO $p527$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_sources' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c527$DROP POLICY IF EXISTS "read_only_auth" ON "public"."lead_sources"$c527$;
    EXECUTE $c527$CREATE POLICY "read_only_auth" ON "public"."lead_sources" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c527$;
  END IF;
END $p527$;
DO $p528$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lead_sources' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c528$DROP POLICY IF EXISTS "service_full" ON "public"."lead_sources"$c528$;
    EXECUTE $c528$CREATE POLICY "service_full" ON "public"."lead_sources" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c528$;
  END IF;
END $p528$;
DO $p529$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c529$DROP POLICY IF EXISTS "Users can delete own" ON "public"."life_events"$c529$;
    EXECUTE $c529$CREATE POLICY "Users can delete own" ON "public"."life_events" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c529$;
  END IF;
END $p529$;
DO $p530$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can delete their own life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c530$DROP POLICY IF EXISTS "Users can delete their own life events" ON "public"."life_events"$c530$;
    EXECUTE $c530$CREATE POLICY "Users can delete their own life events" ON "public"."life_events" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c530$;
  END IF;
END $p530$;
DO $p531$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c531$DROP POLICY IF EXISTS "Users can insert own" ON "public"."life_events"$c531$;
    EXECUTE $c531$CREATE POLICY "Users can insert own" ON "public"."life_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c531$;
  END IF;
END $p531$;
DO $p532$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can insert their own life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c532$DROP POLICY IF EXISTS "Users can insert their own life events" ON "public"."life_events"$c532$;
    EXECUTE $c532$CREATE POLICY "Users can insert their own life events" ON "public"."life_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c532$;
  END IF;
END $p532$;
DO $p533$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c533$DROP POLICY IF EXISTS "Users can update own" ON "public"."life_events"$c533$;
    EXECUTE $c533$CREATE POLICY "Users can update own" ON "public"."life_events" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c533$;
  END IF;
END $p533$;
DO $p534$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can update their own life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c534$DROP POLICY IF EXISTS "Users can update their own life events" ON "public"."life_events"$c534$;
    EXECUTE $c534$CREATE POLICY "Users can update their own life events" ON "public"."life_events" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c534$;
  END IF;
END $p534$;
DO $p535$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c535$DROP POLICY IF EXISTS "Users can view own" ON "public"."life_events"$c535$;
    EXECUTE $c535$CREATE POLICY "Users can view own" ON "public"."life_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c535$;
  END IF;
END $p535$;
DO $p536$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'life_events' AND policyname = 'Users can view their own life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c536$DROP POLICY IF EXISTS "Users can view their own life events" ON "public"."life_events"$c536$;
    EXECUTE $c536$CREATE POLICY "Users can view their own life events" ON "public"."life_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c536$;
  END IF;
END $p536$;
DO $p537$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'loss_reasons' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c537$DROP POLICY IF EXISTS "read_only_auth" ON "public"."loss_reasons"$c537$;
    EXECUTE $c537$CREATE POLICY "read_only_auth" ON "public"."loss_reasons" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c537$;
  END IF;
END $p537$;
DO $p538$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'loss_reasons' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c538$DROP POLICY IF EXISTS "service_full" ON "public"."loss_reasons"$c538$;
    EXECUTE $c538$CREATE POLICY "service_full" ON "public"."loss_reasons" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c538$;
  END IF;
END $p538$;
DO $p539$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c539$DROP POLICY IF EXISTS "Users can delete own" ON "public"."lux_intelligence"$c539$;
    EXECUTE $c539$CREATE POLICY "Users can delete own" ON "public"."lux_intelligence" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c539$;
  END IF;
END $p539$;
DO $p540$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can delete their own lux intelligence'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c540$DROP POLICY IF EXISTS "Users can delete their own lux intelligence" ON "public"."lux_intelligence"$c540$;
    EXECUTE $c540$CREATE POLICY "Users can delete their own lux intelligence" ON "public"."lux_intelligence" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c540$;
  END IF;
END $p540$;
DO $p541$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c541$DROP POLICY IF EXISTS "Users can insert own" ON "public"."lux_intelligence"$c541$;
    EXECUTE $c541$CREATE POLICY "Users can insert own" ON "public"."lux_intelligence" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c541$;
  END IF;
END $p541$;
DO $p542$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can insert their own lux intelligence'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c542$DROP POLICY IF EXISTS "Users can insert their own lux intelligence" ON "public"."lux_intelligence"$c542$;
    EXECUTE $c542$CREATE POLICY "Users can insert their own lux intelligence" ON "public"."lux_intelligence" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c542$;
  END IF;
END $p542$;
DO $p543$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c543$DROP POLICY IF EXISTS "Users can update own" ON "public"."lux_intelligence"$c543$;
    EXECUTE $c543$CREATE POLICY "Users can update own" ON "public"."lux_intelligence" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c543$;
  END IF;
END $p543$;
DO $p544$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can update their own lux intelligence'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c544$DROP POLICY IF EXISTS "Users can update their own lux intelligence" ON "public"."lux_intelligence"$c544$;
    EXECUTE $c544$CREATE POLICY "Users can update their own lux intelligence" ON "public"."lux_intelligence" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c544$;
  END IF;
END $p544$;
DO $p545$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c545$DROP POLICY IF EXISTS "Users can view own" ON "public"."lux_intelligence"$c545$;
    EXECUTE $c545$CREATE POLICY "Users can view own" ON "public"."lux_intelligence" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c545$;
  END IF;
END $p545$;
DO $p546$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'lux_intelligence' AND policyname = 'Users can view their own lux intelligence'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c546$DROP POLICY IF EXISTS "Users can view their own lux intelligence" ON "public"."lux_intelligence"$c546$;
    EXECUTE $c546$CREATE POLICY "Users can view their own lux intelligence" ON "public"."lux_intelligence" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c546$;
  END IF;
END $p546$;
DO $p547$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'marketing_campaign_stats' AND policyname = 'Users can insert their own marketing stats'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c547$DROP POLICY IF EXISTS "Users can insert their own marketing stats" ON "public"."marketing_campaign_stats"$c547$;
    EXECUTE $c547$CREATE POLICY "Users can insert their own marketing stats" ON "public"."marketing_campaign_stats" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c547$;
  END IF;
END $p547$;
DO $p548$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'marketing_campaign_stats' AND policyname = 'Users can update their own marketing stats'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c548$DROP POLICY IF EXISTS "Users can update their own marketing stats" ON "public"."marketing_campaign_stats"$c548$;
    EXECUTE $c548$CREATE POLICY "Users can update their own marketing stats" ON "public"."marketing_campaign_stats" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c548$;
  END IF;
END $p548$;
DO $p549$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'marketing_campaign_stats' AND policyname = 'Users can view their own marketing stats'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c549$DROP POLICY IF EXISTS "Users can view their own marketing stats" ON "public"."marketing_campaign_stats"$c549$;
    EXECUTE $c549$CREATE POLICY "Users can view their own marketing stats" ON "public"."marketing_campaign_stats" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c549$;
  END IF;
END $p549$;
DO $p550$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'marketing_roi_data' AND policyname = 'Users can insert their own ROI data'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c550$DROP POLICY IF EXISTS "Users can insert their own ROI data" ON "public"."marketing_roi_data"$c550$;
    EXECUTE $c550$CREATE POLICY "Users can insert their own ROI data" ON "public"."marketing_roi_data" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c550$;
  END IF;
END $p550$;
DO $p551$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'marketing_roi_data' AND policyname = 'Users can view their own ROI data'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c551$DROP POLICY IF EXISTS "Users can view their own ROI data" ON "public"."marketing_roi_data"$c551$;
    EXECUTE $c551$CREATE POLICY "Users can view their own ROI data" ON "public"."marketing_roi_data" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c551$;
  END IF;
END $p551$;
DO $p552$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meeting_summaries' AND policyname = 'Users can create own meeting summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c552$DROP POLICY IF EXISTS "Users can create own meeting summaries" ON "public"."meeting_summaries"$c552$;
    EXECUTE $c552$CREATE POLICY "Users can create own meeting summaries" ON "public"."meeting_summaries" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c552$;
  END IF;
END $p552$;
DO $p553$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meeting_summaries' AND policyname = 'Users can delete own meeting summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c553$DROP POLICY IF EXISTS "Users can delete own meeting summaries" ON "public"."meeting_summaries"$c553$;
    EXECUTE $c553$CREATE POLICY "Users can delete own meeting summaries" ON "public"."meeting_summaries" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c553$;
  END IF;
END $p553$;
DO $p554$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meeting_summaries' AND policyname = 'Users can update own meeting summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c554$DROP POLICY IF EXISTS "Users can update own meeting summaries" ON "public"."meeting_summaries"$c554$;
    EXECUTE $c554$CREATE POLICY "Users can update own meeting summaries" ON "public"."meeting_summaries" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c554$;
  END IF;
END $p554$;
DO $p555$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meeting_summaries' AND policyname = 'Users can view own meeting summaries'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c555$DROP POLICY IF EXISTS "Users can view own meeting summaries" ON "public"."meeting_summaries"$c555$;
    EXECUTE $c555$CREATE POLICY "Users can view own meeting summaries" ON "public"."meeting_summaries" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c555$;
  END IF;
END $p555$;
DO $p556$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meetings' AND policyname = 'meetings_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c556$DROP POLICY IF EXISTS "meetings_delete" ON "public"."meetings"$c556$;
    EXECUTE $c556$CREATE POLICY "meetings_delete" ON "public"."meetings" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c556$;
  END IF;
END $p556$;
DO $p557$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meetings' AND policyname = 'meetings_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c557$DROP POLICY IF EXISTS "meetings_insert" ON "public"."meetings"$c557$;
    EXECUTE $c557$CREATE POLICY "meetings_insert" ON "public"."meetings" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c557$;
  END IF;
END $p557$;
DO $p558$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meetings' AND policyname = 'meetings_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c558$DROP POLICY IF EXISTS "meetings_select" ON "public"."meetings"$c558$;
    EXECUTE $c558$CREATE POLICY "meetings_select" ON "public"."meetings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c558$;
  END IF;
END $p558$;
DO $p559$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'meetings' AND policyname = 'meetings_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c559$DROP POLICY IF EXISTS "meetings_update" ON "public"."meetings"$c559$;
    EXECUTE $c559$CREATE POLICY "meetings_update" ON "public"."meetings" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c559$;
  END IF;
END $p559$;
DO $p560$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can create their own metaprogram analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c560$DROP POLICY IF EXISTS "Users can create their own metaprogram analysis" ON "public"."metaprogram_analysis"$c560$;
    EXECUTE $c560$CREATE POLICY "Users can create their own metaprogram analysis" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c560$;
  END IF;
END $p560$;
DO $p561$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c561$DROP POLICY IF EXISTS "Users can delete own" ON "public"."metaprogram_analysis"$c561$;
    EXECUTE $c561$CREATE POLICY "Users can delete own" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c561$;
  END IF;
END $p561$;
DO $p562$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can delete their own metaprogram analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c562$DROP POLICY IF EXISTS "Users can delete their own metaprogram analysis" ON "public"."metaprogram_analysis"$c562$;
    EXECUTE $c562$CREATE POLICY "Users can delete their own metaprogram analysis" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c562$;
  END IF;
END $p562$;
DO $p563$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c563$DROP POLICY IF EXISTS "Users can insert own" ON "public"."metaprogram_analysis"$c563$;
    EXECUTE $c563$CREATE POLICY "Users can insert own" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c563$;
  END IF;
END $p563$;
DO $p564$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c564$DROP POLICY IF EXISTS "Users can update own" ON "public"."metaprogram_analysis"$c564$;
    EXECUTE $c564$CREATE POLICY "Users can update own" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c564$;
  END IF;
END $p564$;
DO $p565$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can update their own metaprogram_analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c565$DROP POLICY IF EXISTS "Users can update their own metaprogram_analysis" ON "public"."metaprogram_analysis"$c565$;
    EXECUTE $c565$CREATE POLICY "Users can update their own metaprogram_analysis" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c565$;
  END IF;
END $p565$;
DO $p566$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c566$DROP POLICY IF EXISTS "Users can view own" ON "public"."metaprogram_analysis"$c566$;
    EXECUTE $c566$CREATE POLICY "Users can view own" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c566$;
  END IF;
END $p566$;
DO $p567$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can view their own metaprogram analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c567$DROP POLICY IF EXISTS "Users can view their own metaprogram analysis" ON "public"."metaprogram_analysis"$c567$;
    EXECUTE $c567$CREATE POLICY "Users can view their own metaprogram analysis" ON "public"."metaprogram_analysis" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c567$;
  END IF;
END $p567$;
DO $p568$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'model_pricing_v2' AND policyname = 'model_pricing_v2_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c568$DROP POLICY IF EXISTS "model_pricing_v2_select" ON "public"."model_pricing_v2"$c568$;
    EXECUTE $c568$CREATE POLICY "model_pricing_v2_select" ON "public"."model_pricing_v2" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c568$;
  END IF;
END $p568$;
DO $p569$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'mql_classifications' AND policyname = 'mqlcls_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c569$DROP POLICY IF EXISTS "mqlcls_owner_all" ON "public"."mql_classifications"$c569$;
    EXECUTE $c569$CREATE POLICY "mqlcls_owner_all" ON "public"."mql_classifications" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c569$;
  END IF;
END $p569$;
DO $p570$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'mql_criteria' AND policyname = 'mqlc_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c570$DROP POLICY IF EXISTS "mqlc_owner_all" ON "public"."mql_criteria"$c570$;
    EXECUTE $c570$CREATE POLICY "mqlc_owner_all" ON "public"."mql_criteria" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c570$;
  END IF;
END $p570$;
DO $p571$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'neuro_behavioral_history' AND policyname = 'Users can insert their own contact''s neuro history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_behavioral_history.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))') THEN
    EXECUTE $c571$DROP POLICY IF EXISTS "Users can insert their own contact's neuro history" ON "public"."neuro_behavioral_history"$c571$;
    EXECUTE $c571$CREATE POLICY "Users can insert their own contact's neuro history" ON "public"."neuro_behavioral_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_behavioral_history.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c571$;
  END IF;
END $p571$;
DO $p572$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'neuro_behavioral_history' AND policyname = 'Users can view their own contact''s neuro history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_behavioral_history.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c572$DROP POLICY IF EXISTS "Users can view their own contact's neuro history" ON "public"."neuro_behavioral_history"$c572$;
    EXECUTE $c572$CREATE POLICY "Users can view their own contact's neuro history" ON "public"."neuro_behavioral_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_behavioral_history.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c572$;
  END IF;
END $p572$;
DO $p573$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'neuro_pnl_sessions' AND policyname = 'Users can update neuro pnl sessions'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_pnl_sessions.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c573$DROP POLICY IF EXISTS "Users can update neuro pnl sessions" ON "public"."neuro_pnl_sessions"$c573$;
    EXECUTE $c573$CREATE POLICY "Users can update neuro pnl sessions" ON "public"."neuro_pnl_sessions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_pnl_sessions.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c573$;
  END IF;
END $p573$;
DO $p574$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'neuro_pnl_sessions' AND policyname = 'Users can view neuro pnl sessions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_pnl_sessions.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c574$DROP POLICY IF EXISTS "Users can view neuro pnl sessions" ON "public"."neuro_pnl_sessions"$c574$;
    EXECUTE $c574$CREATE POLICY "Users can view neuro pnl sessions" ON "public"."neuro_pnl_sessions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = neuro_pnl_sessions.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c574$;
  END IF;
END $p574$;
DO $p575$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'nlp_extractions' AND policyname = 'nlp_extractions_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c575$DROP POLICY IF EXISTS "nlp_extractions_insert" ON "public"."nlp_extractions"$c575$;
    EXECUTE $c575$CREATE POLICY "nlp_extractions_insert" ON "public"."nlp_extractions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c575$;
  END IF;
END $p575$;
DO $p576$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'nlp_extractions' AND policyname = 'nlp_extractions_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c576$DROP POLICY IF EXISTS "nlp_extractions_select" ON "public"."nlp_extractions"$c576$;
    EXECUTE $c576$CREATE POLICY "nlp_extractions_select" ON "public"."nlp_extractions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c576$;
  END IF;
END $p576$;
DO $p577$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'nlp_feedback' AND policyname = 'Users can insert their own feedback'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c577$DROP POLICY IF EXISTS "Users can insert their own feedback" ON "public"."nlp_feedback"$c577$;
    EXECUTE $c577$CREATE POLICY "Users can insert their own feedback" ON "public"."nlp_feedback" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c577$;
  END IF;
END $p577$;
DO $p578$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'nlp_feedback' AND policyname = 'Users can view their own feedback'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c578$DROP POLICY IF EXISTS "Users can view their own feedback" ON "public"."nlp_feedback"$c578$;
    EXECUTE $c578$CREATE POLICY "Users can view their own feedback" ON "public"."nlp_feedback" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c578$;
  END IF;
END $p578$;
DO $p579$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notification_logs' AND policyname = 'Users can view their own notification logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c579$DROP POLICY IF EXISTS "Users can view their own notification logs" ON "public"."notification_logs"$c579$;
    EXECUTE $c579$CREATE POLICY "Users can view their own notification logs" ON "public"."notification_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c579$;
  END IF;
END $p579$;
DO $p580$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notification_preferences' AND policyname = 'self read prefs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c580$DROP POLICY IF EXISTS "self read prefs" ON "public"."notification_preferences"$c580$;
    EXECUTE $c580$CREATE POLICY "self read prefs" ON "public"."notification_preferences" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c580$;
  END IF;
END $p580$;
DO $p581$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notification_preferences' AND policyname = 'self update prefs'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c581$DROP POLICY IF EXISTS "self update prefs" ON "public"."notification_preferences"$c581$;
    EXECUTE $c581$CREATE POLICY "self update prefs" ON "public"."notification_preferences" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c581$;
  END IF;
END $p581$;
DO $p582$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notification_preferences' AND policyname = 'self upsert prefs'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c582$DROP POLICY IF EXISTS "self upsert prefs" ON "public"."notification_preferences"$c582$;
    EXECUTE $c582$CREATE POLICY "self upsert prefs" ON "public"."notification_preferences" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c582$;
  END IF;
END $p582$;
DO $p583$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notifications' AND policyname = 'notifications_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c583$DROP POLICY IF EXISTS "notifications_delete" ON "public"."notifications"$c583$;
    EXECUTE $c583$CREATE POLICY "notifications_delete" ON "public"."notifications" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c583$;
  END IF;
END $p583$;
DO $p584$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notifications' AND policyname = 'notifications_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c584$DROP POLICY IF EXISTS "notifications_insert" ON "public"."notifications"$c584$;
    EXECUTE $c584$CREATE POLICY "notifications_insert" ON "public"."notifications" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c584$;
  END IF;
END $p584$;
DO $p585$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notifications' AND policyname = 'notifications_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c585$DROP POLICY IF EXISTS "notifications_select" ON "public"."notifications"$c585$;
    EXECUTE $c585$CREATE POLICY "notifications_select" ON "public"."notifications" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c585$;
  END IF;
END $p585$;
DO $p586$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'notifications' AND policyname = 'notifications_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c586$DROP POLICY IF EXISTS "notifications_update" ON "public"."notifications"$c586$;
    EXECUTE $c586$CREATE POLICY "notifications_update" ON "public"."notifications" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c586$;
  END IF;
END $p586$;
DO $p587$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'nurturing_enrollments' AND policyname = 'Users manage own nurturing enrollments'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c587$DROP POLICY IF EXISTS "Users manage own nurturing enrollments" ON "public"."nurturing_enrollments"$c587$;
    EXECUTE $c587$CREATE POLICY "Users manage own nurturing enrollments" ON "public"."nurturing_enrollments" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c587$;
  END IF;
END $p587$;
DO $p588$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'nurturing_executions' AND policyname = 'ne_owner_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c588$DROP POLICY IF EXISTS "ne_owner_all" ON "public"."nurturing_executions"$c588$;
    EXECUTE $c588$CREATE POLICY "ne_owner_all" ON "public"."nurturing_executions" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c588$;
  END IF;
END $p588$;
DO $p589$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'nurturing_workflows' AND policyname = 'Users manage own nurturing workflows'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c589$DROP POLICY IF EXISTS "Users manage own nurturing workflows" ON "public"."nurturing_workflows"$c589$;
    EXECUTE $c589$CREATE POLICY "Users manage own nurturing workflows" ON "public"."nurturing_workflows" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c589$;
  END IF;
END $p589$;
DO $p590$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'objection_example_feedback' AND policyname = 'Users delete own objection feedback'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c590$DROP POLICY IF EXISTS "Users delete own objection feedback" ON "public"."objection_example_feedback"$c590$;
    EXECUTE $c590$CREATE POLICY "Users delete own objection feedback" ON "public"."objection_example_feedback" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c590$;
  END IF;
END $p590$;
DO $p591$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'objection_example_feedback' AND policyname = 'Users insert own objection feedback'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c591$DROP POLICY IF EXISTS "Users insert own objection feedback" ON "public"."objection_example_feedback"$c591$;
    EXECUTE $c591$CREATE POLICY "Users insert own objection feedback" ON "public"."objection_example_feedback" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c591$;
  END IF;
END $p591$;
DO $p592$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'objection_example_feedback' AND policyname = 'Users update own objection feedback'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c592$DROP POLICY IF EXISTS "Users update own objection feedback" ON "public"."objection_example_feedback"$c592$;
    EXECUTE $c592$CREATE POLICY "Users update own objection feedback" ON "public"."objection_example_feedback" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c592$;
  END IF;
END $p592$;
DO $p593$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'objection_example_feedback' AND policyname = 'Users view own objection feedback'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c593$DROP POLICY IF EXISTS "Users view own objection feedback" ON "public"."objection_example_feedback"$c593$;
    EXECUTE $c593$CREATE POLICY "Users view own objection feedback" ON "public"."objection_example_feedback" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c593$;
  END IF;
END $p593$;
DO $p594$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can delete own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c594$DROP POLICY IF EXISTS "Users can delete own" ON "public"."offer_suggestions"$c594$;
    EXECUTE $c594$CREATE POLICY "Users can delete own" ON "public"."offer_suggestions" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c594$;
  END IF;
END $p594$;
DO $p595$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can delete their own offer suggestions'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c595$DROP POLICY IF EXISTS "Users can delete their own offer suggestions" ON "public"."offer_suggestions"$c595$;
    EXECUTE $c595$CREATE POLICY "Users can delete their own offer suggestions" ON "public"."offer_suggestions" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c595$;
  END IF;
END $p595$;
DO $p596$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can insert own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c596$DROP POLICY IF EXISTS "Users can insert own" ON "public"."offer_suggestions"$c596$;
    EXECUTE $c596$CREATE POLICY "Users can insert own" ON "public"."offer_suggestions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c596$;
  END IF;
END $p596$;
DO $p597$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can insert their own offer suggestions'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c597$DROP POLICY IF EXISTS "Users can insert their own offer suggestions" ON "public"."offer_suggestions"$c597$;
    EXECUTE $c597$CREATE POLICY "Users can insert their own offer suggestions" ON "public"."offer_suggestions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c597$;
  END IF;
END $p597$;
DO $p598$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can update own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c598$DROP POLICY IF EXISTS "Users can update own" ON "public"."offer_suggestions"$c598$;
    EXECUTE $c598$CREATE POLICY "Users can update own" ON "public"."offer_suggestions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c598$;
  END IF;
END $p598$;
DO $p599$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can update their own offer suggestions'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c599$DROP POLICY IF EXISTS "Users can update their own offer suggestions" ON "public"."offer_suggestions"$c599$;
    EXECUTE $c599$CREATE POLICY "Users can update their own offer suggestions" ON "public"."offer_suggestions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c599$;
  END IF;
END $p599$;
DO $p600$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can view own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c600$DROP POLICY IF EXISTS "Users can view own" ON "public"."offer_suggestions"$c600$;
    EXECUTE $c600$CREATE POLICY "Users can view own" ON "public"."offer_suggestions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c600$;
  END IF;
END $p600$;
DO $p601$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'offer_suggestions' AND policyname = 'Users can view their own offer suggestions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c601$DROP POLICY IF EXISTS "Users can view their own offer suggestions" ON "public"."offer_suggestions"$c601$;
    EXECUTE $c601$CREATE POLICY "Users can view their own offer suggestions" ON "public"."offer_suggestions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c601$;
  END IF;
END $p601$;
DO $p602$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'people_intelligence_events' AND policyname = 'pie_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c602$DROP POLICY IF EXISTS "pie_delete_own" ON "public"."people_intelligence_events"$c602$;
    EXECUTE $c602$CREATE POLICY "pie_delete_own" ON "public"."people_intelligence_events" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c602$;
  END IF;
END $p602$;
DO $p603$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'people_intelligence_events' AND policyname = 'pie_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c603$DROP POLICY IF EXISTS "pie_insert_own" ON "public"."people_intelligence_events"$c603$;
    EXECUTE $c603$CREATE POLICY "pie_insert_own" ON "public"."people_intelligence_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c603$;
  END IF;
END $p603$;
DO $p604$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'people_intelligence_events' AND policyname = 'pie_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c604$DROP POLICY IF EXISTS "pie_select_own" ON "public"."people_intelligence_events"$c604$;
    EXECUTE $c604$CREATE POLICY "pie_select_own" ON "public"."people_intelligence_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c604$;
  END IF;
END $p604$;
DO $p605$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'permissions' AND policyname = 'Authenticated read permissions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c605$DROP POLICY IF EXISTS "Authenticated read permissions" ON "public"."permissions"$c605$;
    EXECUTE $c605$CREATE POLICY "Authenticated read permissions" ON "public"."permissions" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true)$c605$;
  END IF;
END $p605$;
DO $p606$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'permissions' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c606$DROP POLICY IF EXISTS "read_only_auth" ON "public"."permissions"$c606$;
    EXECUTE $c606$CREATE POLICY "read_only_auth" ON "public"."permissions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c606$;
  END IF;
END $p606$;
DO $p607$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'permissions' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c607$DROP POLICY IF EXISTS "service_full" ON "public"."permissions"$c607$;
    EXECUTE $c607$CREATE POLICY "service_full" ON "public"."permissions" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c607$;
  END IF;
END $p607$;
DO $p608$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'phone_validations' AND policyname = 'pv_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c608$DROP POLICY IF EXISTS "pv_delete_own" ON "public"."phone_validations"$c608$;
    EXECUTE $c608$CREATE POLICY "pv_delete_own" ON "public"."phone_validations" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c608$;
  END IF;
END $p608$;
DO $p609$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'phone_validations' AND policyname = 'pv_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c609$DROP POLICY IF EXISTS "pv_insert_own" ON "public"."phone_validations"$c609$;
    EXECUTE $c609$CREATE POLICY "pv_insert_own" ON "public"."phone_validations" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c609$;
  END IF;
END $p609$;
DO $p610$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'phone_validations' AND policyname = 'pv_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c610$DROP POLICY IF EXISTS "pv_select_own" ON "public"."phone_validations"$c610$;
    EXECUTE $c610$CREATE POLICY "pv_select_own" ON "public"."phone_validations" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c610$;
  END IF;
END $p610$;
DO $p611$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'phone_validations' AND policyname = 'pv_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c611$DROP POLICY IF EXISTS "pv_update_own" ON "public"."phone_validations"$c611$;
    EXECUTE $c611$CREATE POLICY "pv_update_own" ON "public"."phone_validations" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c611$;
  END IF;
END $p611$;
DO $p612$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'pipeline_stage_transitions' AND policyname = 'Leitura pública de transições'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c612$DROP POLICY IF EXISTS "Leitura pública de transições" ON "public"."pipeline_stage_transitions"$c612$;
    EXECUTE $c612$CREATE POLICY "Leitura pública de transições" ON "public"."pipeline_stage_transitions" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true)$c612$;
  END IF;
END $p612$;
DO $p613$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'pipeline_stages' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c613$DROP POLICY IF EXISTS "read_only_auth" ON "public"."pipeline_stages"$c613$;
    EXECUTE $c613$CREATE POLICY "read_only_auth" ON "public"."pipeline_stages" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c613$;
  END IF;
END $p613$;
DO $p614$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'pipeline_stages' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c614$DROP POLICY IF EXISTS "service_full" ON "public"."pipeline_stages"$c614$;
    EXECUTE $c614$CREATE POLICY "service_full" ON "public"."pipeline_stages" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c614$;
  END IF;
END $p614$;
DO $p615$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'pipelines' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c615$DROP POLICY IF EXISTS "read_only_auth" ON "public"."pipelines"$c615$;
    EXECUTE $c615$CREATE POLICY "read_only_auth" ON "public"."pipelines" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c615$;
  END IF;
END $p615$;
DO $p616$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'pipelines' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c616$DROP POLICY IF EXISTS "service_full" ON "public"."pipelines"$c616$;
    EXECUTE $c616$CREATE POLICY "service_full" ON "public"."pipelines" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c616$;
  END IF;
END $p616$;
DO $p617$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'playbook_usage_log' AND policyname = 'playbook_usage_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c617$DROP POLICY IF EXISTS "playbook_usage_insert_own" ON "public"."playbook_usage_log"$c617$;
    EXECUTE $c617$CREATE POLICY "playbook_usage_insert_own" ON "public"."playbook_usage_log" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c617$;
  END IF;
END $p617$;
DO $p618$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'playbook_usage_log' AND policyname = 'playbook_usage_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c618$DROP POLICY IF EXISTS "playbook_usage_select_own" ON "public"."playbook_usage_log"$c618$;
    EXECUTE $c618$CREATE POLICY "playbook_usage_select_own" ON "public"."playbook_usage_log" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c618$;
  END IF;
END $p618$;
DO $p619$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'portfolio_settings' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c619$DROP POLICY IF EXISTS "read_only_auth" ON "public"."portfolio_settings"$c619$;
    EXECUTE $c619$CREATE POLICY "read_only_auth" ON "public"."portfolio_settings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c619$;
  END IF;
END $p619$;
DO $p620$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'portfolio_settings' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c620$DROP POLICY IF EXISTS "service_full" ON "public"."portfolio_settings"$c620$;
    EXECUTE $c620$CREATE POLICY "service_full" ON "public"."portfolio_settings" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c620$;
  END IF;
END $p620$;
DO $p621$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles' AND policyname = 'Users can insert their own profile'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = id)') THEN
    EXECUTE $c621$DROP POLICY IF EXISTS "Users can insert their own profile" ON "public"."profiles"$c621$;
    EXECUTE $c621$CREATE POLICY "Users can insert their own profile" ON "public"."profiles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = id))$c621$;
  END IF;
END $p621$;
DO $p622$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles' AND policyname = 'Users can update their own profile'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c622$DROP POLICY IF EXISTS "Users can update their own profile" ON "public"."profiles"$c622$;
    EXECUTE $c622$CREATE POLICY "Users can update their own profile" ON "public"."profiles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = id))$c622$;
  END IF;
END $p622$;
DO $p623$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles' AND policyname = 'Users can view their own profile'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c623$DROP POLICY IF EXISTS "Users can view their own profile" ON "public"."profiles"$c623$;
    EXECUTE $c623$CREATE POLICY "Users can view their own profile" ON "public"."profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = id))$c623$;
  END IF;
END $p623$;
DO $p624$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles' AND policyname = 'service_role_full_profiles'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c624$DROP POLICY IF EXISTS "service_role_full_profiles" ON "public"."profiles"$c624$;
    EXECUTE $c624$CREATE POLICY "service_role_full_profiles" ON "public"."profiles" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c624$;
  END IF;
END $p624$;
DO $p625$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles' AND policyname = 'singu_profiles_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = id)') THEN
    EXECUTE $c625$DROP POLICY IF EXISTS "singu_profiles_insert" ON "public"."profiles"$c625$;
    EXECUTE $c625$CREATE POLICY "singu_profiles_insert" ON "public"."profiles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = id))$c625$;
  END IF;
END $p625$;
DO $p626$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles' AND policyname = 'singu_profiles_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c626$DROP POLICY IF EXISTS "singu_profiles_select" ON "public"."profiles"$c626$;
    EXECUTE $c626$CREATE POLICY "singu_profiles_select" ON "public"."profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = id))$c626$;
  END IF;
END $p626$;
DO $p627$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles' AND policyname = 'singu_profiles_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c627$DROP POLICY IF EXISTS "singu_profiles_update" ON "public"."profiles"$c627$;
    EXECUTE $c627$CREATE POLICY "singu_profiles_update" ON "public"."profiles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = id))$c627$;
  END IF;
END $p627$;
DO $p628$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'proposals' AND policyname = 'proposals_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c628$DROP POLICY IF EXISTS "proposals_delete" ON "public"."proposals"$c628$;
    EXECUTE $c628$CREATE POLICY "proposals_delete" ON "public"."proposals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c628$;
  END IF;
END $p628$;
DO $p629$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'proposals' AND policyname = 'proposals_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c629$DROP POLICY IF EXISTS "proposals_insert" ON "public"."proposals"$c629$;
    EXECUTE $c629$CREATE POLICY "proposals_insert" ON "public"."proposals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c629$;
  END IF;
END $p629$;
DO $p630$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'proposals' AND policyname = 'proposals_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c630$DROP POLICY IF EXISTS "proposals_select" ON "public"."proposals"$c630$;
    EXECUTE $c630$CREATE POLICY "proposals_select" ON "public"."proposals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c630$;
  END IF;
END $p630$;
DO $p631$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'proposals' AND policyname = 'proposals_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c631$DROP POLICY IF EXISTS "proposals_update" ON "public"."proposals"$c631$;
    EXECUTE $c631$CREATE POLICY "proposals_update" ON "public"."proposals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c631$;
  END IF;
END $p631$;
DO $p632$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'Users can delete their own purchase history'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c632$DROP POLICY IF EXISTS "Users can delete their own purchase history" ON "public"."purchase_history"$c632$;
    EXECUTE $c632$CREATE POLICY "Users can delete their own purchase history" ON "public"."purchase_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c632$;
  END IF;
END $p632$;
DO $p633$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'Users can insert their own purchase history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c633$DROP POLICY IF EXISTS "Users can insert their own purchase history" ON "public"."purchase_history"$c633$;
    EXECUTE $c633$CREATE POLICY "Users can insert their own purchase history" ON "public"."purchase_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c633$;
  END IF;
END $p633$;
DO $p634$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'Users can update their own purchase history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c634$DROP POLICY IF EXISTS "Users can update their own purchase history" ON "public"."purchase_history"$c634$;
    EXECUTE $c634$CREATE POLICY "Users can update their own purchase history" ON "public"."purchase_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c634$;
  END IF;
END $p634$;
DO $p635$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'Users can view their own purchase history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c635$DROP POLICY IF EXISTS "Users can view their own purchase history" ON "public"."purchase_history"$c635$;
    EXECUTE $c635$CREATE POLICY "Users can view their own purchase history" ON "public"."purchase_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c635$;
  END IF;
END $p635$;
DO $p636$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'purchase_history_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c636$DROP POLICY IF EXISTS "purchase_history_delete" ON "public"."purchase_history"$c636$;
    EXECUTE $c636$CREATE POLICY "purchase_history_delete" ON "public"."purchase_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c636$;
  END IF;
END $p636$;
DO $p637$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'purchase_history_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c637$DROP POLICY IF EXISTS "purchase_history_insert" ON "public"."purchase_history"$c637$;
    EXECUTE $c637$CREATE POLICY "purchase_history_insert" ON "public"."purchase_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c637$;
  END IF;
END $p637$;
DO $p638$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'purchase_history_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c638$DROP POLICY IF EXISTS "purchase_history_select" ON "public"."purchase_history"$c638$;
    EXECUTE $c638$CREATE POLICY "purchase_history_select" ON "public"."purchase_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c638$;
  END IF;
END $p638$;
DO $p639$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'purchase_history' AND policyname = 'purchase_history_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c639$DROP POLICY IF EXISTS "purchase_history_update" ON "public"."purchase_history"$c639$;
    EXECUTE $c639$CREATE POLICY "purchase_history_update" ON "public"."purchase_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c639$;
  END IF;
END $p639$;
DO $p640$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'push_subscriptions' AND policyname = 'Users can create their own subscriptions'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c640$DROP POLICY IF EXISTS "Users can create their own subscriptions" ON "public"."push_subscriptions"$c640$;
    EXECUTE $c640$CREATE POLICY "Users can create their own subscriptions" ON "public"."push_subscriptions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c640$;
  END IF;
END $p640$;
DO $p641$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'push_subscriptions' AND policyname = 'Users can delete their own subscriptions'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c641$DROP POLICY IF EXISTS "Users can delete their own subscriptions" ON "public"."push_subscriptions"$c641$;
    EXECUTE $c641$CREATE POLICY "Users can delete their own subscriptions" ON "public"."push_subscriptions" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c641$;
  END IF;
END $p641$;
DO $p642$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'push_subscriptions' AND policyname = 'Users can update their own subscriptions'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c642$DROP POLICY IF EXISTS "Users can update their own subscriptions" ON "public"."push_subscriptions"$c642$;
    EXECUTE $c642$CREATE POLICY "Users can update their own subscriptions" ON "public"."push_subscriptions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c642$;
  END IF;
END $p642$;
DO $p643$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'push_subscriptions' AND policyname = 'Users can view own push subscriptions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c643$DROP POLICY IF EXISTS "Users can view own push subscriptions" ON "public"."push_subscriptions"$c643$;
    EXECUTE $c643$CREATE POLICY "Users can view own push subscriptions" ON "public"."push_subscriptions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c643$;
  END IF;
END $p643$;
DO $p644$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'push_subscriptions' AND policyname = 'Users can view their own subscriptions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c644$DROP POLICY IF EXISTS "Users can view their own subscriptions" ON "public"."push_subscriptions"$c644$;
    EXECUTE $c644$CREATE POLICY "Users can view their own subscriptions" ON "public"."push_subscriptions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c644$;
  END IF;
END $p644$;
DO $p645$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'quick_notes' AND policyname = 'quick_notes_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c645$DROP POLICY IF EXISTS "quick_notes_delete" ON "public"."quick_notes"$c645$;
    EXECUTE $c645$CREATE POLICY "quick_notes_delete" ON "public"."quick_notes" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c645$;
  END IF;
END $p645$;
DO $p646$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'quick_notes' AND policyname = 'quick_notes_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c646$DROP POLICY IF EXISTS "quick_notes_insert" ON "public"."quick_notes"$c646$;
    EXECUTE $c646$CREATE POLICY "quick_notes_insert" ON "public"."quick_notes" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c646$;
  END IF;
END $p646$;
DO $p647$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'quick_notes' AND policyname = 'quick_notes_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c647$DROP POLICY IF EXISTS "quick_notes_select" ON "public"."quick_notes"$c647$;
    EXECUTE $c647$CREATE POLICY "quick_notes_select" ON "public"."quick_notes" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c647$;
  END IF;
END $p647$;
DO $p648$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'quick_notes' AND policyname = 'quick_notes_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c648$DROP POLICY IF EXISTS "quick_notes_update" ON "public"."quick_notes"$c648$;
    EXECUTE $c648$CREATE POLICY "quick_notes_update" ON "public"."quick_notes" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c648$;
  END IF;
END $p648$;
DO $p649$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ragas_scores' AND policyname = 'ragas_scores_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c649$DROP POLICY IF EXISTS "ragas_scores_insert" ON "public"."ragas_scores"$c649$;
    EXECUTE $c649$CREATE POLICY "ragas_scores_insert" ON "public"."ragas_scores" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c649$;
  END IF;
END $p649$;
DO $p650$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ragas_scores' AND policyname = 'ragas_scores_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c650$DROP POLICY IF EXISTS "ragas_scores_select" ON "public"."ragas_scores"$c650$;
    EXECUTE $c650$CREATE POLICY "ragas_scores_select" ON "public"."ragas_scores" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c650$;
  END IF;
END $p650$;
DO $p651$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reframing_analysis' AND policyname = 'Users can create their own reframing analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c651$DROP POLICY IF EXISTS "Users can create their own reframing analysis" ON "public"."reframing_analysis"$c651$;
    EXECUTE $c651$CREATE POLICY "Users can create their own reframing analysis" ON "public"."reframing_analysis" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c651$;
  END IF;
END $p651$;
DO $p652$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reframing_analysis' AND policyname = 'Users can update their own reframing analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c652$DROP POLICY IF EXISTS "Users can update their own reframing analysis" ON "public"."reframing_analysis"$c652$;
    EXECUTE $c652$CREATE POLICY "Users can update their own reframing analysis" ON "public"."reframing_analysis" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c652$;
  END IF;
END $p652$;
DO $p653$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reframing_analysis' AND policyname = 'Users can view their own reframing analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c653$DROP POLICY IF EXISTS "Users can view their own reframing analysis" ON "public"."reframing_analysis"$c653$;
    EXECUTE $c653$CREATE POLICY "Users can view their own reframing analysis" ON "public"."reframing_analysis" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c653$;
  END IF;
END $p653$;
DO $p654$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reframing_analysis_audit' AND policyname = 'Users can view their own reframing audit'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c654$DROP POLICY IF EXISTS "Users can view their own reframing audit" ON "public"."reframing_analysis_audit"$c654$;
    EXECUTE $c654$CREATE POLICY "Users can view their own reframing audit" ON "public"."reframing_analysis_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c654$;
  END IF;
END $p654$;
DO $p655$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reminders' AND policyname = 'reminders_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c655$DROP POLICY IF EXISTS "reminders_delete" ON "public"."reminders"$c655$;
    EXECUTE $c655$CREATE POLICY "reminders_delete" ON "public"."reminders" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c655$;
  END IF;
END $p655$;
DO $p656$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reminders' AND policyname = 'reminders_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c656$DROP POLICY IF EXISTS "reminders_insert" ON "public"."reminders"$c656$;
    EXECUTE $c656$CREATE POLICY "reminders_insert" ON "public"."reminders" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c656$;
  END IF;
END $p656$;
DO $p657$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reminders' AND policyname = 'reminders_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c657$DROP POLICY IF EXISTS "reminders_select" ON "public"."reminders"$c657$;
    EXECUTE $c657$CREATE POLICY "reminders_select" ON "public"."reminders" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c657$;
  END IF;
END $p657$;
DO $p658$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'reminders' AND policyname = 'reminders_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c658$DROP POLICY IF EXISTS "reminders_update" ON "public"."reminders"$c658$;
    EXECUTE $c658$CREATE POLICY "reminders_update" ON "public"."reminders" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c658$;
  END IF;
END $p658$;
DO $p659$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_alerts' AND policyname = 'Users delete own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c659$DROP POLICY IF EXISTS "Users delete own alerts" ON "public"."revops_alerts"$c659$;
    EXECUTE $c659$CREATE POLICY "Users delete own alerts" ON "public"."revops_alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c659$;
  END IF;
END $p659$;
DO $p660$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_alerts' AND policyname = 'Users insert own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c660$DROP POLICY IF EXISTS "Users insert own alerts" ON "public"."revops_alerts"$c660$;
    EXECUTE $c660$CREATE POLICY "Users insert own alerts" ON "public"."revops_alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c660$;
  END IF;
END $p660$;
DO $p661$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_alerts' AND policyname = 'Users update own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c661$DROP POLICY IF EXISTS "Users update own alerts" ON "public"."revops_alerts"$c661$;
    EXECUTE $c661$CREATE POLICY "Users update own alerts" ON "public"."revops_alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c661$;
  END IF;
END $p661$;
DO $p662$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_alerts' AND policyname = 'Users view own alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c662$DROP POLICY IF EXISTS "Users view own alerts" ON "public"."revops_alerts"$c662$;
    EXECUTE $c662$CREATE POLICY "Users view own alerts" ON "public"."revops_alerts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c662$;
  END IF;
END $p662$;
DO $p663$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_benchmarks' AND policyname = 'Users delete own benchmarks'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c663$DROP POLICY IF EXISTS "Users delete own benchmarks" ON "public"."revops_benchmarks"$c663$;
    EXECUTE $c663$CREATE POLICY "Users delete own benchmarks" ON "public"."revops_benchmarks" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c663$;
  END IF;
END $p663$;
DO $p664$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_benchmarks' AND policyname = 'Users insert own benchmarks'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c664$DROP POLICY IF EXISTS "Users insert own benchmarks" ON "public"."revops_benchmarks"$c664$;
    EXECUTE $c664$CREATE POLICY "Users insert own benchmarks" ON "public"."revops_benchmarks" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c664$;
  END IF;
END $p664$;
DO $p665$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_benchmarks' AND policyname = 'Users update own benchmarks'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c665$DROP POLICY IF EXISTS "Users update own benchmarks" ON "public"."revops_benchmarks"$c665$;
    EXECUTE $c665$CREATE POLICY "Users update own benchmarks" ON "public"."revops_benchmarks" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c665$;
  END IF;
END $p665$;
DO $p666$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_benchmarks' AND policyname = 'Users view own benchmarks'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c666$DROP POLICY IF EXISTS "Users view own benchmarks" ON "public"."revops_benchmarks"$c666$;
    EXECUTE $c666$CREATE POLICY "Users view own benchmarks" ON "public"."revops_benchmarks" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c666$;
  END IF;
END $p666$;
DO $p667$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_snapshots' AND policyname = 'Users delete own snapshots'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c667$DROP POLICY IF EXISTS "Users delete own snapshots" ON "public"."revops_snapshots"$c667$;
    EXECUTE $c667$CREATE POLICY "Users delete own snapshots" ON "public"."revops_snapshots" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c667$;
  END IF;
END $p667$;
DO $p668$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_snapshots' AND policyname = 'Users insert own snapshots'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c668$DROP POLICY IF EXISTS "Users insert own snapshots" ON "public"."revops_snapshots"$c668$;
    EXECUTE $c668$CREATE POLICY "Users insert own snapshots" ON "public"."revops_snapshots" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c668$;
  END IF;
END $p668$;
DO $p669$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'revops_snapshots' AND policyname = 'Users view own snapshots'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c669$DROP POLICY IF EXISTS "Users view own snapshots" ON "public"."revops_snapshots"$c669$;
    EXECUTE $c669$CREATE POLICY "Users view own snapshots" ON "public"."revops_snapshots" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c669$;
  END IF;
END $p669$;
DO $p670$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'rfm_analysis' AND policyname = 'Users can manage their own RFM analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c670$DROP POLICY IF EXISTS "Users can manage their own RFM analysis" ON "public"."rfm_analysis"$c670$;
    EXECUTE $c670$CREATE POLICY "Users can manage their own RFM analysis" ON "public"."rfm_analysis" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id))$c670$;
  END IF;
END $p670$;
DO $p671$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'rfm_history' AND policyname = 'Users can view their own RFM history'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c671$DROP POLICY IF EXISTS "Users can view their own RFM history" ON "public"."rfm_history"$c671$;
    EXECUTE $c671$CREATE POLICY "Users can view their own RFM history" ON "public"."rfm_history" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id))$c671$;
  END IF;
END $p671$;
DO $p672$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'rfm_metrics' AND policyname = 'Users can view their RFM metrics'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c672$DROP POLICY IF EXISTS "Users can view their RFM metrics" ON "public"."rfm_metrics"$c672$;
    EXECUTE $c672$CREATE POLICY "Users can view their RFM metrics" ON "public"."rfm_metrics" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id))$c672$;
  END IF;
END $p672$;
DO $p673$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'rfm_segment_config' AND policyname = 'Users can manage their RFM segment config'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c673$DROP POLICY IF EXISTS "Users can manage their RFM segment config" ON "public"."rfm_segment_config"$c673$;
    EXECUTE $c673$CREATE POLICY "Users can manage their RFM segment config" ON "public"."rfm_segment_config" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id))$c673$;
  END IF;
END $p673$;
DO $p674$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'role_permissions' AND policyname = 'Authenticated read role_permissions'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c674$DROP POLICY IF EXISTS "Authenticated read role_permissions" ON "public"."role_permissions"$c674$;
    EXECUTE $c674$CREATE POLICY "Authenticated read role_permissions" ON "public"."role_permissions" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true)$c674$;
  END IF;
END $p674$;
DO $p675$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'role_permissions' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c675$DROP POLICY IF EXISTS "read_only_auth" ON "public"."role_permissions"$c675$;
    EXECUTE $c675$CREATE POLICY "read_only_auth" ON "public"."role_permissions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c675$;
  END IF;
END $p675$;
DO $p676$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'role_permissions' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c676$DROP POLICY IF EXISTS "service_full" ON "public"."role_permissions"$c676$;
    EXECUTE $c676$CREATE POLICY "service_full" ON "public"."role_permissions" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c676$;
  END IF;
END $p676$;
DO $p677$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sales_opportunities' AND policyname = 'sales_opportunities_owner_or_admin_mfa_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(((company_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = sales_opportunities.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid)))))) OR ((company_id IS NULL) AND ((identified_by = ( SELECT auth.uid() AS uid)) OR (assigned_to = ( SELECT auth.uid() AS uid)))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c677$DROP POLICY IF EXISTS "sales_opportunities_owner_or_admin_mfa_select" ON "public"."sales_opportunities"$c677$;
    EXECUTE $c677$CREATE POLICY "sales_opportunities_owner_or_admin_mfa_select" ON "public"."sales_opportunities" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((((company_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = sales_opportunities.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid)))))) OR ((company_id IS NULL) AND ((identified_by = ( SELECT auth.uid() AS uid)) OR (assigned_to = ( SELECT auth.uid() AS uid)))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c677$;
  END IF;
END $p677$;
DO $p678$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sales_playbooks' AND policyname = 'playbooks_delete_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c678$DROP POLICY IF EXISTS "playbooks_delete_own" ON "public"."sales_playbooks"$c678$;
    EXECUTE $c678$CREATE POLICY "playbooks_delete_own" ON "public"."sales_playbooks" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c678$;
  END IF;
END $p678$;
DO $p679$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sales_playbooks' AND policyname = 'playbooks_insert_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c679$DROP POLICY IF EXISTS "playbooks_insert_own" ON "public"."sales_playbooks"$c679$;
    EXECUTE $c679$CREATE POLICY "playbooks_insert_own" ON "public"."sales_playbooks" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c679$;
  END IF;
END $p679$;
DO $p680$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sales_playbooks' AND policyname = 'playbooks_select_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c680$DROP POLICY IF EXISTS "playbooks_select_own" ON "public"."sales_playbooks"$c680$;
    EXECUTE $c680$CREATE POLICY "playbooks_select_own" ON "public"."sales_playbooks" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c680$;
  END IF;
END $p680$;
DO $p681$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sales_playbooks' AND policyname = 'playbooks_update_own'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c681$DROP POLICY IF EXISTS "playbooks_update_own" ON "public"."sales_playbooks"$c681$;
    EXECUTE $c681$CREATE POLICY "playbooks_update_own" ON "public"."sales_playbooks" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c681$;
  END IF;
END $p681$;
DO $p682$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sales_tasks' AND policyname = 'sales_tasks_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c682$DROP POLICY IF EXISTS "sales_tasks_all" ON "public"."sales_tasks"$c682$;
    EXECUTE $c682$CREATE POLICY "sales_tasks_all" ON "public"."sales_tasks" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c682$;
  END IF;
END $p682$;
DO $p683$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'score_history' AND policyname = 'Users can delete their own score history'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c683$DROP POLICY IF EXISTS "Users can delete their own score history" ON "public"."score_history"$c683$;
    EXECUTE $c683$CREATE POLICY "Users can delete their own score history" ON "public"."score_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c683$;
  END IF;
END $p683$;
DO $p684$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'score_history' AND policyname = 'Users can insert their own score history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c684$DROP POLICY IF EXISTS "Users can insert their own score history" ON "public"."score_history"$c684$;
    EXECUTE $c684$CREATE POLICY "Users can insert their own score history" ON "public"."score_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c684$;
  END IF;
END $p684$;
DO $p685$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'score_history' AND policyname = 'Users can update their own score_history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c685$DROP POLICY IF EXISTS "Users can update their own score_history" ON "public"."score_history"$c685$;
    EXECUTE $c685$CREATE POLICY "Users can update their own score_history" ON "public"."score_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c685$;
  END IF;
END $p685$;
DO $p686$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'score_history' AND policyname = 'Users can view their own score history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c686$DROP POLICY IF EXISTS "Users can view their own score history" ON "public"."score_history"$c686$;
    EXECUTE $c686$CREATE POLICY "Users can view their own score history" ON "public"."score_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c686$;
  END IF;
END $p686$;
DO $p687$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sdr_alert_history' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c687$DROP POLICY IF EXISTS "read_only_auth" ON "public"."sdr_alert_history"$c687$;
    EXECUTE $c687$CREATE POLICY "read_only_auth" ON "public"."sdr_alert_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c687$;
  END IF;
END $p687$;
DO $p688$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sdr_alert_history' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c688$DROP POLICY IF EXISTS "service_full" ON "public"."sdr_alert_history"$c688$;
    EXECUTE $c688$CREATE POLICY "service_full" ON "public"."sdr_alert_history" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c688$;
  END IF;
END $p688$;
DO $p689$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sdr_closer_assignments' AND policyname = 'read_only_auth'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c689$DROP POLICY IF EXISTS "read_only_auth" ON "public"."sdr_closer_assignments"$c689$;
    EXECUTE $c689$CREATE POLICY "read_only_auth" ON "public"."sdr_closer_assignments" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c689$;
  END IF;
END $p689$;
DO $p690$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sdr_closer_assignments' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c690$DROP POLICY IF EXISTS "service_full" ON "public"."sdr_closer_assignments"$c690$;
    EXECUTE $c690$CREATE POLICY "service_full" ON "public"."sdr_closer_assignments" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c690$;
  END IF;
END $p690$;
DO $p691$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'search_products_cache' AND policyname = 'Users delete own products cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c691$DROP POLICY IF EXISTS "Users delete own products cache" ON "public"."search_products_cache"$c691$;
    EXECUTE $c691$CREATE POLICY "Users delete own products cache" ON "public"."search_products_cache" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c691$;
  END IF;
END $p691$;
DO $p692$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'search_products_cache' AND policyname = 'Users insert own products cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c692$DROP POLICY IF EXISTS "Users insert own products cache" ON "public"."search_products_cache"$c692$;
    EXECUTE $c692$CREATE POLICY "Users insert own products cache" ON "public"."search_products_cache" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c692$;
  END IF;
END $p692$;
DO $p693$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'search_products_cache' AND policyname = 'Users update own products cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c693$DROP POLICY IF EXISTS "Users update own products cache" ON "public"."search_products_cache"$c693$;
    EXECUTE $c693$CREATE POLICY "Users update own products cache" ON "public"."search_products_cache" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c693$;
  END IF;
END $p693$;
DO $p694$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'search_products_cache' AND policyname = 'Users view own products cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c694$DROP POLICY IF EXISTS "Users view own products cache" ON "public"."search_products_cache"$c694$;
    EXECUTE $c694$CREATE POLICY "Users view own products cache" ON "public"."search_products_cache" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c694$;
  END IF;
END $p694$;
DO $p695$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'secret_rotation_log' AND policyname = 'secret_rotation_admin_mfa_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))' AND coalesce(with_check, '') = '(( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text))') THEN
    EXECUTE $c695$DROP POLICY IF EXISTS "secret_rotation_admin_mfa_all" ON "public"."secret_rotation_log"$c695$;
    EXECUTE $c695$CREATE POLICY "secret_rotation_admin_mfa_all" ON "public"."secret_rotation_log" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))) WITH CHECK ((( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))$c695$;
  END IF;
END $p695$;
DO $p696$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'semantic_search_cache' AND policyname = 'Users delete own search cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c696$DROP POLICY IF EXISTS "Users delete own search cache" ON "public"."semantic_search_cache"$c696$;
    EXECUTE $c696$CREATE POLICY "Users delete own search cache" ON "public"."semantic_search_cache" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c696$;
  END IF;
END $p696$;
DO $p697$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'semantic_search_cache' AND policyname = 'Users insert own search cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c697$DROP POLICY IF EXISTS "Users insert own search cache" ON "public"."semantic_search_cache"$c697$;
    EXECUTE $c697$CREATE POLICY "Users insert own search cache" ON "public"."semantic_search_cache" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c697$;
  END IF;
END $p697$;
DO $p698$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'semantic_search_cache' AND policyname = 'Users update own search cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c698$DROP POLICY IF EXISTS "Users update own search cache" ON "public"."semantic_search_cache"$c698$;
    EXECUTE $c698$CREATE POLICY "Users update own search cache" ON "public"."semantic_search_cache" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c698$;
  END IF;
END $p698$;
DO $p699$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'semantic_search_cache' AND policyname = 'Users view own search cache'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c699$DROP POLICY IF EXISTS "Users view own search cache" ON "public"."semantic_search_cache"$c699$;
    EXECUTE $c699$CREATE POLICY "Users view own search cache" ON "public"."semantic_search_cache" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c699$;
  END IF;
END $p699$;
DO $p700$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sequence_events' AND policyname = 'Service role full access seq events'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((( SELECT auth.jwt() AS jwt) ->> ''role''::text) = ''service_role''::text)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c700$DROP POLICY IF EXISTS "Service role full access seq events" ON "public"."sequence_events"$c700$;
    EXECUTE $c700$CREATE POLICY "Service role full access seq events" ON "public"."sequence_events" AS PERMISSIVE FOR ALL TO "authenticated" USING (((( SELECT auth.jwt() AS jwt) ->> 'role'::text) = 'service_role'::text))$c700$;
  END IF;
END $p700$;
DO $p701$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sequence_events' AND policyname = 'Users insert own sequence events'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c701$DROP POLICY IF EXISTS "Users insert own sequence events" ON "public"."sequence_events"$c701$;
    EXECUTE $c701$CREATE POLICY "Users insert own sequence events" ON "public"."sequence_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c701$;
  END IF;
END $p701$;
DO $p702$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sequence_events' AND policyname = 'Users view own sequence events'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c702$DROP POLICY IF EXISTS "Users view own sequence events" ON "public"."sequence_events"$c702$;
    EXECUTE $c702$CREATE POLICY "Users view own sequence events" ON "public"."sequence_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c702$;
  END IF;
END $p702$;
DO $p703$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sequence_send_log' AND policyname = 'Service role full access seq send log'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((( SELECT auth.jwt() AS jwt) ->> ''role''::text) = ''service_role''::text)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c703$DROP POLICY IF EXISTS "Service role full access seq send log" ON "public"."sequence_send_log"$c703$;
    EXECUTE $c703$CREATE POLICY "Service role full access seq send log" ON "public"."sequence_send_log" AS PERMISSIVE FOR ALL TO "authenticated" USING (((( SELECT auth.jwt() AS jwt) ->> 'role'::text) = 'service_role'::text))$c703$;
  END IF;
END $p703$;
DO $p704$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sequence_send_log' AND policyname = 'Users view own sequence send log'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c704$DROP POLICY IF EXISTS "Users view own sequence send log" ON "public"."sequence_send_log"$c704$;
    EXECUTE $c704$CREATE POLICY "Users view own sequence send log" ON "public"."sequence_send_log" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c704$;
  END IF;
END $p704$;
DO $p705$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'smart_notifications' AND policyname = 'self delete notif'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c705$DROP POLICY IF EXISTS "self delete notif" ON "public"."smart_notifications"$c705$;
    EXECUTE $c705$CREATE POLICY "self delete notif" ON "public"."smart_notifications" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c705$;
  END IF;
END $p705$;
DO $p706$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'smart_notifications' AND policyname = 'self insert notif'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c706$DROP POLICY IF EXISTS "self insert notif" ON "public"."smart_notifications"$c706$;
    EXECUTE $c706$CREATE POLICY "self insert notif" ON "public"."smart_notifications" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c706$;
  END IF;
END $p706$;
DO $p707$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'smart_notifications' AND policyname = 'self read notif'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c707$DROP POLICY IF EXISTS "self read notif" ON "public"."smart_notifications"$c707$;
    EXECUTE $c707$CREATE POLICY "self read notif" ON "public"."smart_notifications" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c707$;
  END IF;
END $p707$;
DO $p708$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'smart_notifications' AND policyname = 'self update notif'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c708$DROP POLICY IF EXISTS "self update notif" ON "public"."smart_notifications"$c708$;
    EXECUTE $c708$CREATE POLICY "self update notif" ON "public"."smart_notifications" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c708$;
  END IF;
END $p708$;
DO $p709$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sms_campaign_recipients' AND policyname = 'Delete recipients of own SMS campaigns'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c709$DROP POLICY IF EXISTS "Delete recipients of own SMS campaigns" ON "public"."sms_campaign_recipients"$c709$;
    EXECUTE $c709$CREATE POLICY "Delete recipients of own SMS campaigns" ON "public"."sms_campaign_recipients" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c709$;
  END IF;
END $p709$;
DO $p710$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sms_campaign_recipients' AND policyname = 'Insert recipients of own SMS campaigns'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))') THEN
    EXECUTE $c710$DROP POLICY IF EXISTS "Insert recipients of own SMS campaigns" ON "public"."sms_campaign_recipients"$c710$;
    EXECUTE $c710$CREATE POLICY "Insert recipients of own SMS campaigns" ON "public"."sms_campaign_recipients" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c710$;
  END IF;
END $p710$;
DO $p711$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sms_campaign_recipients' AND policyname = 'Update recipients of own SMS campaigns'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c711$DROP POLICY IF EXISTS "Update recipients of own SMS campaigns" ON "public"."sms_campaign_recipients"$c711$;
    EXECUTE $c711$CREATE POLICY "Update recipients of own SMS campaigns" ON "public"."sms_campaign_recipients" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c711$;
  END IF;
END $p711$;
DO $p712$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sms_campaign_recipients' AND policyname = 'View recipients of own SMS campaigns'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c712$DROP POLICY IF EXISTS "View recipients of own SMS campaigns" ON "public"."sms_campaign_recipients"$c712$;
    EXECUTE $c712$CREATE POLICY "View recipients of own SMS campaigns" ON "public"."sms_campaign_recipients" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM sms_campaigns c
  WHERE ((c.id = sms_campaign_recipients.campaign_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))))$c712$;
  END IF;
END $p712$;
DO $p713$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sms_campaigns' AND policyname = 'Users manage own SMS campaigns'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c713$DROP POLICY IF EXISTS "Users manage own SMS campaigns" ON "public"."sms_campaigns"$c713$;
    EXECUTE $c713$CREATE POLICY "Users manage own SMS campaigns" ON "public"."sms_campaigns" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c713$;
  END IF;
END $p713$;
DO $p714$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sms_opt_outs' AND policyname = 'Users manage own SMS opt-outs'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c714$DROP POLICY IF EXISTS "Users manage own SMS opt-outs" ON "public"."sms_opt_outs"$c714$;
    EXECUTE $c714$CREATE POLICY "Users manage own SMS opt-outs" ON "public"."sms_opt_outs" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c714$;
  END IF;
END $p714$;
DO $p715$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sms_templates' AND policyname = 'Users manage own SMS templates'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c715$DROP POLICY IF EXISTS "Users manage own SMS templates" ON "public"."sms_templates"$c715$;
    EXECUTE $c715$CREATE POLICY "Users manage own SMS templates" ON "public"."sms_templates" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c715$;
  END IF;
END $p715$;
DO $p716$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can delete their own social behavior analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c716$DROP POLICY IF EXISTS "Users can delete their own social behavior analysis" ON "public"."social_behavior_analysis"$c716$;
    EXECUTE $c716$CREATE POLICY "Users can delete their own social behavior analysis" ON "public"."social_behavior_analysis" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c716$;
  END IF;
END $p716$;
DO $p717$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can insert their own social behavior analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c717$DROP POLICY IF EXISTS "Users can insert their own social behavior analysis" ON "public"."social_behavior_analysis"$c717$;
    EXECUTE $c717$CREATE POLICY "Users can insert their own social behavior analysis" ON "public"."social_behavior_analysis" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c717$;
  END IF;
END $p717$;
DO $p718$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can update their own social behavior analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c718$DROP POLICY IF EXISTS "Users can update their own social behavior analysis" ON "public"."social_behavior_analysis"$c718$;
    EXECUTE $c718$CREATE POLICY "Users can update their own social behavior analysis" ON "public"."social_behavior_analysis" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c718$;
  END IF;
END $p718$;
DO $p719$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can view their own social behavior analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c719$DROP POLICY IF EXISTS "Users can view their own social behavior analysis" ON "public"."social_behavior_analysis"$c719$;
    EXECUTE $c719$CREATE POLICY "Users can view their own social behavior analysis" ON "public"."social_behavior_analysis" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c719$;
  END IF;
END $p719$;
DO $p720$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_consent_audit' AND policyname = 'Users can insert consent logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c720$DROP POLICY IF EXISTS "Users can insert consent logs" ON "public"."social_consent_audit"$c720$;
    EXECUTE $c720$CREATE POLICY "Users can insert consent logs" ON "public"."social_consent_audit" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c720$;
  END IF;
END $p720$;
DO $p721$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_consent_audit' AND policyname = 'Users can view their own consent logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c721$DROP POLICY IF EXISTS "Users can view their own consent logs" ON "public"."social_consent_audit"$c721$;
    EXECUTE $c721$CREATE POLICY "Users can view their own consent logs" ON "public"."social_consent_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c721$;
  END IF;
END $p721$;
DO $p722$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_life_events' AND policyname = 'Users can delete their own social life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c722$DROP POLICY IF EXISTS "Users can delete their own social life events" ON "public"."social_life_events"$c722$;
    EXECUTE $c722$CREATE POLICY "Users can delete their own social life events" ON "public"."social_life_events" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c722$;
  END IF;
END $p722$;
DO $p723$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_life_events' AND policyname = 'Users can insert their own social life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c723$DROP POLICY IF EXISTS "Users can insert their own social life events" ON "public"."social_life_events"$c723$;
    EXECUTE $c723$CREATE POLICY "Users can insert their own social life events" ON "public"."social_life_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c723$;
  END IF;
END $p723$;
DO $p724$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_life_events' AND policyname = 'Users can update their own social life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c724$DROP POLICY IF EXISTS "Users can update their own social life events" ON "public"."social_life_events"$c724$;
    EXECUTE $c724$CREATE POLICY "Users can update their own social life events" ON "public"."social_life_events" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c724$;
  END IF;
END $p724$;
DO $p725$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_life_events' AND policyname = 'Users can view their own social life events'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c725$DROP POLICY IF EXISTS "Users can view their own social life events" ON "public"."social_life_events"$c725$;
    EXECUTE $c725$CREATE POLICY "Users can view their own social life events" ON "public"."social_life_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c725$;
  END IF;
END $p725$;
DO $p726$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_profiles' AND policyname = 'Users can delete their own social profiles'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c726$DROP POLICY IF EXISTS "Users can delete their own social profiles" ON "public"."social_profiles"$c726$;
    EXECUTE $c726$CREATE POLICY "Users can delete their own social profiles" ON "public"."social_profiles" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c726$;
  END IF;
END $p726$;
DO $p727$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_profiles' AND policyname = 'Users can insert their own social profiles'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c727$DROP POLICY IF EXISTS "Users can insert their own social profiles" ON "public"."social_profiles"$c727$;
    EXECUTE $c727$CREATE POLICY "Users can insert their own social profiles" ON "public"."social_profiles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c727$;
  END IF;
END $p727$;
DO $p728$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_profiles' AND policyname = 'Users can update their own social profiles'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c728$DROP POLICY IF EXISTS "Users can update their own social profiles" ON "public"."social_profiles"$c728$;
    EXECUTE $c728$CREATE POLICY "Users can update their own social profiles" ON "public"."social_profiles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c728$;
  END IF;
END $p728$;
DO $p729$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_profiles' AND policyname = 'Users can view their own social profiles'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c729$DROP POLICY IF EXISTS "Users can view their own social profiles" ON "public"."social_profiles"$c729$;
    EXECUTE $c729$CREATE POLICY "Users can view their own social profiles" ON "public"."social_profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c729$;
  END IF;
END $p729$;
DO $p730$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can delete their own scraping schedule'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c730$DROP POLICY IF EXISTS "Users can delete their own scraping schedule" ON "public"."social_scraping_schedule"$c730$;
    EXECUTE $c730$CREATE POLICY "Users can delete their own scraping schedule" ON "public"."social_scraping_schedule" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c730$;
  END IF;
END $p730$;
DO $p731$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can insert their own scraping schedule'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c731$DROP POLICY IF EXISTS "Users can insert their own scraping schedule" ON "public"."social_scraping_schedule"$c731$;
    EXECUTE $c731$CREATE POLICY "Users can insert their own scraping schedule" ON "public"."social_scraping_schedule" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c731$;
  END IF;
END $p731$;
DO $p732$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can update their own scraping schedule'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c732$DROP POLICY IF EXISTS "Users can update their own scraping schedule" ON "public"."social_scraping_schedule"$c732$;
    EXECUTE $c732$CREATE POLICY "Users can update their own scraping schedule" ON "public"."social_scraping_schedule" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c732$;
  END IF;
END $p732$;
DO $p733$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can view their own scraping schedule'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c733$DROP POLICY IF EXISTS "Users can view their own scraping schedule" ON "public"."social_scraping_schedule"$c733$;
    EXECUTE $c733$CREATE POLICY "Users can view their own scraping schedule" ON "public"."social_scraping_schedule" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c733$;
  END IF;
END $p733$;
DO $p734$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can create their own stakeholder alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c734$DROP POLICY IF EXISTS "Users can create their own stakeholder alerts" ON "public"."stakeholder_alerts"$c734$;
    EXECUTE $c734$CREATE POLICY "Users can create their own stakeholder alerts" ON "public"."stakeholder_alerts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c734$;
  END IF;
END $p734$;
DO $p735$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can delete their own stakeholder alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c735$DROP POLICY IF EXISTS "Users can delete their own stakeholder alerts" ON "public"."stakeholder_alerts"$c735$;
    EXECUTE $c735$CREATE POLICY "Users can delete their own stakeholder alerts" ON "public"."stakeholder_alerts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c735$;
  END IF;
END $p735$;
DO $p736$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can update their own stakeholder alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c736$DROP POLICY IF EXISTS "Users can update their own stakeholder alerts" ON "public"."stakeholder_alerts"$c736$;
    EXECUTE $c736$CREATE POLICY "Users can update their own stakeholder alerts" ON "public"."stakeholder_alerts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c736$;
  END IF;
END $p736$;
DO $p737$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can view their own stakeholder alerts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c737$DROP POLICY IF EXISTS "Users can view their own stakeholder alerts" ON "public"."stakeholder_alerts"$c737$;
    EXECUTE $c737$CREATE POLICY "Users can view their own stakeholder alerts" ON "public"."stakeholder_alerts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c737$;
  END IF;
END $p737$;
DO $p738$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'suggested_rapport_intel' AND policyname = 'System/Users can insert suggested rapport'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(EXISTS ( SELECT 1
   FROM contacts
  WHERE (contacts.id = suggested_rapport_intel.contact_id)))') THEN
    EXECUTE $c738$DROP POLICY IF EXISTS "System/Users can insert suggested rapport" ON "public"."suggested_rapport_intel"$c738$;
    EXECUTE $c738$CREATE POLICY "System/Users can insert suggested rapport" ON "public"."suggested_rapport_intel" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM contacts
  WHERE (contacts.id = suggested_rapport_intel.contact_id))))$c738$;
  END IF;
END $p738$;
DO $p739$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'suggested_rapport_intel' AND policyname = 'Users can manage their suggested rapport'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c739$DROP POLICY IF EXISTS "Users can manage their suggested rapport" ON "public"."suggested_rapport_intel"$c739$;
    EXECUTE $c739$CREATE POLICY "Users can manage their suggested rapport" ON "public"."suggested_rapport_intel" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c739$;
  END IF;
END $p739$;
DO $p740$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'suggested_rapport_intel' AND policyname = 'Users can update status of suggested rapport'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts
  WHERE (contacts.id = suggested_rapport_intel.contact_id)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c740$DROP POLICY IF EXISTS "Users can update status of suggested rapport" ON "public"."suggested_rapport_intel"$c740$;
    EXECUTE $c740$CREATE POLICY "Users can update status of suggested rapport" ON "public"."suggested_rapport_intel" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts
  WHERE (contacts.id = suggested_rapport_intel.contact_id))))$c740$;
  END IF;
END $p740$;
DO $p741$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'suggested_rapport_intel' AND policyname = 'Users can view suggested rapport for their contacts'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM contacts
  WHERE (contacts.id = suggested_rapport_intel.contact_id)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c741$DROP POLICY IF EXISTS "Users can view suggested rapport for their contacts" ON "public"."suggested_rapport_intel"$c741$;
    EXECUTE $c741$CREATE POLICY "Users can view suggested rapport for their contacts" ON "public"."suggested_rapport_intel" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM contacts
  WHERE (contacts.id = suggested_rapport_intel.contact_id))))$c741$;
  END IF;
END $p741$;
DO $p742$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'supplier_evaluations' AND policyname = 'supplier_evaluations_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_evaluations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_evaluations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c742$DROP POLICY IF EXISTS "supplier_evaluations_owner_or_admin_mfa" ON "public"."supplier_evaluations"$c742$;
    EXECUTE $c742$CREATE POLICY "supplier_evaluations_owner_or_admin_mfa" ON "public"."supplier_evaluations" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_evaluations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_evaluations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c742$;
  END IF;
END $p742$;
DO $p743$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'supplier_homologations' AND policyname = 'supplier_homologations_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_homologations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_homologations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c743$DROP POLICY IF EXISTS "supplier_homologations_owner_or_admin_mfa" ON "public"."supplier_homologations"$c743$;
    EXECUTE $c743$CREATE POLICY "supplier_homologations_owner_or_admin_mfa" ON "public"."supplier_homologations" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_homologations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_homologations.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c743$;
  END IF;
END $p743$;
DO $p744$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'supplier_qualification_config' AND policyname = 'supplier_qualification_config_admin_write'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role)' AND coalesce(with_check, '') = '( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role)') THEN
    EXECUTE $c744$DROP POLICY IF EXISTS "supplier_qualification_config_admin_write" ON "public"."supplier_qualification_config"$c744$;
    EXECUTE $c744$CREATE POLICY "supplier_qualification_config_admin_write" ON "public"."supplier_qualification_config" AS PERMISSIVE FOR ALL TO "authenticated" USING (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role)) WITH CHECK (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role))$c744$;
  END IF;
END $p744$;
DO $p745$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'supplier_qualification_config' AND policyname = 'supplier_qualification_config_authenticated_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c745$DROP POLICY IF EXISTS "supplier_qualification_config_authenticated_read" ON "public"."supplier_qualification_config"$c745$;
    EXECUTE $c745$CREATE POLICY "supplier_qualification_config_authenticated_read" ON "public"."supplier_qualification_config" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c745$;
  END IF;
END $p745$;
DO $p746$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'supplier_score_history' AND policyname = 'supplier_score_history_owner_or_admin_mfa_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_score_history.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c746$DROP POLICY IF EXISTS "supplier_score_history_owner_or_admin_mfa_insert" ON "public"."supplier_score_history"$c746$;
    EXECUTE $c746$CREATE POLICY "supplier_score_history_owner_or_admin_mfa_insert" ON "public"."supplier_score_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_score_history.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c746$;
  END IF;
END $p746$;
DO $p747$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'supplier_score_history' AND policyname = 'supplier_score_history_owner_or_admin_mfa_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_score_history.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c747$DROP POLICY IF EXISTS "supplier_score_history_owner_or_admin_mfa_select" ON "public"."supplier_score_history"$c747$;
    EXECUTE $c747$CREATE POLICY "supplier_score_history_owner_or_admin_mfa_select" ON "public"."supplier_score_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_score_history.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c747$;
  END IF;
END $p747$;
DO $p748$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'supplier_scores' AND policyname = 'supplier_scores_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_scores.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_scores.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c748$DROP POLICY IF EXISTS "supplier_scores_owner_or_admin_mfa" ON "public"."supplier_scores"$c748$;
    EXECUTE $c748$CREATE POLICY "supplier_scores_owner_or_admin_mfa" ON "public"."supplier_scores" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_scores.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM (suppliers s
     JOIN companies c ON ((c.id = s.company_id)))
  WHERE ((s.id = supplier_scores.supplier_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c748$;
  END IF;
END $p748$;
DO $p749$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'suppliers' AND policyname = 'suppliers_owner_or_admin_mfa'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = suppliers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))' AND coalesce(with_check, '') = '((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = suppliers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), ''admin''::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> ''aal''::text)) = ''aal2''::text)))') THEN
    EXECUTE $c749$DROP POLICY IF EXISTS "suppliers_owner_or_admin_mfa" ON "public"."suppliers"$c749$;
    EXECUTE $c749$CREATE POLICY "suppliers_owner_or_admin_mfa" ON "public"."suppliers" AS PERMISSIVE FOR ALL TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = suppliers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = suppliers.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))$c749$;
  END IF;
END $p749$;
DO $p750$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'support_tickets' AND policyname = 'Users manage own tickets'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c750$DROP POLICY IF EXISTS "Users manage own tickets" ON "public"."support_tickets"$c750$;
    EXECUTE $c750$CREATE POLICY "Users manage own tickets" ON "public"."support_tickets" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c750$;
  END IF;
END $p750$;
DO $p751$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sync_log' AND policyname = 'sync_log_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c751$DROP POLICY IF EXISTS "sync_log_insert" ON "public"."sync_log"$c751$;
    EXECUTE $c751$CREATE POLICY "sync_log_insert" ON "public"."sync_log" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c751$;
  END IF;
END $p751$;
DO $p752$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'sync_log' AND policyname = 'sync_log_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c752$DROP POLICY IF EXISTS "sync_log_select" ON "public"."sync_log"$c752$;
    EXECUTE $c752$CREATE POLICY "sync_log_select" ON "public"."sync_log" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL))$c752$;
  END IF;
END $p752$;
DO $p753$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'tasks' AND policyname = 'tasks_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c753$DROP POLICY IF EXISTS "tasks_delete" ON "public"."tasks"$c753$;
    EXECUTE $c753$CREATE POLICY "tasks_delete" ON "public"."tasks" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c753$;
  END IF;
END $p753$;
DO $p754$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'tasks' AND policyname = 'tasks_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c754$DROP POLICY IF EXISTS "tasks_insert" ON "public"."tasks"$c754$;
    EXECUTE $c754$CREATE POLICY "tasks_insert" ON "public"."tasks" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c754$;
  END IF;
END $p754$;
DO $p755$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'tasks' AND policyname = 'tasks_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c755$DROP POLICY IF EXISTS "tasks_select" ON "public"."tasks"$c755$;
    EXECUTE $c755$CREATE POLICY "tasks_select" ON "public"."tasks" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c755$;
  END IF;
END $p755$;
DO $p756$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'tasks' AND policyname = 'tasks_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c756$DROP POLICY IF EXISTS "tasks_update" ON "public"."tasks"$c756$;
    EXECUTE $c756$CREATE POLICY "tasks_update" ON "public"."tasks" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c756$;
  END IF;
END $p756$;
DO $p757$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'ticket_comments' AND policyname = 'Users manage own ticket comments'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c757$DROP POLICY IF EXISTS "Users manage own ticket comments" ON "public"."ticket_comments"$c757$;
    EXECUTE $c757$CREATE POLICY "Users manage own ticket comments" ON "public"."ticket_comments" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c757$;
  END IF;
END $p757$;
DO $p758$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can create their own AB tests'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c758$DROP POLICY IF EXISTS "Users can create their own AB tests" ON "public"."trigger_ab_tests"$c758$;
    EXECUTE $c758$CREATE POLICY "Users can create their own AB tests" ON "public"."trigger_ab_tests" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c758$;
  END IF;
END $p758$;
DO $p759$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can delete their own AB tests'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c759$DROP POLICY IF EXISTS "Users can delete their own AB tests" ON "public"."trigger_ab_tests"$c759$;
    EXECUTE $c759$CREATE POLICY "Users can delete their own AB tests" ON "public"."trigger_ab_tests" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c759$;
  END IF;
END $p759$;
DO $p760$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can update their own AB tests'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c760$DROP POLICY IF EXISTS "Users can update their own AB tests" ON "public"."trigger_ab_tests"$c760$;
    EXECUTE $c760$CREATE POLICY "Users can update their own AB tests" ON "public"."trigger_ab_tests" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c760$;
  END IF;
END $p760$;
DO $p761$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can view their own AB tests'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c761$DROP POLICY IF EXISTS "Users can view their own AB tests" ON "public"."trigger_ab_tests"$c761$;
    EXECUTE $c761$CREATE POLICY "Users can view their own AB tests" ON "public"."trigger_ab_tests" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c761$;
  END IF;
END $p761$;
DO $p762$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_bundles' AND policyname = 'Users can create their own bundles'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '((auth.uid() = user_id) AND (COALESCE(is_system_bundle, false) = false))') THEN
    EXECUTE $c762$DROP POLICY IF EXISTS "Users can create their own bundles" ON "public"."trigger_bundles"$c762$;
    EXECUTE $c762$CREATE POLICY "Users can create their own bundles" ON "public"."trigger_bundles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((auth.uid() = user_id) AND (COALESCE(is_system_bundle, false) = false)))$c762$;
  END IF;
END $p762$;
DO $p763$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_bundles' AND policyname = 'Users can delete their own bundles'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((auth.uid() = user_id) AND (is_system_bundle = false))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c763$DROP POLICY IF EXISTS "Users can delete their own bundles" ON "public"."trigger_bundles"$c763$;
    EXECUTE $c763$CREATE POLICY "Users can delete their own bundles" ON "public"."trigger_bundles" AS PERMISSIVE FOR DELETE TO "authenticated" USING (((auth.uid() = user_id) AND (is_system_bundle = false)))$c763$;
  END IF;
END $p763$;
DO $p764$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_bundles' AND policyname = 'Users can update their own bundles'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((auth.uid() = user_id) AND (is_system_bundle = false))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c764$DROP POLICY IF EXISTS "Users can update their own bundles" ON "public"."trigger_bundles"$c764$;
    EXECUTE $c764$CREATE POLICY "Users can update their own bundles" ON "public"."trigger_bundles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (((auth.uid() = user_id) AND (is_system_bundle = false)))$c764$;
  END IF;
END $p764$;
DO $p765$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_bundles' AND policyname = 'Users can view their own bundles'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '((auth.uid() = user_id) OR (is_system_bundle = true))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c765$DROP POLICY IF EXISTS "Users can view their own bundles" ON "public"."trigger_bundles"$c765$;
    EXECUTE $c765$CREATE POLICY "Users can view their own bundles" ON "public"."trigger_bundles" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((auth.uid() = user_id) OR (is_system_bundle = true)))$c765$;
  END IF;
END $p765$;
DO $p766$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can create their own channel effectiveness'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c766$DROP POLICY IF EXISTS "Users can create their own channel effectiveness" ON "public"."trigger_channel_effectiveness"$c766$;
    EXECUTE $c766$CREATE POLICY "Users can create their own channel effectiveness" ON "public"."trigger_channel_effectiveness" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c766$;
  END IF;
END $p766$;
DO $p767$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can delete their own channel effectiveness'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c767$DROP POLICY IF EXISTS "Users can delete their own channel effectiveness" ON "public"."trigger_channel_effectiveness"$c767$;
    EXECUTE $c767$CREATE POLICY "Users can delete their own channel effectiveness" ON "public"."trigger_channel_effectiveness" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c767$;
  END IF;
END $p767$;
DO $p768$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can update their own channel effectiveness'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c768$DROP POLICY IF EXISTS "Users can update their own channel effectiveness" ON "public"."trigger_channel_effectiveness"$c768$;
    EXECUTE $c768$CREATE POLICY "Users can update their own channel effectiveness" ON "public"."trigger_channel_effectiveness" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c768$;
  END IF;
END $p768$;
DO $p769$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can view their own channel effectiveness'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c769$DROP POLICY IF EXISTS "Users can view their own channel effectiveness" ON "public"."trigger_channel_effectiveness"$c769$;
    EXECUTE $c769$CREATE POLICY "Users can view their own channel effectiveness" ON "public"."trigger_channel_effectiveness" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c769$;
  END IF;
END $p769$;
DO $p770$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can create their own intensity history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c770$DROP POLICY IF EXISTS "Users can create their own intensity history" ON "public"."trigger_intensity_history"$c770$;
    EXECUTE $c770$CREATE POLICY "Users can create their own intensity history" ON "public"."trigger_intensity_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c770$;
  END IF;
END $p770$;
DO $p771$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can delete their own intensity history'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c771$DROP POLICY IF EXISTS "Users can delete their own intensity history" ON "public"."trigger_intensity_history"$c771$;
    EXECUTE $c771$CREATE POLICY "Users can delete their own intensity history" ON "public"."trigger_intensity_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c771$;
  END IF;
END $p771$;
DO $p772$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can update their own intensity history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c772$DROP POLICY IF EXISTS "Users can update their own intensity history" ON "public"."trigger_intensity_history"$c772$;
    EXECUTE $c772$CREATE POLICY "Users can update their own intensity history" ON "public"."trigger_intensity_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c772$;
  END IF;
END $p772$;
DO $p773$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can view their own intensity history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c773$DROP POLICY IF EXISTS "Users can view their own intensity history" ON "public"."trigger_intensity_history"$c773$;
    EXECUTE $c773$CREATE POLICY "Users can view their own intensity history" ON "public"."trigger_intensity_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c773$;
  END IF;
END $p773$;
DO $p774$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_usage_history' AND policyname = 'Users can delete their own trigger usage history'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c774$DROP POLICY IF EXISTS "Users can delete their own trigger usage history" ON "public"."trigger_usage_history"$c774$;
    EXECUTE $c774$CREATE POLICY "Users can delete their own trigger usage history" ON "public"."trigger_usage_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c774$;
  END IF;
END $p774$;
DO $p775$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_usage_history' AND policyname = 'Users can insert their own trigger usage history'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c775$DROP POLICY IF EXISTS "Users can insert their own trigger usage history" ON "public"."trigger_usage_history"$c775$;
    EXECUTE $c775$CREATE POLICY "Users can insert their own trigger usage history" ON "public"."trigger_usage_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c775$;
  END IF;
END $p775$;
DO $p776$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_usage_history' AND policyname = 'Users can update their own trigger usage history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c776$DROP POLICY IF EXISTS "Users can update their own trigger usage history" ON "public"."trigger_usage_history"$c776$;
    EXECUTE $c776$CREATE POLICY "Users can update their own trigger usage history" ON "public"."trigger_usage_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c776$;
  END IF;
END $p776$;
DO $p777$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'trigger_usage_history' AND policyname = 'Users can view their own trigger usage history'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c777$DROP POLICY IF EXISTS "Users can view their own trigger usage history" ON "public"."trigger_usage_history"$c777$;
    EXECUTE $c777$CREATE POLICY "Users can view their own trigger usage history" ON "public"."trigger_usage_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c777$;
  END IF;
END $p777$;
DO $p778$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_badges' AND policyname = 'user_badges_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c778$DROP POLICY IF EXISTS "user_badges_delete" ON "public"."user_badges"$c778$;
    EXECUTE $c778$CREATE POLICY "user_badges_delete" ON "public"."user_badges" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c778$;
  END IF;
END $p778$;
DO $p779$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_badges' AND policyname = 'user_badges_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c779$DROP POLICY IF EXISTS "user_badges_insert" ON "public"."user_badges"$c779$;
    EXECUTE $c779$CREATE POLICY "user_badges_insert" ON "public"."user_badges" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c779$;
  END IF;
END $p779$;
DO $p780$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_badges' AND policyname = 'user_badges_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c780$DROP POLICY IF EXISTS "user_badges_select" ON "public"."user_badges"$c780$;
    EXECUTE $c780$CREATE POLICY "user_badges_select" ON "public"."user_badges" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c780$;
  END IF;
END $p780$;
DO $p781$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_badges' AND policyname = 'user_badges_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c781$DROP POLICY IF EXISTS "user_badges_update" ON "public"."user_badges"$c781$;
    EXECUTE $c781$CREATE POLICY "user_badges_update" ON "public"."user_badges" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c781$;
  END IF;
END $p781$;
DO $p782$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_goals' AND policyname = 'user_goals_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c782$DROP POLICY IF EXISTS "user_goals_delete" ON "public"."user_goals"$c782$;
    EXECUTE $c782$CREATE POLICY "user_goals_delete" ON "public"."user_goals" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c782$;
  END IF;
END $p782$;
DO $p783$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_goals' AND policyname = 'user_goals_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c783$DROP POLICY IF EXISTS "user_goals_insert" ON "public"."user_goals"$c783$;
    EXECUTE $c783$CREATE POLICY "user_goals_insert" ON "public"."user_goals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c783$;
  END IF;
END $p783$;
DO $p784$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_goals' AND policyname = 'user_goals_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c784$DROP POLICY IF EXISTS "user_goals_select" ON "public"."user_goals"$c784$;
    EXECUTE $c784$CREATE POLICY "user_goals_select" ON "public"."user_goals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c784$;
  END IF;
END $p784$;
DO $p785$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_goals' AND policyname = 'user_goals_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c785$DROP POLICY IF EXISTS "user_goals_update" ON "public"."user_goals"$c785$;
    EXECUTE $c785$CREATE POLICY "user_goals_update" ON "public"."user_goals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c785$;
  END IF;
END $p785$;
DO $p786$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_roles' AND policyname = 'user_roles_service_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c786$DROP POLICY IF EXISTS "user_roles_service_delete" ON "public"."user_roles"$c786$;
    EXECUTE $c786$CREATE POLICY "user_roles_service_delete" ON "public"."user_roles" AS PERMISSIVE FOR DELETE TO "service_role" USING (true)$c786$;
  END IF;
END $p786$;
DO $p787$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_roles' AND policyname = 'user_roles_service_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c787$DROP POLICY IF EXISTS "user_roles_service_insert" ON "public"."user_roles"$c787$;
    EXECUTE $c787$CREATE POLICY "user_roles_service_insert" ON "public"."user_roles" AS PERMISSIVE FOR INSERT TO "service_role" WITH CHECK (true)$c787$;
  END IF;
END $p787$;
DO $p788$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'user_roles' AND policyname = 'user_roles_service_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c788$DROP POLICY IF EXISTS "user_roles_service_update" ON "public"."user_roles"$c788$;
    EXECUTE $c788$CREATE POLICY "user_roles_service_update" ON "public"."user_roles" AS PERMISSIVE FOR UPDATE TO "service_role" USING (true)$c788$;
  END IF;
END $p788$;
DO $p789$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'users' AND policyname = 'service_full'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'service_role'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = 'true') THEN
    EXECUTE $c789$DROP POLICY IF EXISTS "service_full" ON "public"."users"$c789$;
    EXECUTE $c789$CREATE POLICY "service_full" ON "public"."users" AS PERMISSIVE FOR ALL TO "service_role" USING (true) WITH CHECK (true)$c789$;
  END IF;
END $p789$;
DO $p790$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'vak_analysis_history' AND policyname = 'Users can delete their own VAK analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c790$DROP POLICY IF EXISTS "Users can delete their own VAK analysis" ON "public"."vak_analysis_history"$c790$;
    EXECUTE $c790$CREATE POLICY "Users can delete their own VAK analysis" ON "public"."vak_analysis_history" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c790$;
  END IF;
END $p790$;
DO $p791$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'vak_analysis_history' AND policyname = 'Users can insert their own VAK analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c791$DROP POLICY IF EXISTS "Users can insert their own VAK analysis" ON "public"."vak_analysis_history"$c791$;
    EXECUTE $c791$CREATE POLICY "Users can insert their own VAK analysis" ON "public"."vak_analysis_history" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c791$;
  END IF;
END $p791$;
DO $p792$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'vak_analysis_history' AND policyname = 'Users can update their own vak_analysis_history'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c792$DROP POLICY IF EXISTS "Users can update their own vak_analysis_history" ON "public"."vak_analysis_history"$c792$;
    EXECUTE $c792$CREATE POLICY "Users can update their own vak_analysis_history" ON "public"."vak_analysis_history" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c792$;
  END IF;
END $p792$;
DO $p793$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'vak_analysis_history' AND policyname = 'Users can view their own VAK analysis'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c793$DROP POLICY IF EXISTS "Users can view their own VAK analysis" ON "public"."vak_analysis_history"$c793$;
    EXECUTE $c793$CREATE POLICY "Users can view their own VAK analysis" ON "public"."vak_analysis_history" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c793$;
  END IF;
END $p793$;
DO $p794$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'validation_queue' AND policyname = 'users insert own validation queue'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c794$DROP POLICY IF EXISTS "users insert own validation queue" ON "public"."validation_queue"$c794$;
    EXECUTE $c794$CREATE POLICY "users insert own validation queue" ON "public"."validation_queue" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c794$;
  END IF;
END $p794$;
DO $p795$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'validation_queue' AND policyname = 'users update own validation queue'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c795$DROP POLICY IF EXISTS "users update own validation queue" ON "public"."validation_queue"$c795$;
    EXECUTE $c795$CREATE POLICY "users update own validation queue" ON "public"."validation_queue" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c795$;
  END IF;
END $p795$;
DO $p796$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'validation_queue' AND policyname = 'users view own validation queue'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c796$DROP POLICY IF EXISTS "users view own validation queue" ON "public"."validation_queue"$c796$;
    EXECUTE $c796$CREATE POLICY "users view own validation queue" ON "public"."validation_queue" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c796$;
  END IF;
END $p796$;
DO $p797$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'visit_checkins' AND policyname = 'Users manage own visit checkins'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c797$DROP POLICY IF EXISTS "Users manage own visit checkins" ON "public"."visit_checkins"$c797$;
    EXECUTE $c797$CREATE POLICY "Users manage own visit checkins" ON "public"."visit_checkins" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c797$;
  END IF;
END $p797$;
DO $p798$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'weekly_challenges' AND policyname = 'challenges_all'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) IS NOT NULL)') THEN
    EXECUTE $c798$DROP POLICY IF EXISTS "challenges_all" ON "public"."weekly_challenges"$c798$;
    EXECUTE $c798$CREATE POLICY "challenges_all" ON "public"."weekly_challenges" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL))$c798$;
  END IF;
END $p798$;
DO $p799$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'weekly_report_settings' AND policyname = 'Users can create their own report settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c799$DROP POLICY IF EXISTS "Users can create their own report settings" ON "public"."weekly_report_settings"$c799$;
    EXECUTE $c799$CREATE POLICY "Users can create their own report settings" ON "public"."weekly_report_settings" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c799$;
  END IF;
END $p799$;
DO $p800$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'weekly_report_settings' AND policyname = 'Users can delete their own weekly_report_settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c800$DROP POLICY IF EXISTS "Users can delete their own weekly_report_settings" ON "public"."weekly_report_settings"$c800$;
    EXECUTE $c800$CREATE POLICY "Users can delete their own weekly_report_settings" ON "public"."weekly_report_settings" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((auth.uid() = user_id))$c800$;
  END IF;
END $p800$;
DO $p801$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'weekly_report_settings' AND policyname = 'Users can update their own report settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c801$DROP POLICY IF EXISTS "Users can update their own report settings" ON "public"."weekly_report_settings"$c801$;
    EXECUTE $c801$CREATE POLICY "Users can update their own report settings" ON "public"."weekly_report_settings" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((auth.uid() = user_id))$c801$;
  END IF;
END $p801$;
DO $p802$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'weekly_report_settings' AND policyname = 'Users can view their own report settings'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c802$DROP POLICY IF EXISTS "Users can view their own report settings" ON "public"."weekly_report_settings"$c802$;
    EXECUTE $c802$CREATE POLICY "Users can view their own report settings" ON "public"."weekly_report_settings" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c802$;
  END IF;
END $p802$;
DO $p803$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'weekly_reports' AND policyname = 'Users can create their own reports'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c803$DROP POLICY IF EXISTS "Users can create their own reports" ON "public"."weekly_reports"$c803$;
    EXECUTE $c803$CREATE POLICY "Users can create their own reports" ON "public"."weekly_reports" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((auth.uid() = user_id))$c803$;
  END IF;
END $p803$;
DO $p804$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'weekly_reports' AND policyname = 'Users can view their own reports'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c804$DROP POLICY IF EXISTS "Users can view their own reports" ON "public"."weekly_reports"$c804$;
    EXECUTE $c804$CREATE POLICY "Users can view their own reports" ON "public"."weekly_reports" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((auth.uid() = user_id))$c804$;
  END IF;
END $p804$;
DO $p805$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_ingestion_logs' AND policyname = 'Users can insert their own ingestion logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c805$DROP POLICY IF EXISTS "Users can insert their own ingestion logs" ON "public"."whatsapp_ingestion_logs"$c805$;
    EXECUTE $c805$CREATE POLICY "Users can insert their own ingestion logs" ON "public"."whatsapp_ingestion_logs" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c805$;
  END IF;
END $p805$;
DO $p806$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_ingestion_logs' AND policyname = 'Users can view their own ingestion logs'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c806$DROP POLICY IF EXISTS "Users can view their own ingestion logs" ON "public"."whatsapp_ingestion_logs"$c806$;
    EXECUTE $c806$CREATE POLICY "Users can view their own ingestion logs" ON "public"."whatsapp_ingestion_logs" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c806$;
  END IF;
END $p806$;
DO $p807$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_instances' AND policyname = 'Users can manage their own whatsapp_instances'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c807$DROP POLICY IF EXISTS "Users can manage their own whatsapp_instances" ON "public"."whatsapp_instances"$c807$;
    EXECUTE $c807$CREATE POLICY "Users can manage their own whatsapp_instances" ON "public"."whatsapp_instances" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id))$c807$;
  END IF;
END $p807$;
DO $p808$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_instances' AND policyname = 'whatsapp_instances_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c808$DROP POLICY IF EXISTS "whatsapp_instances_delete" ON "public"."whatsapp_instances"$c808$;
    EXECUTE $c808$CREATE POLICY "whatsapp_instances_delete" ON "public"."whatsapp_instances" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c808$;
  END IF;
END $p808$;
DO $p809$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_instances' AND policyname = 'whatsapp_instances_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c809$DROP POLICY IF EXISTS "whatsapp_instances_insert" ON "public"."whatsapp_instances"$c809$;
    EXECUTE $c809$CREATE POLICY "whatsapp_instances_insert" ON "public"."whatsapp_instances" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c809$;
  END IF;
END $p809$;
DO $p810$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_instances' AND policyname = 'whatsapp_instances_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c810$DROP POLICY IF EXISTS "whatsapp_instances_select" ON "public"."whatsapp_instances"$c810$;
    EXECUTE $c810$CREATE POLICY "whatsapp_instances_select" ON "public"."whatsapp_instances" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c810$;
  END IF;
END $p810$;
DO $p811$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_instances' AND policyname = 'whatsapp_instances_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c811$DROP POLICY IF EXISTS "whatsapp_instances_update" ON "public"."whatsapp_instances"$c811$;
    EXECUTE $c811$CREATE POLICY "whatsapp_instances_update" ON "public"."whatsapp_instances" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c811$;
  END IF;
END $p811$;
DO $p812$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_kpis' AND policyname = 'Users can manage their own whatsapp_kpis'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c812$DROP POLICY IF EXISTS "Users can manage their own whatsapp_kpis" ON "public"."whatsapp_kpis"$c812$;
    EXECUTE $c812$CREATE POLICY "Users can manage their own whatsapp_kpis" ON "public"."whatsapp_kpis" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id))$c812$;
  END IF;
END $p812$;
DO $p813$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_messages' AND policyname = 'Users can manage their own whatsapp messages'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c813$DROP POLICY IF EXISTS "Users can manage their own whatsapp messages" ON "public"."whatsapp_messages"$c813$;
    EXECUTE $c813$CREATE POLICY "Users can manage their own whatsapp messages" ON "public"."whatsapp_messages" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c813$;
  END IF;
END $p813$;
DO $p814$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_messages' AND policyname = 'Users can manage their own whatsapp_messages'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(auth.uid() = user_id)' AND coalesce(with_check, '') = '(auth.uid() = user_id)') THEN
    EXECUTE $c814$DROP POLICY IF EXISTS "Users can manage their own whatsapp_messages" ON "public"."whatsapp_messages"$c814$;
    EXECUTE $c814$CREATE POLICY "Users can manage their own whatsapp_messages" ON "public"."whatsapp_messages" AS PERMISSIVE FOR ALL TO "authenticated" USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id))$c814$;
  END IF;
END $p814$;
DO $p815$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_messages' AND policyname = 'whatsapp_messages_delete'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c815$DROP POLICY IF EXISTS "whatsapp_messages_delete" ON "public"."whatsapp_messages"$c815$;
    EXECUTE $c815$CREATE POLICY "whatsapp_messages_delete" ON "public"."whatsapp_messages" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c815$;
  END IF;
END $p815$;
DO $p816$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_messages' AND policyname = 'whatsapp_messages_insert'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c816$DROP POLICY IF EXISTS "whatsapp_messages_insert" ON "public"."whatsapp_messages"$c816$;
    EXECUTE $c816$CREATE POLICY "whatsapp_messages_insert" ON "public"."whatsapp_messages" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c816$;
  END IF;
END $p816$;
DO $p817$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_messages' AND policyname = 'whatsapp_messages_select'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c817$DROP POLICY IF EXISTS "whatsapp_messages_select" ON "public"."whatsapp_messages"$c817$;
    EXECUTE $c817$CREATE POLICY "whatsapp_messages_select" ON "public"."whatsapp_messages" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c817$;
  END IF;
END $p817$;
DO $p818$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_messages' AND policyname = 'whatsapp_messages_update'
      AND permissive = 'PERMISSIVE' AND cmd = 'UPDATE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c818$DROP POLICY IF EXISTS "whatsapp_messages_update" ON "public"."whatsapp_messages"$c818$;
    EXECUTE $c818$CREATE POLICY "whatsapp_messages_update" ON "public"."whatsapp_messages" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c818$;
  END IF;
END $p818$;
DO $p819$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'whatsapp_transcriptions' AND policyname = 'Users can view transcriptions of their messages'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM whatsapp_messages m
  WHERE ((m.id = whatsapp_transcriptions.whatsapp_message_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c819$DROP POLICY IF EXISTS "Users can view transcriptions of their messages" ON "public"."whatsapp_transcriptions"$c819$;
    EXECUTE $c819$CREATE POLICY "Users can view transcriptions of their messages" ON "public"."whatsapp_transcriptions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM whatsapp_messages m
  WHERE ((m.id = whatsapp_transcriptions.whatsapp_message_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))$c819$;
  END IF;
END $p819$;
DO $p820$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'win_loss_insights' AND policyname = 'users delete own insights'
      AND permissive = 'PERMISSIVE' AND cmd = 'DELETE' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c820$DROP POLICY IF EXISTS "users delete own insights" ON "public"."win_loss_insights"$c820$;
    EXECUTE $c820$CREATE POLICY "users delete own insights" ON "public"."win_loss_insights" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c820$;
  END IF;
END $p820$;
DO $p821$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'win_loss_insights' AND policyname = 'users insert own insights'
      AND permissive = 'PERMISSIVE' AND cmd = 'INSERT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c821$DROP POLICY IF EXISTS "users insert own insights" ON "public"."win_loss_insights"$c821$;
    EXECUTE $c821$CREATE POLICY "users insert own insights" ON "public"."win_loss_insights" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c821$;
  END IF;
END $p821$;
DO $p822$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'win_loss_insights' AND policyname = 'users view own insights'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c822$DROP POLICY IF EXISTS "users view own insights" ON "public"."win_loss_insights"$c822$;
    EXECUTE $c822$CREATE POLICY "users view own insights" ON "public"."win_loss_insights" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id))$c822$;
  END IF;
END $p822$;
DO $p823$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'win_loss_reasons' AND policyname = 'users manage own reasons'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c823$DROP POLICY IF EXISTS "users manage own reasons" ON "public"."win_loss_reasons"$c823$;
    EXECUTE $c823$CREATE POLICY "users manage own reasons" ON "public"."win_loss_reasons" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c823$;
  END IF;
END $p823$;
DO $p824$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'win_loss_records' AND policyname = 'users manage own win_loss_records'
      AND permissive = 'PERMISSIVE' AND cmd = 'ALL' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = '(( SELECT auth.uid() AS uid) = user_id)' AND coalesce(with_check, '') = '(( SELECT auth.uid() AS uid) = user_id)') THEN
    EXECUTE $c824$DROP POLICY IF EXISTS "users manage own win_loss_records" ON "public"."win_loss_records"$c824$;
    EXECUTE $c824$CREATE POLICY "users manage own win_loss_records" ON "public"."win_loss_records" AS PERMISSIVE FOR ALL TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$c824$;
  END IF;
END $p824$;
DO $p825$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'zapp_history' AND tablename = 'admin_grants' AND policyname = 'ag_admin_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'public'
      AND coalesce(qual, '') = '((user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c825$DROP POLICY IF EXISTS "ag_admin_read" ON "zapp_history"."admin_grants"$c825$;
    EXECUTE $c825$CREATE POLICY "ag_admin_read" ON "zapp_history"."admin_grants" AS PERMISSIVE FOR SELECT TO public USING (((user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid))))))$c825$;
  END IF;
END $p825$;
DO $p826$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'zapp_history' AND tablename = 'ai_cost_log' AND policyname = 'acl_admin_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'public'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c826$DROP POLICY IF EXISTS "acl_admin_read" ON "zapp_history"."ai_cost_log"$c826$;
    EXECUTE $c826$CREATE POLICY "acl_admin_read" ON "zapp_history"."ai_cost_log" AS PERMISSIVE FOR SELECT TO public USING ((EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid)))))$c826$;
  END IF;
END $p826$;
DO $p827$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'zapp_history' AND tablename = 'ai_training_dataset' AND policyname = 'atd_admin_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'public'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c827$DROP POLICY IF EXISTS "atd_admin_read" ON "zapp_history"."ai_training_dataset"$c827$;
    EXECUTE $c827$CREATE POLICY "atd_admin_read" ON "zapp_history"."ai_training_dataset" AS PERMISSIVE FOR SELECT TO public USING ((EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid)))))$c827$;
  END IF;
END $p827$;
DO $p828$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'zapp_history' AND tablename = 'async_request_log' AND policyname = 'arl_admin_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'public'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c828$DROP POLICY IF EXISTS "arl_admin_read" ON "zapp_history"."async_request_log"$c828$;
    EXECUTE $c828$CREATE POLICY "arl_admin_read" ON "zapp_history"."async_request_log" AS PERMISSIVE FOR SELECT TO public USING ((EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid)))))$c828$;
  END IF;
END $p828$;
DO $p829$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'zapp_history' AND tablename = 'edge_function_templates' AND policyname = 'eft_authenticated_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'authenticated'
      AND coalesce(qual, '') = 'true' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c829$DROP POLICY IF EXISTS "eft_authenticated_read" ON "zapp_history"."edge_function_templates"$c829$;
    EXECUTE $c829$CREATE POLICY "eft_authenticated_read" ON "zapp_history"."edge_function_templates" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true)$c829$;
  END IF;
END $p829$;
DO $p830$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'zapp_history' AND tablename = 'runtime_config' AND policyname = 'rc_admin_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'public'
      AND coalesce(qual, '') = '(EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c830$DROP POLICY IF EXISTS "rc_admin_read" ON "zapp_history"."runtime_config"$c830$;
    EXECUTE $c830$CREATE POLICY "rc_admin_read" ON "zapp_history"."runtime_config" AS PERMISSIVE FOR SELECT TO public USING ((EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid)))))$c830$;
  END IF;
END $p830$;
DO $p831$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'zapp_history' AND tablename = 'whatsapp_connections' AND policyname = 'wc_owner_read'
      AND permissive = 'PERMISSIVE' AND cmd = 'SELECT' AND array_to_string(roles, ',') = 'public'
      AND coalesce(qual, '') = '((owner_user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid)))))' AND coalesce(with_check, '') = '') THEN
    EXECUTE $c831$DROP POLICY IF EXISTS "wc_owner_read" ON "zapp_history"."whatsapp_connections"$c831$;
    EXECUTE $c831$CREATE POLICY "wc_owner_read" ON "zapp_history"."whatsapp_connections" AS PERMISSIVE FOR SELECT TO public USING (((owner_user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM zapp_history.admin_grants g
  WHERE (g.user_id = ( SELECT auth.uid() AS uid))))))$c831$;
  END IF;
END $p831$;
DROP POLICY IF EXISTS "abm_plans_delete" ON "public"."abm_account_plans";
DROP POLICY IF EXISTS "internal_deny_all" ON "public"."access_blocked_log";
DROP POLICY IF EXISTS "activity_goals_all" ON "public"."activity_goals";
DROP POLICY IF EXISTS "Admins can view ai_gateway_metrics" ON "public"."ai_gateway_metrics";
DROP POLICY IF EXISTS "Users can create their own recommendation logs v2" ON "public"."ai_recommendation_audit_logs_v2";
DROP POLICY IF EXISTS "Users can update their own recommendation logs v2" ON "public"."ai_recommendation_audit_logs_v2";
DROP POLICY IF EXISTS "Users can view their own recommendation logs v2" ON "public"."ai_recommendation_audit_logs_v2";
DROP POLICY IF EXISTS "Users can update own applied responses" ON "public"."applied_objection_responses";
DROP POLICY IF EXISTS "internal_deny_all" ON "public"."asia_upload_mapping";
DROP POLICY IF EXISTS "Users manage own battle_cards" ON "public"."battle_cards";
DROP POLICY IF EXISTS "Users can delete brain dominance analysis" ON "public"."brain_dominance_analysis";
DROP POLICY IF EXISTS "carrier_evaluations_delete" ON "public"."carrier_evaluations";
DROP POLICY IF EXISTS "carrier_evaluations_insert" ON "public"."carrier_evaluations";
DROP POLICY IF EXISTS "carrier_evaluations_select" ON "public"."carrier_evaluations";
DROP POLICY IF EXISTS "carrier_evaluations_update" ON "public"."carrier_evaluations";
DROP POLICY IF EXISTS "carrier_homologations_delete" ON "public"."carrier_homologations";
DROP POLICY IF EXISTS "carrier_homologations_insert" ON "public"."carrier_homologations";
DROP POLICY IF EXISTS "carrier_homologations_select" ON "public"."carrier_homologations";
DROP POLICY IF EXISTS "carrier_homologations_update" ON "public"."carrier_homologations";
DROP POLICY IF EXISTS "carrier_qual_config_delete" ON "public"."carrier_qualification_config";
DROP POLICY IF EXISTS "carrier_qual_config_insert" ON "public"."carrier_qualification_config";
DROP POLICY IF EXISTS "carrier_qual_config_select" ON "public"."carrier_qualification_config";
DROP POLICY IF EXISTS "carrier_qual_config_update" ON "public"."carrier_qualification_config";
DROP POLICY IF EXISTS "carrier_score_history_delete" ON "public"."carrier_score_history";
DROP POLICY IF EXISTS "carrier_score_history_insert" ON "public"."carrier_score_history";
DROP POLICY IF EXISTS "carrier_score_history_select" ON "public"."carrier_score_history";
DROP POLICY IF EXISTS "carrier_score_history_update" ON "public"."carrier_score_history";
DROP POLICY IF EXISTS "carrier_scores_delete" ON "public"."carrier_scores";
DROP POLICY IF EXISTS "carrier_scores_insert" ON "public"."carrier_scores";
DROP POLICY IF EXISTS "carrier_scores_select" ON "public"."carrier_scores";
DROP POLICY IF EXISTS "carrier_scores_update" ON "public"."carrier_scores";
DROP POLICY IF EXISTS "carriers_delete" ON "public"."carriers";
DROP POLICY IF EXISTS "carriers_insert" ON "public"."carriers";
DROP POLICY IF EXISTS "carriers_select" ON "public"."carriers";
DROP POLICY IF EXISTS "carriers_update" ON "public"."carriers";
DROP POLICY IF EXISTS "Allow public read access to category_metrics" ON "public"."category_metrics";
DROP POLICY IF EXISTS "company_cnaes_all" ON "public"."company_cnaes";
DROP POLICY IF EXISTS "company_social_media_delete" ON "public"."company_social_media";
DROP POLICY IF EXISTS "company_social_media_insert" ON "public"."company_social_media";
DROP POLICY IF EXISTS "company_social_media_select" ON "public"."company_social_media";
DROP POLICY IF EXISTS "company_social_media_update" ON "public"."company_social_media";
DROP POLICY IF EXISTS "Users manage own competitors" ON "public"."competitors";
DROP POLICY IF EXISTS "users manage own competitors" ON "public"."competitors";
DROP POLICY IF EXISTS "contact_addresses_all" ON "public"."contact_addresses";
DROP POLICY IF EXISTS "Users can insert family history" ON "public"."contact_family_history";
DROP POLICY IF EXISTS "Users can insert their contact family history" ON "public"."contact_family_history";
DROP POLICY IF EXISTS "Users can view family history for their contacts" ON "public"."contact_family_history";
DROP POLICY IF EXISTS "Users can view their contact family history" ON "public"."contact_family_history";
DROP POLICY IF EXISTS "Owner or admin can select contact_personality" ON "public"."contact_personality";
DROP POLICY IF EXISTS "contact_social_media_delete" ON "public"."contact_social_media";
DROP POLICY IF EXISTS "contact_social_media_insert" ON "public"."contact_social_media";
DROP POLICY IF EXISTS "contact_social_media_select" ON "public"."contact_social_media";
DROP POLICY IF EXISTS "contact_social_media_update" ON "public"."contact_social_media";
DROP POLICY IF EXISTS "Enable all for authenticated users" ON "public"."crm_objection_intelligence";
DROP POLICY IF EXISTS "System can manage objection intelligence" ON "public"."crm_objection_intelligence";
DROP POLICY IF EXISTS "Users can view objection intelligence for their contacts" ON "public"."crm_objection_intelligence";
DROP POLICY IF EXISTS "Usuários podem gerenciar inteligência de objeções" ON "public"."crm_objection_intelligence";
DROP POLICY IF EXISTS "Usuários podem ver inteligência de objeções" ON "public"."crm_objection_intelligence";
DROP POLICY IF EXISTS "admin_delete" ON "public"."customer_ownership_history";
DROP POLICY IF EXISTS "admin_insert" ON "public"."customer_ownership_history";
DROP POLICY IF EXISTS "admin_update" ON "public"."customer_ownership_history";
DROP POLICY IF EXISTS "admin_delete" ON "public"."customer_sdr_history";
DROP POLICY IF EXISTS "admin_insert" ON "public"."customer_sdr_history";
DROP POLICY IF EXISTS "admin_update" ON "public"."customer_sdr_history";
DROP POLICY IF EXISTS "deal_chat_all" ON "public"."deal_chat_history";
DROP POLICY IF EXISTS "deal_outcomes_all" ON "public"."deal_outcomes";
DROP POLICY IF EXISTS "dra_public_insert_buyer_view" ON "public"."deal_room_activities";
DROP POLICY IF EXISTS "dra_public_read_shared" ON "public"."deal_room_activities";
DROP POLICY IF EXISTS "drc_public_read_shared" ON "public"."deal_room_comments";
DROP POLICY IF EXISTS "drd_public_read_shared" ON "public"."deal_room_documents";
DROP POLICY IF EXISTS "drm_public_read_shared" ON "public"."deal_room_milestones";
DROP POLICY IF EXISTS "drs_public_read_shared" ON "public"."deal_room_stakeholders";
DROP POLICY IF EXISTS "dr_public_increment_view" ON "public"."deal_rooms";
DROP POLICY IF EXISTS "dr_public_read_shared" ON "public"."deal_rooms";
DROP POLICY IF EXISTS "deal_stage_history_all" ON "public"."deal_stage_history";
DROP POLICY IF EXISTS "owners read entity_relationships" ON "public"."entity_relationships";
DROP POLICY IF EXISTS "Admins can delete error_logs" ON "public"."error_logs";
DROP POLICY IF EXISTS "Users manage own favorite_templates" ON "public"."favorite_templates";
DROP POLICY IF EXISTS "forms_public_increment_view" ON "public"."forms";
DROP POLICY IF EXISTS "Users delete own intent_scores" ON "public"."intent_scores";
DROP POLICY IF EXISTS "Users manage own intent_scores" ON "public"."intent_scores";
DROP POLICY IF EXISTS "Users update own intent_scores" ON "public"."intent_scores";
DROP POLICY IF EXISTS "Users view own intent_scores" ON "public"."intent_scores";
DROP POLICY IF EXISTS "Users delete own intent_signals" ON "public"."intent_signals";
DROP POLICY IF EXISTS "Users insert own intent_signals" ON "public"."intent_signals";
DROP POLICY IF EXISTS "Users update own intent_signals" ON "public"."intent_signals";
DROP POLICY IF EXISTS "Users view own intent_signals" ON "public"."intent_signals";
DROP POLICY IF EXISTS "lm_public_increment_view" ON "public"."lead_magnets";
DROP POLICY IF EXISTS "mcp_lead_sources_read" ON "public"."lead_sources";
DROP POLICY IF EXISTS "internal_deny_all" ON "public"."login_attempts";
DROP POLICY IF EXISTS "Users can delete neuro pnl sessions" ON "public"."neuro_pnl_sessions";
DROP POLICY IF EXISTS "notifications_delete_own" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_insert_own" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_select_own" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_update_own" ON "public"."notifications";
DROP POLICY IF EXISTS "internal_deny_all" ON "public"."password_reset_requests";
DROP POLICY IF EXISTS "Users can manage stages of their pipelines" ON "public"."pipeline_stages";
DROP POLICY IF EXISTS "Users can view stages of their pipelines" ON "public"."pipeline_stages";
DROP POLICY IF EXISTS "Users can delete their own pipelines" ON "public"."pipelines";
DROP POLICY IF EXISTS "Users can insert their own pipelines" ON "public"."pipelines";
DROP POLICY IF EXISTS "Users can update their own pipelines" ON "public"."pipelines";
DROP POLICY IF EXISTS "Users can view their own pipelines" ON "public"."pipelines";
DROP POLICY IF EXISTS "products_select" ON "public"."products";
DROP POLICY IF EXISTS "Users can delete their own profile" ON "public"."profiles";
DROP POLICY IF EXISTS "Admins can delete any telemetry" ON "public"."query_telemetry";
DROP POLICY IF EXISTS "Users insert own rfm_history" ON "public"."rfm_history";
DROP POLICY IF EXISTS "Users view own rfm_history" ON "public"."rfm_history";
DROP POLICY IF EXISTS "Users delete own rfm_metrics" ON "public"."rfm_metrics";
DROP POLICY IF EXISTS "Users manage own rfm_metrics" ON "public"."rfm_metrics";
DROP POLICY IF EXISTS "Users update own rfm_metrics" ON "public"."rfm_metrics";
DROP POLICY IF EXISTS "Users view own rfm_metrics" ON "public"."rfm_metrics";
DROP POLICY IF EXISTS "xp_all" ON "public"."salesperson_xp";
DROP POLICY IF EXISTS "Admins can delete secret rotation logs" ON "public"."secret_rotation_log";
DROP POLICY IF EXISTS "Admins can insert secret rotation logs" ON "public"."secret_rotation_log";
DROP POLICY IF EXISTS "Admins can view secret rotation logs" ON "public"."secret_rotation_log";
DROP POLICY IF EXISTS "Users delete own sequence_enrollments" ON "public"."sequence_enrollments";
DROP POLICY IF EXISTS "Users insert own sequence_enrollments" ON "public"."sequence_enrollments";
DROP POLICY IF EXISTS "Users update own sequence_enrollments" ON "public"."sequence_enrollments";
DROP POLICY IF EXISTS "Users view own sequence_enrollments" ON "public"."sequence_enrollments";
DROP POLICY IF EXISTS "internal_deny_all" ON "public"."sm_upload_mapping";
DROP POLICY IF EXISTS "Users delete own campaign recipients" ON "public"."sms_campaign_recipients";
DROP POLICY IF EXISTS "Users insert own campaign recipients" ON "public"."sms_campaign_recipients";
DROP POLICY IF EXISTS "Users update own campaign recipients" ON "public"."sms_campaign_recipients";
DROP POLICY IF EXISTS "Users view own campaign recipients" ON "public"."sms_campaign_recipients";
DROP POLICY IF EXISTS "Users can insert own sync queue" ON "public"."social_sync_queue";
DROP POLICY IF EXISTS "Users can update own sync queue" ON "public"."social_sync_queue";
DROP POLICY IF EXISTS "supplier_evaluations_delete" ON "public"."supplier_evaluations";
DROP POLICY IF EXISTS "supplier_evaluations_insert" ON "public"."supplier_evaluations";
DROP POLICY IF EXISTS "supplier_evaluations_select" ON "public"."supplier_evaluations";
DROP POLICY IF EXISTS "supplier_evaluations_update" ON "public"."supplier_evaluations";
DROP POLICY IF EXISTS "supplier_homologations_delete" ON "public"."supplier_homologations";
DROP POLICY IF EXISTS "supplier_homologations_insert" ON "public"."supplier_homologations";
DROP POLICY IF EXISTS "supplier_homologations_select" ON "public"."supplier_homologations";
DROP POLICY IF EXISTS "supplier_homologations_update" ON "public"."supplier_homologations";
DROP POLICY IF EXISTS "sqc_delete" ON "public"."supplier_qualification_config";
DROP POLICY IF EXISTS "sqc_insert" ON "public"."supplier_qualification_config";
DROP POLICY IF EXISTS "sqc_select" ON "public"."supplier_qualification_config";
DROP POLICY IF EXISTS "sqc_update" ON "public"."supplier_qualification_config";
DROP POLICY IF EXISTS "ssh_insert" ON "public"."supplier_score_history";
DROP POLICY IF EXISTS "ssh_select" ON "public"."supplier_score_history";
DROP POLICY IF EXISTS "supplier_scores_delete" ON "public"."supplier_scores";
DROP POLICY IF EXISTS "supplier_scores_insert" ON "public"."supplier_scores";
DROP POLICY IF EXISTS "supplier_scores_select" ON "public"."supplier_scores";
DROP POLICY IF EXISTS "supplier_scores_update" ON "public"."supplier_scores";
DROP POLICY IF EXISTS "suppliers_delete" ON "public"."suppliers";
DROP POLICY IF EXISTS "suppliers_insert" ON "public"."suppliers";
DROP POLICY IF EXISTS "suppliers_select" ON "public"."suppliers";
DROP POLICY IF EXISTS "suppliers_update" ON "public"."suppliers";
DROP POLICY IF EXISTS "Admins can insert system alerts" ON "public"."system_alerts";
DROP POLICY IF EXISTS "tasks_delete_own" ON "public"."tasks";
DROP POLICY IF EXISTS "tasks_insert_own" ON "public"."tasks";
DROP POLICY IF EXISTS "tasks_select_own" ON "public"."tasks";
DROP POLICY IF EXISTS "tasks_update_own" ON "public"."tasks";
DROP POLICY IF EXISTS "Users can delete whatsapp messages index" ON "public"."whatsapp_messages_index";
DROP POLICY IF EXISTS "Users manage own win_loss_reasons" ON "public"."win_loss_reasons";
DROP POLICY IF EXISTS "Users manage own win_loss_records" ON "public"."win_loss_records";
DROP POLICY IF EXISTS "internal_deny_all" ON "public"."xbz_upload_mapping";
DROP POLICY IF EXISTS "xp_history_all" ON "public"."xp_history";
COMMIT;

-- DOWN MIGRATION (Rollback): na produção nada é alterado; em banco novo, reaplicar as migrations anteriores.
