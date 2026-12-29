-- Volta de 20261224130100_historico_append_only_remove_policies.
-- As policies de leitura/insercao que ela dividiu voltam a ser uma so (ALL) com a MESMA expressao,
-- lida de pg_policies no momento; as policies de UPDATE/DELETE que ela retirou nao voltam: ficam
-- registradas no NOTICE do proprio banco. Nenhuma linha de historico e apagada.
DO $v$
DECLARE alvo record; papeis text;
BEGIN
  FOR alvo IN
    SELECT tablename, policyname, qual, with_check
      FROM pg_policies
     WHERE schemaname = 'public'
       AND policyname LIKE 'historico_append_only_leitura_%'
  LOOP
    SELECT string_agg(quote_ident(r), ', ') INTO papeis
      FROM pg_policies p, unnest(p.roles) r
     WHERE p.schemaname = 'public' AND p.policyname = alvo.policyname;
    EXECUTE format('DROP POLICY %I ON public.%I', alvo.policyname, alvo.tablename);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I',
                   replace(alvo.policyname, 'historico_append_only_leitura_', 'historico_append_only_insercao_'),
                   alvo.tablename);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR ALL TO %s USING (%s) WITH CHECK (%s)',
                   'app_historico_' || left(md5(alvo.tablename), 8), alvo.tablename,
                   papeis, coalesce(alvo.qual, 'true'), coalesce(alvo.with_check, 'true'));
    RAISE NOTICE 'historico append-only desfeito em %: policy de leitura/insercao virou ALL', alvo.tablename;
  END LOOP;
END $v$;
