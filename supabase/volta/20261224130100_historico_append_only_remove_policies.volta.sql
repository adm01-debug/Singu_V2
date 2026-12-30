-- Volta de 20261224130100_historico_append_only_remove_policies.
-- Devolve as policies exatamente como estavam: a definicao original (roles, USING, WITH CHECK e
-- comando) foi gravada pela propria migration em public._historico_volta no primeiro aplicar.
-- As policies de UPDATE/DELETE que ela retirou voltam iguais. Nenhuma linha de historico e apagada.
DO $v$
DECLARE alvo record; papeis text; reg record;
BEGIN
  FOR alvo IN
    SELECT tablename, policyname FROM pg_policies
     WHERE schemaname = 'public' AND policyname LIKE 'historico_append_only_leitura_%'
  LOOP
    SELECT * INTO reg FROM public._historico_volta
     WHERE chave = 'policy_all:' || alvo.tablename || '/' || replace(alvo.policyname, 'historico_append_only_leitura_', 'app_historico_');
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', alvo.policyname, alvo.tablename);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I',
                   replace(alvo.policyname, 'historico_append_only_leitura_', 'historico_append_only_insercao_'),
                   alvo.tablename);
    -- Recria a ALL original so quando ela existia antes ('origem' = nome dela). Se a migration
    -- achou a tabela ja dividida (producao 2026-12), nao havia ALL nenhuma e o par so sai.
    IF reg.valor IS NOT NULL AND (reg.valor::jsonb) ->> 'origem' NOT LIKE 'historico_append_only_leitura_%' THEN
      SELECT string_agg(quote_ident(r), ', ') INTO papeis
        FROM jsonb_array_elements_text((reg.valor::jsonb) -> 'roles') AS r;
      EXECUTE format('CREATE POLICY %I ON public.%I FOR ALL TO %s USING (%s) WITH CHECK (%s)',
                     (reg.valor::jsonb) ->> 'origem', alvo.tablename, papeis,
                     coalesce((reg.valor::jsonb) ->> 'qual', 'true'),
                     coalesce((reg.valor::jsonb) ->> 'with_check', 'true'));
      RAISE NOTICE 'policy ALL % devolvida em %', (reg.valor::jsonb) ->> 'origem', alvo.tablename;
    END IF;
  END LOOP;
  -- Policies de UPDATE/DELETE retiradas pela migration voltam com o mesmo nome e a mesma regra.
  FOR reg IN
    SELECT split_part(chave, ':', 2) AS alvo, valor
      FROM public._historico_volta WHERE chave LIKE 'policy_drop:%'
     ORDER BY 1
  LOOP
    IF to_regclass('public.' || quote_ident(split_part(reg.alvo, '/', 1))) IS NULL THEN CONTINUE; END IF;
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', split_part(reg.alvo, '/', 2), split_part(reg.alvo, '/', 1));
    SELECT coalesce(string_agg(quote_ident(r), ', '), 'public') INTO papeis
      FROM jsonb_array_elements_text((reg.valor::jsonb) -> 'roles') AS r;
    EXECUTE format('CREATE POLICY %I ON public.%I FOR %s TO %s USING (%s) WITH CHECK (%s)',
      split_part(reg.alvo, '/', 2),
      split_part(reg.alvo, '/', 1),
      (reg.valor::jsonb) ->> 'cmd',
      -- USING nao existe para INSERT e WITH CHECK nao existe para DELETE: passa a expressao que o comando aceita
      CASE WHEN (reg.valor::jsonb) ->> 'cmd' = 'INSERT' THEN 'PUBLIC' ELSE papeis END,
      coalesce((reg.valor::jsonb) ->> 'qual', 'true'),
      coalesce((reg.valor::jsonb) ->> 'with_check', (reg.valor::jsonb) ->> 'qual', 'true'));
    RAISE NOTICE 'policy % % devolvida em %', (reg.valor::jsonb) ->> 'cmd', split_part(reg.alvo, '/', 2), split_part(reg.alvo, '/', 1);
  END LOOP;
END $v$;

-- A 20261224130100 tambem criou a tabela de registro public._historico_volta. Depois de
-- as policies voltarem, ela sai: so sai VAZIA (com linha, para com erro e nada se apaga).
DO $v$
BEGIN
  IF to_regclass('public._historico_volta') IS NOT NULL THEN
    -- A tabela guarda SO o registro das policies (chave 'policy_all:%' / 'policy_drop:%') e de
    -- quem executava run_custom_report. Linha de outro tipo e dado de negocio: ai para, nada se apaga.
    IF EXISTS (
      SELECT 1 FROM public._historico_volta
       WHERE chave NOT LIKE 'policy\_all:%'
         AND chave NOT LIKE 'policy\_drop:%'
         AND chave <> 'run_custom_report_execute'
    ) THEN
      RAISE EXCEPTION 'desfazer recusado: public._historico_volta tem dado (nada se apaga)';
    END IF;
    DROP TABLE public._historico_volta;
  END IF;
END $v$;

-- A 20261224130100 cria o registro em public._historico_volta. Quando esta volta roda sozinha
-- (sem a #1154 junto), a tabela existe e fica para tras: sai aqui apos as policies voltarem.
-- So sai VAZIA de dado de negocio: linha que nao seja registro (policy_*) nem a marca do
-- run_custom_report faz parar com erro. Se a 20261224210000 ja tiver gravado a marca, a
-- tabela fica (ela ainda e necessaria) — e a #1154 que a remove depois de usar.
-- A tabela NAO sai aqui: a volta da 20261224130500 (que vem depois, na ordem) ainda precisa da
-- linha 'run_custom_report_execute' para devolver o EXECUTE, e e ela a dona da remocao. Dona-la
-- aqui fazia o EXECUTE de authenticated nao voltar (a marca sumia junto).
DO $v$
BEGIN
  IF to_regclass('public._historico_volta') IS NOT NULL AND EXISTS (
    SELECT 1 FROM public._historico_volta
     WHERE chave NOT LIKE 'policy\_all:%' AND chave NOT LIKE 'policy\_drop:%'
       AND chave <> 'run_custom_report_execute'
  ) THEN
    RAISE EXCEPTION 'desfazer recusado: public._historico_volta tem dado (nada se apaga)';
  END IF;
END $v$;
