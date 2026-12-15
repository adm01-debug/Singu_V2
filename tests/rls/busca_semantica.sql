-- Busca semântica (20261209165000_cria_busca_semantica_invoker.sql e
-- 20261212190000_busca_semantica_nao_derruba_o_gate.sql):
--   1) as 3 funções search_*_semantic existem, são executáveis por authenticated e não por anon, e
--      a de contato NÃO devolve linha de outro usuário mesmo recebendo o p_user_id dele (é o que
--      garante o isolamento; a versão DEFINER só vale com esse filtro e com auth.uid() na consulta);
--   2) o dono encontra o próprio contato e a própria empresa;
--   3) outro usuário autenticado não lê dados do dono, nem passando p_user_id do dono.
BEGIN;

SELECT set_config('rls.user_b', :'user_b', true);
SELECT set_config('rls.owner', (SELECT id::text FROM public.profiles ORDER BY id LIMIT 1), true);

INSERT INTO public.contacts (first_name, last_name, user_id)
VALUES ('Zeferino', 'Buscasemantica', current_setting('rls.owner')::uuid);

INSERT INTO public.companies (nome_crm, user_id)
VALUES ('Zeferino Buscasemantica Ltda', current_setting('rls.owner')::uuid);

CREATE FUNCTION pg_temp.act_as(_uid text) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', _uid, true),
         set_config('request.jwt.claims', json_build_object('sub', _uid, 'role', 'authenticated')::text, true);
$$;

\echo 'TEST: authenticated executa, anon não, e a de contato filtra por p_user_id'
DO $$
DECLARE bad text;
BEGIN
  SELECT string_agg(p.oid::regprocedure::text, ', ') INTO bad
  FROM pg_proc p
  WHERE p.pronamespace = 'public'::regnamespace
    AND p.proname IN ('search_contacts_semantic', 'search_companies_semantic', 'search_interactions_semantic')
    AND (has_function_privilege('anon', p.oid, 'EXECUTE')
         OR NOT has_function_privilege('authenticated', p.oid, 'EXECUTE'));
  IF bad IS NOT NULL THEN
    RAISE EXCEPTION 'busca semântica fora do contrato: %', bad;
  END IF;
  IF (SELECT count(*) FROM pg_proc
      WHERE pronamespace = 'public'::regnamespace
        AND proname IN ('search_contacts_semantic', 'search_companies_semantic', 'search_interactions_semantic')) <> 3 THEN
    RAISE EXCEPTION 'esperava exatamente as 3 funções search_*_semantic';
  END IF;
END $$;

\echo 'TEST: dono encontra o próprio contato e a própria empresa'
SELECT pg_temp.act_as(current_setting('rls.owner'));
SET LOCAL ROLE authenticated;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.search_contacts_semantic(current_setting('rls.owner')::uuid, 'zeferino buscasemantica')) THEN
    RAISE EXCEPTION 'dono não achou o próprio contato';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.search_companies_semantic(current_setting('rls.owner')::uuid, 'zeferino buscasemantica')) THEN
    RAISE EXCEPTION 'dono não achou a própria empresa';
  END IF;
  PERFORM 1 FROM public.search_interactions_semantic(current_setting('rls.owner')::uuid, 'zeferino buscasemantica');
END $$;
RESET ROLE;

\echo 'TEST: outro usuário não lê dados do dono, nem com o p_user_id do dono'
SELECT pg_temp.act_as(current_setting('rls.user_b'));
SET LOCAL ROLE authenticated;
DO $$
DECLARE n integer;
BEGIN
  SELECT count(*) INTO n FROM public.search_contacts_semantic(current_setting('rls.owner')::uuid, 'zeferino buscasemantica');
  IF n <> 0 THEN RAISE EXCEPTION 'user_b leu % contato(s) do dono por p_user_id', n; END IF;
  SELECT count(*) INTO n FROM public.search_companies_semantic(current_setting('rls.owner')::uuid, 'zeferino buscasemantica');
  IF n <> 0 THEN RAISE EXCEPTION 'user_b leu % empresa(s) do dono por p_user_id', n; END IF;
  SELECT count(*) INTO n FROM public.search_contacts_semantic(current_setting('rls.user_b')::uuid, 'zeferino buscasemantica');
  IF n <> 0 THEN RAISE EXCEPTION 'user_b viu % contato(s) do dono pela própria busca', n; END IF;
  SELECT count(*) INTO n FROM public.search_companies_semantic(current_setting('rls.user_b')::uuid, 'zeferino buscasemantica');
  IF n <> 0 THEN RAISE EXCEPTION 'user_b viu % empresa(s) do dono pela própria busca', n; END IF;
END $$;
RESET ROLE;

ROLLBACK;
