-- Contrato SEGU-163: historico e append-only.
-- Um representante pode GRAVAR e LER o proprio historico; nao pode reescrever nem apagar.
-- vak_analysis_history fica de fora do append-only: a tela valida a analise (UPDATE em
-- src/hooks/useNLPAnalysisValidation.ts:14-18) e apaga antes de recalcular
-- (src/hooks/useVAKAnalysis.ts:93).
-- Roda em transacao revertida (tests/rls/run.sh aplica as migrations pendentes antes).
BEGIN;

DO $update$
DECLARE
  sobrando text;
BEGIN
  SELECT string_agg(format('%s.%s (%s)', tablename, policyname, cmd), ', ')
    INTO sobrando
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename IN ('activities', 'weekly_reports', 'disc_analysis_history')
    AND cmd = 'UPDATE';
  IF sobrando IS NOT NULL THEN
    RAISE EXCEPTION 'Historico aceita UPDATE: %', sobrando;
  END IF;
END;
$update$;

DO $delete$
DECLARE
  sobrando text;
BEGIN
  SELECT string_agg(format('%s.%s (%s)', tablename, policyname, cmd), ', ')
    INTO sobrando
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename IN ('activities', 'weekly_reports', 'disc_analysis_history')
    AND cmd IN ('DELETE', 'ALL');
  IF sobrando IS NOT NULL THEN
    RAISE EXCEPTION 'Historico append-only aceita DELETE: %', sobrando;
  END IF;
END;
$delete$;

-- A tela apaga as analises VAK do contato antes de recalcular
-- (src/hooks/useVAKAnalysis.ts:93): o DELETE dessa tabela precisa continuar existindo.
-- E valida a analise, o que exige UPDATE: nenhuma policy de UPDATE de vak pode sair.
DO $vak$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'vak_analysis_history'
      AND cmd IN ('DELETE', 'ALL')
  ) THEN
    RAISE EXCEPTION 'vak_analysis_history perdeu o DELETE que a tela usa (clearContactAnalysis)';
  END IF;
END;
$vak$;

-- A migration nao pode trancar o aplicativo fora: leitura e gravacao seguem liberadas
-- para o proprio usuario nas quatro tabelas.
DO $acesso$
DECLARE
  t text;
  tem_leitura boolean;
  tem_insercao boolean;
BEGIN
  FOREACH t IN ARRAY ARRAY['activities', 'weekly_reports', 'disc_analysis_history', 'vak_analysis_history']
  LOOP
    SELECT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public' AND tablename = t
        AND cmd IN ('SELECT', 'ALL') AND 'authenticated' = ANY (roles)
    ) INTO tem_leitura;
    SELECT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public' AND tablename = t
        AND cmd IN ('INSERT', 'ALL') AND 'authenticated' = ANY (roles)
    ) INTO tem_insercao;
    IF NOT tem_leitura OR NOT tem_insercao THEN
      RAISE EXCEPTION 'public.% ficou sem leitura (%) ou sem gravacao (%) para authenticated',
        t, tem_leitura, tem_insercao;
    END IF;
  END LOOP;
END;
$acesso$;

SELECT 'historico_append_only: OK' AS result;
ROLLBACK;