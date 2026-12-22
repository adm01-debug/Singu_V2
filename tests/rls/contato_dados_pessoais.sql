-- Contrato de dados pessoais do contato: formacao academica, historico profissional e
-- religiao (dado sensivel, LGPD art. 11).
-- Invariantes:
--   1. o dono da carteira le e escreve as tres tabelas do seu contato;
--   2. religiao nao existe sem consentimento (data + forma) - o CHECK barra;
--   3. outro vendedor nao ve formacao, historico nem religiao do contato alheio;
--   4. contato excluido (soft delete) deixa de expor as tres tabelas.
\set ON_ERROR_STOP on

BEGIN;
SELECT set_config('rls.dp_owner', :'user_a', true);
SELECT set_config('rls.dp_outro', :'user_b', true);
INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
  ('DOMINIOS_SIGNUP_PERMITIDOS', 'rls.example.invalid', 'Fixture: conta de prova do gate de RLS')
ON CONFLICT (chave) DO UPDATE SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'rls.example.invalid');

-- A trava de user_id (A4-016) exige conta em auth.users e o cadastro por dominio precisa do
-- dominio da fixture liberado: a conta de prova so existia no banco descartavel, nunca em producao.
INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES
  (:'user_a'::uuid, 'user-a@rls.example.invalid', '{"first_name":"Prova","last_name":"A"}'),
  (:'user_b'::uuid, 'user-b@rls.example.invalid', '{"first_name":"Prova","last_name":"B"}')
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.contacts (user_id, first_name)
VALUES (:'user_a'::uuid, 'Contrato dados pessoais')
RETURNING set_config('rls.dp_contact', id::text, true);

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', :'user_a', true);
DO $test$
DECLARE
  uid uuid := current_setting('rls.dp_owner')::uuid;
  cid uuid := current_setting('rls.dp_contact')::uuid;
  sem_consentimento boolean := false;
BEGIN
  INSERT INTO public.contact_education (user_id, contact_id, level, course, institution, source, source_url, source_date)
  VALUES (uid, cid, 'graduacao', 'Administracao', 'USP', 'linkedin', 'https://linkedin.com/in/x', current_date);
  IF (SELECT count(*) FROM public.contact_education WHERE contact_id = cid) <> 1 THEN
    RAISE EXCEPTION 'Dono da carteira nao conseguiu registrar formacao';
  END IF;

  INSERT INTO public.contact_professional_history (user_id, contact_id, company_name, role_title, start_date, is_current, source)
  VALUES (uid, cid, 'Promo Brindes', 'Comprador', current_date - 400, true, 'manual');
  IF (SELECT count(*) FROM public.contact_professional_history WHERE contact_id = cid) <> 1 THEN
    RAISE EXCEPTION 'Dono da carteira nao conseguiu registrar historico profissional';
  END IF;

  BEGIN
    INSERT INTO public.contact_sensitive_personal_data (contact_id, user_id, religiao)
    VALUES (cid, uid, 'Catolica');
  EXCEPTION WHEN check_violation THEN sem_consentimento := true;
  END;
  IF NOT sem_consentimento THEN
    RAISE EXCEPTION 'Religiao foi gravada sem consentimento (LGPD art. 11)';
  END IF;

  INSERT INTO public.contact_sensitive_personal_data
    (contact_id, user_id, religiao, religiao_consentimento_em, religiao_consentimento_forma)
  VALUES (cid, uid, 'Catolica', now(), 'verbal');
  IF (SELECT count(*) FROM public.contact_sensitive_personal_data WHERE contact_id = cid) <> 1 THEN
    RAISE EXCEPTION 'Dono da carteira nao conseguiu registrar religiao com consentimento';
  END IF;
END;
$test$;

SELECT set_config('request.jwt.claim.sub', :'user_b', true);
DO $test$
DECLARE
  cid uuid := current_setting('rls.dp_contact')::uuid;
BEGIN
  IF (SELECT count(*) FROM public.contact_education WHERE contact_id = cid) <> 0 THEN
    RAISE EXCEPTION 'Outro vendedor leu a formacao do contato alheio';
  END IF;
  IF (SELECT count(*) FROM public.contact_professional_history WHERE contact_id = cid) <> 0 THEN
    RAISE EXCEPTION 'Outro vendedor leu o historico profissional do contato alheio';
  END IF;
  IF (SELECT count(*) FROM public.contact_sensitive_personal_data WHERE contact_id = cid) <> 0 THEN
    RAISE EXCEPTION 'Outro vendedor leu a religiao do contato alheio';
  END IF;
END;
$test$;
RESET ROLE;

-- Soft delete do contato esconde as tres tabelas do proprio dono (mesma regra de contact_relatives).
UPDATE public.contacts SET deleted_at = now() WHERE id = current_setting('rls.dp_contact')::uuid;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', :'user_a', true);
DO $test$
DECLARE
  cid uuid := current_setting('rls.dp_contact')::uuid;
BEGIN
  IF (SELECT count(*) FROM public.contact_education WHERE contact_id = cid) <> 0
     OR (SELECT count(*) FROM public.contact_professional_history WHERE contact_id = cid) <> 0
     OR (SELECT count(*) FROM public.contact_sensitive_personal_data WHERE contact_id = cid) <> 0 THEN
    RAISE EXCEPTION 'Contato excluido continuou expondo dados pessoais';
  END IF;
END;
$test$;
RESET ROLE;

SELECT 'contato_dados_pessoais: OK' AS result;
ROLLBACK;
