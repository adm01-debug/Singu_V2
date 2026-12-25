-- Contato sem empresa NAO pode ser tratado como "empresa reprovada".
-- A policy contacts_reprovada_ic_restrita e RESTRICTIVE: qualquer NULL que ela devolva
-- bloqueia o INSERT inteiro. fn_empresa_reprovada_ic(NULL) precisa ser false, senao
-- todo contato avulso (sem company_id) e recusado na criacao.
SELECT (to_regprocedure('public.fn_empresa_reprovada_ic(uuid)') IS NOT NULL) AS rls_target_present \gset
\if :rls_target_present

DO $$
BEGIN
  ASSERT public.fn_empresa_reprovada_ic(NULL) IS FALSE,
    'contato sem empresa foi classificado como empresa reprovada: insert avulso bloqueado';
  ASSERT public.fn_empresa_reprovada_ic('00000000-0000-0000-0000-000000000000'::uuid) IS FALSE,
    'empresa inexistente foi classificada como reprovada';
END $$;

-- A RESTRICTIVE vale para authenticated: o insert do proprio vendedor, sem empresa,
-- precisa passar. Se a funcao voltar invertida este bloco falha.
DO $$
DECLARE
  -- Usuario de prova do banco alvo, nao um UUID fixo: o CI aplica as migrations num
  -- PostgreSQL vazio, onde ids de producao nao existem.
  _uid uuid := (SELECT id FROM auth.users ORDER BY created_at LIMIT 1);
BEGIN
  PERFORM set_config('request.jwt.claims', json_build_object('sub', _uid, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;
  INSERT INTO public.contacts (first_name, last_name, user_id)
  VALUES ('Fixture', 'SemEmpresa', _uid);
  RESET ROLE;
EXCEPTION WHEN insufficient_privilege THEN
  RESET ROLE;
  RAISE EXCEPTION 'insert de contato sem empresa bloqueado pela RESTRICTIVE de IC';
END $$;
-- O INSERT acima e desfeito pelo ROLLBACK TO SAVEPOINT que o gate emite apos cada fixture.

\else
\echo 'SKIP: public.fn_empresa_reprovada_ic(uuid) ausente no banco alvo'
\endif
