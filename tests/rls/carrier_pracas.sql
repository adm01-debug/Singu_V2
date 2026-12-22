-- Contrato de pracas de transportadora (regras do dono, 06/12/2026).
-- Invariantes:
--   1. o dono da empresa cadastra e le pracas da sua transportadora;
--   2. praca MANUAL vence: cadastro automatico da mesma praca nao sobrescreve o manual;
--   3. praca automatica nasce com conferida = false; manual nasce conferida;
--   4. os arrays legados de carriers (cidades_atendidas / estados_atendidos) refletem as pracas;
--   5. outro vendedor nao ve as pracas da transportadora alheia.
\set ON_ERROR_STOP on

BEGIN;
SELECT set_config('rls.cp_owner', :'user_a', true);
SELECT set_config('rls.cp_outro', :'user_b', true);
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
VALUES (:'user_a'::uuid, 'Contrato pracas transportadora')
RETURNING set_config('rls.cp_company', id::text, true);
INSERT INTO public.carriers (company_id, tipo_transporte)
VALUES (current_setting('rls.cp_company')::uuid, 'rodoviario')
RETURNING set_config('rls.cp_carrier', id::text, true);

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', :'user_a', true);
DO $test$
DECLARE
  car uuid := current_setting('rls.cp_carrier')::uuid;
  manual_conferida boolean;
BEGIN
  INSERT INTO public.carrier_pracas (carrier_id, uf, cidade, origem)
  VALUES (car, 'SP', 'Campinas', 'manual');

  SELECT conferida INTO manual_conferida
    FROM public.carrier_pracas WHERE carrier_id = car AND cidade = 'Campinas';
  IF NOT COALESCE(manual_conferida, false) THEN
    RAISE EXCEPTION 'Praca manual nao nasceu conferida';
  END IF;

  -- Automatico tentando a mesma praca: deve ser ignorado (manual vence).
  INSERT INTO public.carrier_pracas (carrier_id, uf, cidade, origem, prazo_dias)
  VALUES (car, 'SP', 'campinas ', 'raspagem', 9);

  IF (SELECT count(*) FROM public.carrier_pracas WHERE carrier_id = car) <> 1 THEN
    RAISE EXCEPTION 'Praca automatica duplicou ou sobrescreveu a manual';
  END IF;
  IF (SELECT origem FROM public.carrier_pracas WHERE carrier_id = car AND lower(cidade) = 'campinas') <> 'manual' THEN
    RAISE EXCEPTION 'Praca manual foi sobrescrita pelo automatico';
  END IF;
  IF (SELECT prazo_dias FROM public.carrier_pracas WHERE carrier_id = car AND lower(cidade) = 'campinas') IS NOT NULL THEN
    RAISE EXCEPTION 'Prazo do automatico entrou por cima da praca manual';
  END IF;

  -- Automatico em praca nova: entra, mas pendente de conferencia.
  INSERT INTO public.carrier_pracas (carrier_id, uf, cidade, origem, prazo_dias)
  VALUES (car, 'MG', 'Uberlandia', 'api', 5);
  IF (SELECT conferida FROM public.carrier_pracas WHERE carrier_id = car AND cidade = 'Uberlandia') THEN
    RAISE EXCEPTION 'Praca automatica entrou como conferida';
  END IF;

  -- Manual sobre automatico existente: assume a praca.
  INSERT INTO public.carrier_pracas (carrier_id, uf, cidade, origem, prazo_dias)
  VALUES (car, 'MG', 'Uberlandia', 'manual', 3);
  IF (SELECT count(*) FROM public.carrier_pracas WHERE carrier_id = car AND lower(cidade) = 'uberlandia') <> 1 THEN
    RAISE EXCEPTION 'Manual sobre automatico criou praca duplicada';
  END IF;
  IF (SELECT origem FROM public.carrier_pracas WHERE carrier_id = car AND cidade = 'Uberlandia') <> 'manual' THEN
    RAISE EXCEPTION 'Manual nao assumiu a praca automatica';
  END IF;

  -- Arrays legados espelham as pracas atendidas.
  IF NOT (SELECT 'Campinas/SP' = ANY (cidades_atendidas) AND 'Uberlandia/MG' = ANY (cidades_atendidas)
            FROM public.carriers WHERE id = car) THEN
    RAISE EXCEPTION 'carriers.cidades_atendidas nao espelhou as pracas';
  END IF;
  IF NOT (SELECT 'MG' = ANY (estados_atendidos) AND 'SP' = ANY (estados_atendidos)
            FROM public.carriers WHERE id = car) THEN
    RAISE EXCEPTION 'carriers.estados_atendidos nao espelhou as pracas';
  END IF;
END;
$test$;

SELECT set_config('request.jwt.claim.sub', :'user_b', true);
DO $test$
DECLARE
  car uuid := current_setting('rls.cp_carrier')::uuid;
BEGIN
  IF (SELECT count(*) FROM public.carrier_pracas WHERE carrier_id = car) <> 0 THEN
    RAISE EXCEPTION 'Outro vendedor leu as pracas da transportadora alheia';
  END IF;
END;
$test$;
RESET ROLE;

SELECT 'carrier_pracas: OK' AS result;
ROLLBACK;
