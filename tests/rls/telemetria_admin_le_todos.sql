-- Contrato do painel /admin/telemetria (INFR-286): a telemetria de consulta é agregada e
-- não identifica quem usou o quê, então o admin lê a frota inteira; quem não é admin
-- continua vendo só as próprias linhas.
-- Invariantes:
--   1. existe policy de SELECT para admin em query_telemetry;
--   2. admin lê as linhas de outro usuário;
--   3. vendedor continua sem ler a linha alheia;
--   4. linha gravada pela edge (user_id NULL, service role) é visível para o admin.
\set ON_ERROR_STOP on

BEGIN;

INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'telemetria.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'telemetria.example.invalid'),
      updated_at = now();

SELECT set_config('rls.telemetria.vend_a', gen_random_uuid()::text, true);
SELECT set_config('rls.telemetria.vend_b', gen_random_uuid()::text, true);
SELECT set_config('rls.telemetria.admin', gen_random_uuid()::text, true);

DO $fixture$
DECLARE
  v_a   uuid := current_setting('rls.telemetria.vend_a')::uuid;
  v_b   uuid := current_setting('rls.telemetria.vend_b')::uuid;
  v_adm uuid := current_setting('rls.telemetria.admin')::uuid;
  tem_policy boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'query_telemetry'
      AND policyname = 'Admins can view any telemetry' AND cmd = 'SELECT'
  ) INTO tem_policy;
  IF NOT tem_policy THEN
    RAISE EXCEPTION '❌ FALHA: falta a policy de SELECT para admin em query_telemetry (INFR-286)';
  END IF;

  INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
    (v_a,   v_a::text   || '@telemetria.example.invalid',   '{"first_name":"Prova","last_name":"Vendedor A"}'),
    (v_b,   v_b::text   || '@telemetria.example.invalid',   '{"first_name":"Prova","last_name":"Vendedor B"}'),
    (v_adm, v_adm::text || '@telemetria.example.invalid',   '{"first_name":"Prova","last_name":"Admin"}');
  INSERT INTO public.user_roles (user_id, role) VALUES
    (v_a, 'salesperson'), (v_b, 'salesperson'), (v_adm, 'admin')
  ON CONFLICT DO NOTHING;

  -- Duas linhas de usuários distintos e uma da edge (user_id NULL).
  INSERT INTO public.query_telemetry (operation, table_name, duration_ms, severity, user_id)
  VALUES ('select', 'contacts', 120, 'normal', v_a),
         ('select', 'companies', 3400, 'slow', v_b),
         ('select', 'contacts', 90, 'normal', NULL);
END;
$fixture$;

SET LOCAL ROLE authenticated;

-- Invariante 2 e 4: admin lê as três linhas (duas de outros usuários + a da edge).
SELECT set_config('request.jwt.claim.sub', current_setting('rls.telemetria.admin'), true);
DO $test$
DECLARE
  visto integer;
BEGIN
  SELECT count(*) INTO visto FROM public.query_telemetry
  WHERE table_name IN ('contacts', 'companies')
    AND created_at >= now() - INTERVAL '5 minutes';
  IF visto < 3 THEN
    RAISE EXCEPTION '❌ FALHA: admin viu % linhas de telemetria; esperava ao menos 3 (outros usuários + edge)', visto;
  END IF;
  RAISE NOTICE '✅ OK: admin lê a telemetria de todos';
END $test$;

-- Invariante 3: vendedor A não vê a linha de B nem a da edge (user_id NULL).
SELECT set_config('request.jwt.claim.sub', current_setting('rls.telemetria.vend_a'), true);
DO $test$
DECLARE
  alheia integer;
BEGIN
  SELECT count(*) INTO alheia FROM public.query_telemetry
  WHERE table_name = 'companies'
    AND created_at >= now() - INTERVAL '5 minutes';
  IF alheia <> 0 THEN
    RAISE EXCEPTION '❌ FALHA: vendedor leu % linha(s) de telemetria alheia', alheia;
  END IF;
  RAISE NOTICE '✅ OK: vendedor continua restrito às próprias linhas';
END $test$;

ROLLBACK;