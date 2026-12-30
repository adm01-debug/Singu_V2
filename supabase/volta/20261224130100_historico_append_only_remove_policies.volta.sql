-- Volta de 20261224130100_historico_append_only_remove_policies.
-- Devolve as policies exatamente como estavam: a definicao original (roles, USING, WITH CHECK e
-- comando) foi gravada pela propria migration em public._historico_volta no primeiro aplicar.
-- As policies de UPDATE/DELETE que ela retirou voltam iguais. Nenhuma linha de historico e apagada.
DO $v$
DECLARE alvo record; papeis text; reg record;
BEGIN
  -- O par que a migration criou sai SEMPRE: se o modelo ja chegou com o par (producao dividida
  -- pela 20261216234000 e depois reaplicada), nao ha chave gravada e o par ficava para tras.
  -- Depois, se nao havia registro de onde ele veio, o par volta igual ao do modelo: SELECT/INSERT
  -- PERMISSIVE so para service_role, USING (true) / WITH CHECK (true) — nada para usuario logado.
  FOR alvo IN
    SELECT tablename, policyname, cmd FROM pg_policies
     WHERE schemaname = 'public'
       AND (policyname LIKE 'historico\_append\_only\_leitura\_%'
         OR policyname LIKE 'historico\_append\_only\_insercao\_%')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', alvo.policyname, alvo.tablename);
    IF EXISTS (
      SELECT 1 FROM public._historico_volta
       WHERE chave LIKE 'policy\_all:' || alvo.tablename || '/%'
    ) THEN
      RAISE NOTICE 'par do historico append-only sai de %: %', alvo.tablename, alvo.policyname;
    ELSE
      EXECUTE format(
        CASE WHEN alvo.policyname LIKE 'historico\_append\_only\_leitura\_%'
             THEN 'CREATE POLICY %I ON public.%I FOR SELECT TO service_role USING (true)'
             ELSE 'CREATE POLICY %I ON public.%I FOR INSERT TO service_role WITH CHECK (true)' END,
        alvo.policyname, alvo.tablename);
      RAISE NOTICE 'par do historico append-only devolvido como no modelo em %: %', alvo.tablename, alvo.policyname;
    END IF;
  END LOOP;
  FOR alvo IN
    SELECT tablename, policyname FROM pg_policies
     WHERE schemaname = 'public' AND policyname LIKE 'historico\_append\_only\_leitura\_%'
  LOOP
    SELECT * INTO reg FROM public._historico_volta
     -- a chave gravada pela migration e 'policy_all:<tabela>/<nome ORIGINAL da policy>'.
     -- Se a 20261216234000 ja tinha criado uma policy com esse nome, a criacao da migration
     -- nao aconteceu e a chave gravada aponta para '<...>_%s' (a que sobrou): aceita as duas.
     WHERE (chave LIKE 'policy\_all:' || alvo.tablename || '/%'
         OR chave LIKE 'policy\_all:' || alvo.tablename || '/' || left(replace(alvo.policyname, 'historico_append_only_leitura_', 'historico_append_only_insercao_'), length(alvo.policyname) - length('_leitura') + length('_insercao')) || '%')
     ORDER BY 1 DESC LIMIT 1;
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', alvo.policyname, alvo.tablename);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I',
                   replace(alvo.policyname, 'historico_append_only_leitura_', 'historico_append_only_insercao_'),
                   alvo.tablename);
    -- Recria a policy ALL ORIGINAL so quando ela existia antes do primeiro aplicar
    -- ('origem' guardado = nome dela). Se a migration ja achou a tabela dividida em SELECT+INSERT
    -- (producao 2026-12, depois da 20261216234000), nao havia ALL nenhuma: o par que sobra e o que
    -- a migration criou e ele sai sem nada voltar no lugar.
    IF coalesce(reg.valor,'') <> '' AND (reg.valor::jsonb) ->> 'origem' NOT LIKE 'historico_append_only_leitura_%' THEN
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
  IF to_regclass('public._historico_volta') IS NULL THEN
    RAISE NOTICE 'sem registro de desfazer: a volta das policies de UPDATE/DELETE ja foi feita';
    RETURN;
  END IF;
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
