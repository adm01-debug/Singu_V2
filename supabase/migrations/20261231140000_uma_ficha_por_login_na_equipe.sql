-- Uma ficha de equipe (public.users) por login. O login chega à ficha por dois caminhos: profiles.bitrix_user_id e o e-mail.
-- Quando os dois apontam para fichas diferentes, a carteira fica numa e a tela abre a outra.
--
--   1. A ficha repetida sai de vendedor, é desativada e solta o e-mail; vale a que está ligada ao login (profiles.bitrix_user_id).
--   2. Conta de teste sai de vendedor ativo, com o perfil dela.
--   3. Conta de função que nunca entrou sai de vendedor até alguém confirmar.
--   4. Daqui em diante, login que já tem ficha não ganha outra, e um e-mail só existe em uma ficha.
-- Nada se apaga: o valor de antes fica em equipe_trilha, e a volta sai dela.

SET lock_timeout TO '5s';

CREATE TABLE IF NOT EXISTS public.equipe_trilha (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tabela text NOT NULL CONSTRAINT equipe_trilha_tabela_valida CHECK (tabela IN ('users', 'profiles')),
  registro text NOT NULL,
  antes jsonb NOT NULL,
  motivo text NOT NULL,
  origem text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.equipe_trilha IS 'Campos que uma correção mudou em uma ficha ou perfil da equipe, como estavam antes. Só o banco escreve; nada se apaga.';
ALTER TABLE public.equipe_trilha ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.equipe_trilha FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.equipe_trilha TO authenticated;
GRANT SELECT, INSERT ON TABLE public.equipe_trilha TO service_role;
DROP POLICY IF EXISTS equipe_trilha_admin ON public.equipe_trilha;
CREATE POLICY equipe_trilha_admin ON public.equipe_trilha FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)));
DROP POLICY IF EXISTS equipe_trilha_servico ON public.equipe_trilha;
CREATE POLICY equipe_trilha_servico ON public.equipe_trilha FOR ALL TO service_role USING (true) WITH CHECK (true);

DO $corrige$
DECLARE
  c_origem constant text := '20261231140000';
  r record;
BEGIN
  -- 1. A ficha achada pelo e-mail não é a que está ligada ao login. Só mexe em ficha sem cliente na carteira.
  FOR r IN SELECT u.id, p.bitrix_user_id AS fica,
                  jsonb_build_object('email', u.email, 'is_active', u.is_active, 'is_vendedor', u.is_vendedor,
                    'participa_rodizio_closer', u.participa_rodizio_closer, 'participa_rodizio_sdr', u.participa_rodizio_sdr) AS antes
             FROM public.users u JOIN public.profiles p ON lower(btrim(p.email)) = lower(btrim(u.email))
            WHERE p.bitrix_user_id IS NOT NULL AND p.bitrix_user_id <> u.id
              AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.vendedor_id = u.id OR c.sdr_id = u.id)
              AND NOT EXISTS (SELECT 1 FROM public.customer_ownership_history h WHERE h.vendedor_id = u.id)
            FOR UPDATE OF u
  LOOP
    INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem) VALUES ('users', r.id::text, r.antes, 'repete a ficha ' || r.fica, c_origem);
    UPDATE public.users SET is_active = false, is_vendedor = false, participa_rodizio_closer = false, participa_rodizio_sdr = false, email = NULL WHERE id = r.id;
  END LOOP;

  -- 2. e 3. Fichas criadas em 27/12/2026 só pelo e-mail do login, sem ligação e sem cliente. Quem já foi confirmado ou ligado fica como está.
  FOR r IN SELECT u.id, u.id = 85 AS teste, p.id AS perfil, jsonb_build_object('is_active', p.is_active) AS perfil_antes,
                  jsonb_build_object('email', u.email, 'is_active', u.is_active, 'is_vendedor', u.is_vendedor,
                    'participa_rodizio_closer', u.participa_rodizio_closer, 'participa_rodizio_sdr', u.participa_rodizio_sdr) AS antes
             FROM public.users u JOIN public.profiles p ON lower(btrim(p.email)) = lower(btrim(u.email)) AND p.bitrix_user_id IS NULL
             JOIN auth.users a ON a.id = p.id AND a.last_sign_in_at IS NULL
            WHERE u.id IN (81, 85, 87, 88) AND u.is_vendedor AND u.created_at >= '2026-12-27' AND u.created_at < '2026-12-28'
              AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.vendedor_id = u.id OR c.sdr_id = u.id)
            FOR UPDATE OF u, p
  LOOP
    INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)
    VALUES ('users', r.id::text, r.antes, CASE WHEN r.teste THEN 'conta de teste' ELSE 'conta de função que nunca entrou: confirmar quem usa' END, c_origem);
    UPDATE public.users SET is_vendedor = false, is_active = is_active AND NOT r.teste WHERE id = r.id;
    IF r.teste THEN
      INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)
      VALUES ('profiles', r.perfil::text, r.perfil_antes, 'conta de teste', c_origem);
      UPDATE public.profiles SET is_active = false WHERE id = r.perfil;
    END IF;
  END LOOP;
