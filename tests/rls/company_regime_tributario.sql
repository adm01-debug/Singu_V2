-- Contrato do regime tributario por ano-base (regras do dono, 06/12/2026).
-- Invariantes:
--   1. o dono da carteira registra regime por ano-base e nao pode repetir o mesmo ano;
--   2. companies.regime_tributario espelha o regime do ano-base MAIS RECENTE;
--   3. regime fora da lista oficial (MEI, Simples, Presumido, Real, Arbitrado, Imune/Isenta) e barrado;
--   4. outro vendedor nao ve o regime da empresa alheia;
--   5. apagar o ano-base mais recente devolve o espelho para o ano anterior.
\set ON_ERROR_STOP on

BEGIN;
SELECT set_config('rls.rt_owner', :'user_a', true);
SELECT set_config('rls.rt_outro', :'user_b', true);
INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
  ('DOMINIOS_SIGNUP_PERMITIDOS', 'rls.example.invalid', 'Fixture: conta de prova do gate de RLS')
ON CONFLICT (chave) DO UPDATE SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'rls.example.invalid');

-- A trava de user_id (A4-016) exige conta em auth.users e o cadastro por dominio precisa do
-- dominio da fixture liberado: a conta de prova so existia no banco descartavel, nunca em producao.
INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
  (:'user_a'::uuid, 'user-a@rls.example.invalid', '{"first_name":"Prova","last_name":"A"}'),
  (:'user_b'::uuid, 'user-b@rls.example.invalid', '{"first_name":"Prova","last_name":"B"}')
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.companies (user_id, nome_crm)
VALUES (:'user_a'::uuid, 'Contrato regime tributario')
RETURNING set_config('rls.rt_company', id::text, true);

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', :'user_a', true);
DO $test$
DECLARE
  co uuid := current_setting('rls.rt_company')::uuid;
  barrado boolean := false;
BEGIN
  INSERT INTO public.company_regime_tributario (company_id, ano_base, regime, opcao_simples, fonte)
  VALUES (co, 2024, 'simples_nacional', true, 'receita_simples');

  INSERT INTO public.company_regime_tributario (company_id, ano_base, regime, fonte)
  VALUES (co, 2025, 'lucro_presumido', 'receita_regime');

  IF (SELECT count(*) FROM public.company_regime_tributario WHERE company_id = co) <> 2 THEN
    RAISE EXCEPTION 'Historico por ano-base nao guardou os dois exercicios';
  END IF;

  IF (SELECT regime_tributario FROM public.companies WHERE id = co) <> 'Lucro Presumido' THEN
    RAISE EXCEPTION 'companies.regime_tributario nao espelhou o ano-base mais recente';
  END IF;

  IF (SELECT regime FROM public.vw_company_regime_atual WHERE company_id = co) <> 'lucro_presumido' THEN
    RAISE EXCEPTION 'View de regime vigente nao trouxe o ano-base mais recente';
  END IF;

  -- Mesmo ano-base duas vezes: barrado.
  BEGIN
    INSERT INTO public.company_regime_tributario (company_id, ano_base, regime)
    VALUES (co, 2025, 'lucro_real');
  EXCEPTION WHEN unique_violation THEN barrado := true;
  END;
  IF NOT barrado THEN
    RAISE EXCEPTION 'Dois regimes para o mesmo ano-base foram aceitos';
  END IF;

  -- Regime fora da lista oficial: barrado.
  barrado := false;
  BEGIN
    INSERT INTO public.company_regime_tributario (company_id, ano_base, regime)
    VALUES (co, 2023, 'lucro_qualquer');
  EXCEPTION WHEN check_violation THEN barrado := true;
  END;
  IF NOT barrado THEN
    RAISE EXCEPTION 'Regime fora da lista oficial foi aceito';
  END IF;

  -- Apagar o ano-base mais recente devolve o espelho ao anterior.
  DELETE FROM public.company_regime_tributario WHERE company_id = co AND ano_base = 2025;
  IF (SELECT regime_tributario FROM public.companies WHERE id = co) <> 'Simples Nacional' THEN
    RAISE EXCEPTION 'Espelho nao voltou para o ano-base anterior apos apagar o mais recente';
  END IF;
END;
$test$;

SELECT set_config('request.jwt.claim.sub', :'user_b', true);
DO $test$
DECLARE
  co uuid := current_setting('rls.rt_company')::uuid;
BEGIN
  IF (SELECT count(*) FROM public.company_regime_tributario WHERE company_id = co) <> 0 THEN
    RAISE EXCEPTION 'Outro vendedor leu o regime tributario da empresa alheia';
  END IF;
END;
$test$;
RESET ROLE;

SELECT 'company_regime_tributario: OK' AS result;
ROLLBACK;
