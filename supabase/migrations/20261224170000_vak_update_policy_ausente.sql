-- A policy de UPDATE de public.vak_analysis_history não existe no banco de produção:
-- a tela de validação da análise VAK (src/hooks/useNLPAnalysisValidation.ts) grava
-- is_validated/user_feedback, mas o UPDATE é filtrado pela RLS e devolve 0 linhas,
-- em silêncio. O mesmo vale para metaprogram_analysis, que também não tem a policy.
-- Consequência: o contrato tests/rls/canonical_contracts.sql falha ('Dono não valida VAK')
-- e nenhuma análise VAK/metaprograma pode ser validada pelo usuário dono.
--
-- Sem WITH CHECK a policy de UPDATE reaproveita o USING, mantendo o user_id original.

DO $vak$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'vak_analysis_history'
      AND cmd = 'UPDATE'
  ) THEN
    CREATE POLICY "Users can update their own vak_analysis_history"
      ON public.vak_analysis_history
      AS PERMISSIVE FOR UPDATE TO authenticated
      USING ((SELECT auth.uid()) = user_id)
      WITH CHECK ((SELECT auth.uid()) = user_id);
  END IF;
END $vak$;

DO $mp$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'metaprogram_analysis'
      AND cmd = 'UPDATE'
  ) THEN
    CREATE POLICY "Users can update their own metaprogram_analysis"
      ON public.metaprogram_analysis
      AS PERMISSIVE FOR UPDATE TO authenticated
      USING ((SELECT auth.uid()) = user_id)
      WITH CHECK ((SELECT auth.uid()) = user_id);
  END IF;
END $mp$;
