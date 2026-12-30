-- SEGU-163 (auditoria docs-x-realidade-20261205): os historicos de comportamento e de
-- atividade aceitavam UPDATE e DELETE do proprio dono, mas NENHUM caminho do sistema
-- edita essas linhas — so INSERT e SELECT. O privilegio era morto e, por ser morto,
-- deixava o dono reescrever ou apagar a propria trilha de auditoria.
--
-- Evidencia no codigo (main, 2026-12-12):
--   * `activities` — so INSERT: src/lib/externalData.ts:173, :298;
--     src/hooks/useActivityLogger.ts:27.
--   * `weekly_reports` — so INSERT (supabase/functions/weekly-digest/index.ts:274) e
--     SELECT (src/hooks/useWeeklyReport.ts:121-127).
--   * `disc_analysis_history` — so INSERT (src/hooks/useDISCAnalysis.ts:141) e SELECT
--     (useDISCAnalysis.ts:257, RelatorioContato.tsx:72, DISCEvolutionTimeline.tsx:70).
--   * `vak_analysis_history` — tem DELETE em uso: `clearContactAnalysis` apaga as
--     analises do contato antes de recalcular (src/hooks/useVAKAnalysis.ts:135).
--
-- O que esta migration faz:
--   1. `activities`, `weekly_reports`, `disc_analysis_history`: policy com cmd = ALL
--      (que tambem autoriza UPDATE/DELETE) e substituida por um par SELECT + INSERT
--      com as MESMAS expressoes e os MESMOS papeis, e depois sao removidas as policies
--      de UPDATE e DELETE.
--   2. `vak_analysis_history`: so as policies explicitas de UPDATE saem. A de DELETE
--      fica — a tela usa (`clearContactAnalysis`). Se o DELETE vier de uma policy ALL,
--      ela fica intacta: nao existe "ALL sem UPDATE" no Postgres, e quebrar a tela
--      seria pior que manter o privilegio morto dessa tabela.
--
-- As policies sao achadas por pg_policies, nao por nome: o contrato e "tabela
-- append-only nao tem policy de UPDATE/DELETE", nao um nome especifico.
-- Reversao: recriar a policy desejada (as expressoes saem nos NOTICEs).
-- service_role tem BYPASSRLS e nao e afetado.

DO $$
DECLARE
  alvo record;
  papeis text;
  leitura text;
  insercao text;
  tabelas text[] := ARRAY['activities', 'weekly_reports', 'disc_analysis_history'];
BEGIN
  -- Registra, no primeiro aplicar, a definicao exata das policies ALL que vao ser divididas:
  -- a volta recria com o mesmo USING/WITH CHECK e o mesmo comando.
  CREATE TABLE IF NOT EXISTS public._historico_volta (chave text PRIMARY KEY, valor text, criado_em timestamptz DEFAULT now());
  -- Tabela interna de registro da volta: so service_role enxerga. Fechada na criacao (o
  -- conferente acusava "tabela sem protecao de linha" quando ela nascia aberta).
  ALTER TABLE public._historico_volta ENABLE ROW LEVEL SECURITY;
  DROP POLICY IF EXISTS _historico_volta_servico ON public._historico_volta;
  CREATE POLICY _historico_volta_servico ON public._historico_volta
    FOR ALL TO service_role USING (true) WITH CHECK (true);
  REVOKE ALL ON TABLE public._historico_volta FROM PUBLIC, anon, authenticated;
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public._historico_volta TO service_role;
  INSERT INTO public._historico_volta (chave, valor)
  SELECT 'policy_all:' || tablename || '/' || policyname,
         json_build_object('origem', policyname, 'roles', roles, 'qual', qual, 'with_check', with_check)::text
    FROM pg_policies
   WHERE schemaname = 'public' AND tablename = ANY (ARRAY['activities','weekly_reports','disc_analysis_history']) AND cmd = 'ALL'
  ON CONFLICT (chave) DO NOTHING;
  -- 1. Policies ALL viram SELECT + INSERT (preserva leitura e gravacao, tira escrita)
  FOR alvo IN
    SELECT tablename, policyname, roles,
           coalesce(qual, 'true') AS qual,
           coalesce(with_check, qual, 'true') AS with_check
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = ANY (tabelas)
      AND cmd = 'ALL'
    ORDER BY tablename, policyname
  LOOP
    SELECT string_agg(quote_ident(r), ', ') INTO papeis FROM unnest(alvo.roles) AS r;
    leitura := format('historico_append_only_leitura_%s_%s', alvo.tablename, left(md5(alvo.policyname), 8));
    insercao := format('historico_append_only_insercao_%s_%s', alvo.tablename, left(md5(alvo.policyname), 8));

    -- Grava o registro ANTES de criar o par: o segundo par da mesma tabela nasce depois e
    -- sobrescreveria 'policy_all:<tabela>/<nome original>' com ele mesmo, deixando o primeiro
    -- par orfao (a volta nao achava a definicao e deixava a policy inserida para tras).
    -- 'origem' guarda o nome que a policy volta a ter: se ela ja existia com o sufixo do par
    -- (execucao anterior desta migration), a volta respeita o nome atual.
    INSERT INTO public._historico_volta (chave, valor)
    SELECT 'policy_all:' || alvo.tablename || '/' || alvo.policyname,
           json_build_object('origem',
             CASE WHEN alvo.policyname = format('historico_append_only_leitura_%s_%s', alvo.tablename, left(md5(alvo.policyname), 8))
                  THEN replace(alvo.policyname, 'historico_append_only_leitura_', 'historico_append_only_insercao_')
                  ELSE alvo.policyname END,
             'roles', alvo.roles, 'qual', alvo.qual, 'with_check', alvo.with_check)::text
    ON CONFLICT (chave) DO NOTHING;

    EXECUTE format('DROP POLICY %I ON public.%I', alvo.policyname, alvo.tablename);
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR SELECT TO %s USING (%s)',
      leitura, alvo.tablename, papeis, alvo.qual
    );
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR INSERT TO %s WITH CHECK (%s)',
      insercao, alvo.tablename, papeis, alvo.with_check
    );
    RAISE NOTICE 'historico append-only: % — policy ALL % virou SELECT(%) + INSERT(%)',
      alvo.tablename, alvo.policyname, alvo.qual, alvo.with_check;
  END LOOP;

  -- 2. Sai toda policy de UPDATE (as quatro tabelas) e de DELETE (as append-only)
  FOR alvo IN
    SELECT tablename, policyname, cmd
    FROM pg_policies
    WHERE schemaname = 'public'
      AND (
        (tablename = ANY (tabelas || ARRAY['vak_analysis_history']) AND cmd = 'UPDATE')
        OR (tablename = ANY (tabelas) AND cmd = 'DELETE')
      )
    ORDER BY tablename, policyname
  LOOP
    INSERT INTO public._historico_volta (chave, valor)
    SELECT 'policy_drop:' || alvo.tablename || '/' || alvo.policyname,
           json_build_object('cmd', cmd, 'roles', roles, 'qual', qual, 'with_check', with_check)::text
      FROM pg_policies WHERE schemaname = 'public' AND tablename = alvo.tablename AND policyname = alvo.policyname
    ON CONFLICT (chave) DO NOTHING;
    EXECUTE format('DROP POLICY %I ON public.%I', alvo.policyname, alvo.tablename);
    RAISE NOTICE 'historico append-only: % — removida policy % de %',
      alvo.tablename, alvo.policyname, alvo.cmd;
  END LOOP;
END;
$$;