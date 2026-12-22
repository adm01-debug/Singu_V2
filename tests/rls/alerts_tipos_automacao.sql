-- BANC-083 (CORE-004): alerts_type_check precisa aceitar o tipo 'automation',
-- que o automation-runner grava quando a regra executa a ação create_alert
-- (supabase/functions/_shared/automation-runner.ts:230). Antes de
-- 20261222120000 o insert falhava com 23514 e o alerta nunca existia.
-- Roda em transação revertida.
BEGIN;

INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'alerts.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'alerts.example.invalid'),
      updated_at = now();

INSERT INTO auth.users(id, email, raw_user_meta_data)
VALUES ('00000000-0000-0000-0000-0000000000a1', 'alerts-a1@alerts.example.invalid',
        '{"first_name":"Prova","last_name":"Alerta"}');

\echo 'TEST: alerta de automação é aceito e fica visível só para o dono'
DO $alerta$
DECLARE
  dono uuid := '00000000-0000-0000-0000-0000000000a1';
  alerta_id uuid;
  visto integer;
BEGIN
  INSERT INTO public.alerts (user_id, type, title, message, priority, status)
  VALUES (dono, 'automation', 'Automação: cadência vencida', 'Automação: cadência vencida', 'medium', 'pending')
  RETURNING id INTO alerta_id;

  IF alerta_id IS NULL THEN
    RAISE EXCEPTION '❌ FALHA: alerta de automação não foi gravado';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', dono::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', dono, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO visto FROM public.alerts WHERE id = alerta_id;
  IF visto <> 1 THEN
    RAISE EXCEPTION '❌ FALHA: o dono não lê o próprio alerta de automação (linhas: %)', visto;
  END IF;
  RAISE NOTICE '✅ OK: tipo automation aceito pelo CHECK e lido pelo dono';
END $alerta$;

\echo 'TEST: tipo fora do vocabulário continua recusado'
DO $invalido$
BEGIN
  BEGIN
    INSERT INTO public.alerts (user_id, type, title, message)
    VALUES ('00000000-0000-0000-0000-0000000000a1', 'tipo_que_nao_existe', 'x', 'x');
    RAISE EXCEPTION '❌ FALHA: CHECK aceitou tipo fora do vocabulário';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE '✅ OK: tipo fora do vocabulário recusado com 23514';
  END;
END $invalido$;

ROLLBACK;
