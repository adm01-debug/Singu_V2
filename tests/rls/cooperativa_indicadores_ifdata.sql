-- Contrato do Bureau de cooperativas (regras do dono, 06/12/2026).
-- Invariantes:
--   1. qualquer usuario autenticado le os indicadores oficiais (dado publico do Banco Central);
--   2. so o dono da carteira da empresa registra indicador;
--   3. data-base fora de fechamento de trimestre e barrada;
--   4. historico append-only: UPDATE e DELETE sao bloqueados (ninguem sobrescreve trimestre anterior);
--   5. a view de indicador vigente devolve a maior revisao de cada data-base.
\set ON_ERROR_STOP on

BEGIN;
SELECT set_config('rls.ci_owner', :'user_a', true);
SELECT set_config('rls.ci_outro', :'user_b', true);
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
VALUES (:'user_a'::uuid, 'Contrato bureau cooperativa')
RETURNING set_config('rls.ci_company', id::text, true);

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', :'user_a', true);
DO $test$
DECLARE
  co uuid := current_setting('rls.ci_company')::uuid;
  barrado boolean := false;
BEGIN
  INSERT INTO public.cooperativa_indicadores_ifdata
    (company_id, data_base, ranking, ativo_total, carteira_credito, depositos,
     patrimonio_liquido, indice_basileia, numero_associados, numero_pas, fonte)
  VALUES (co, date '2026-09-30', 12, 1500000000.00, 900000000.00, 400000000.00,
          180000000.00, 18.4500, 45000, 62, 'bcb_ifdata');

  -- Revisao de correcao do mesmo trimestre: permitida e preserva a anterior.
  INSERT INTO public.cooperativa_indicadores_ifdata
    (company_id, data_base, revisao, ativo_total, fonte, fonte_url)
  VALUES (co, date '2026-09-30', 2, 1510000000.00, 'bcb_ifdata', 'https://www.bcb.gov.br/ifdata');

  IF (SELECT count(*) FROM public.cooperativa_indicadores_ifdata WHERE company_id = co) <> 2 THEN
    RAISE EXCEPTION 'Historico trimestral nao guardou publicacao e revisao';
  END IF;

  IF (SELECT ativo_total FROM public.vw_cooperativa_indicadores_atual
       WHERE company_id = co AND data_base = date '2026-09-30') <> 1510000000.00 THEN
    RAISE EXCEPTION 'View de indicador vigente nao trouxe a maior revisao';
  END IF;

  -- Data-base fora de trimestre.
  BEGIN
    INSERT INTO public.cooperativa_indicadores_ifdata (company_id, data_base)
    VALUES (co, date '2026-10-15');
  EXCEPTION WHEN check_violation THEN barrado := true;
  END;
  IF NOT barrado THEN
    RAISE EXCEPTION 'Data-base fora de fechamento de trimestre foi aceita';
  END IF;

  -- Append-only: sem UPDATE.
  barrado := false;
  BEGIN
    UPDATE public.cooperativa_indicadores_ifdata
       SET ativo_total = 0 WHERE company_id = co AND data_base = date '2026-09-30';
  EXCEPTION WHEN insufficient_privilege OR check_violation THEN barrado := true;
  END;
  IF NOT barrado THEN
    RAISE EXCEPTION 'Trimestre anterior foi sobrescrito (UPDATE permitido)';
  END IF;

  -- Append-only: sem DELETE.
  barrado := false;
  BEGIN
    DELETE FROM public.cooperativa_indicadores_ifdata WHERE company_id = co;
  EXCEPTION WHEN insufficient_privilege OR check_violation THEN barrado := true;
  END;
  IF NOT barrado THEN
    RAISE EXCEPTION 'Historico trimestral foi apagado (DELETE permitido)';
  END IF;
END;
$test$;

SELECT set_config('request.jwt.claim.sub', :'user_b', true);
DO $test$
DECLARE
  co uuid := current_setting('rls.ci_company')::uuid;
  barrado boolean := false;
BEGIN
  -- Leitura: dado publico oficial, todo autenticado ve.
  IF (SELECT count(*) FROM public.cooperativa_indicadores_ifdata WHERE company_id = co) = 0 THEN
    RAISE EXCEPTION 'Usuario autenticado nao le os indicadores publicos do Bureau';
  END IF;

  -- Escrita: nao e dono da carteira, nao registra.
  BEGIN
    INSERT INTO public.cooperativa_indicadores_ifdata (company_id, data_base, ativo_total)
    VALUES (co, date '2026-06-30', 1.00);
  EXCEPTION WHEN insufficient_privilege THEN barrado := true;
  END;
  IF NOT barrado THEN
    RAISE EXCEPTION 'Outro vendedor registrou indicador na empresa alheia';
  END IF;
END;
$test$;
RESET ROLE;

SELECT 'cooperativa_indicadores_ifdata: OK' AS result;
ROLLBACK;