END $corrige$;

-- 4. Trava. O cadastro do login continua entrando: handle_new_user trata a recusa da ficha como aviso.
CREATE UNIQUE INDEX IF NOT EXISTS uq_users_email ON public.users (lower(btrim(email))) WHERE nullif(btrim(email), '') IS NOT NULL;

-- Sem DEFINER: só administrador e servidor gravam em users, e os dois leem profiles; users é legível por toda a equipe.
CREATE OR REPLACE FUNCTION public.fn_equipe_uma_ficha_por_login()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_ficha integer;
BEGIN
  IF TG_TABLE_NAME = 'users' THEN
    SELECT p.bitrix_user_id INTO v_ficha FROM public.profiles p
     WHERE lower(btrim(p.email)) = lower(btrim(NEW.email)) AND p.bitrix_user_id IS NOT NULL AND p.bitrix_user_id <> NEW.id LIMIT 1;
  ELSE
    SELECT u.id INTO v_ficha FROM public.users u WHERE lower(btrim(u.email)) = lower(btrim(NEW.email)) AND u.id <> NEW.bitrix_user_id LIMIT 1;
    -- Todo login novo ganha uma ficha vazia. Ligar a pessoa à ficha antiga dela solta a vazia; ficha em uso, quem decide é gente.
    IF v_ficha IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_ficha AND (u.is_vendedor OR u.is_sdr OR u.participa_rodizio_closer OR u.participa_rodizio_sdr))
       AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.vendedor_id = v_ficha OR c.sdr_id = v_ficha)
       AND NOT EXISTS (SELECT 1 FROM public.customer_ownership_history h WHERE h.vendedor_id = v_ficha) THEN
      INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)
      SELECT 'users', u.id::text, jsonb_build_object('email', u.email, 'is_active', u.is_active), 'ficha vazia do login: vale a ficha ' || NEW.bitrix_user_id, 'ligacao' FROM public.users u WHERE u.id = v_ficha;
      UPDATE public.users SET email = NULL, is_active = false WHERE id = v_ficha;
      v_ficha := NULL;
    END IF;
  END IF;
  IF v_ficha IS NOT NULL THEN
    RAISE EXCEPTION 'Este login já tem a ficha % na equipe. Use essa ficha, ou solte antes o e-mail dela.', v_ficha USING ERRCODE = 'unique_violation';
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_equipe_uma_ficha_por_login() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_equipe_uma_ficha_por_login() TO service_role;
DROP TRIGGER IF EXISTS trg_users_uma_ficha_por_login ON public.users;
CREATE TRIGGER trg_users_uma_ficha_por_login BEFORE INSERT OR UPDATE OF email ON public.users
  FOR EACH ROW WHEN (NEW.email IS NOT NULL) EXECUTE FUNCTION public.fn_equipe_uma_ficha_por_login();
DROP TRIGGER IF EXISTS trg_profiles_uma_ficha_por_login ON public.profiles;
CREATE TRIGGER trg_profiles_uma_ficha_por_login BEFORE INSERT OR UPDATE OF bitrix_user_id ON public.profiles
  FOR EACH ROW WHEN (NEW.bitrix_user_id IS NOT NULL) EXECUTE FUNCTION public.fn_equipe_uma_ficha_por_login();

RESET lock_timeout;

-- DOWN MIGRATION (manual; a trilha fica. updated_at das fichas e do perfil não volta):
-- DROP TRIGGER IF EXISTS trg_profiles_uma_ficha_por_login ON public.profiles;
-- DROP TRIGGER IF EXISTS trg_users_uma_ficha_por_login ON public.users;
-- DROP FUNCTION IF EXISTS public.fn_equipe_uma_ficha_por_login();
-- DROP INDEX IF EXISTS public.uq_users_email;
-- UPDATE public.users u SET email = t.antes->>'email', is_active = (t.antes->>'is_active')::boolean, is_vendedor = (t.antes->>'is_vendedor')::boolean,
--        participa_rodizio_closer = (t.antes->>'participa_rodizio_closer')::boolean, participa_rodizio_sdr = (t.antes->>'participa_rodizio_sdr')::boolean
--   FROM public.equipe_trilha t WHERE t.tabela = 'users' AND t.registro = u.id::text AND t.origem = '20261231140000';
-- UPDATE public.profiles p SET is_active = (t.antes->>'is_active')::boolean
--   FROM public.equipe_trilha t WHERE t.tabela = 'profiles' AND t.registro = p.id::text AND t.origem = '20261231140000';
