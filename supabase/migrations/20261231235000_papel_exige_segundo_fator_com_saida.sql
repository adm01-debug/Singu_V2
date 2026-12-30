-- Dar ou mudar papel e permissão pede o segundo fator de quem está fazendo a alteração.
--
-- Substitui a 20261231149000 (que ficou no ramo claude/fix-papel-com-segundo-fator, nunca
-- aplicada), por três defeitos dela:
--   1. FOR EACH STATEMENT + BEFORE não enxerga mudança nenhuma. Com OLD/NEW nulos, a regra
--      "só quando o papel muda de verdade" era impossível de escrever: travava até INSERT em
--      tabela de permissão que não muda papel de ninguém.
--   2. Olhava só current_user = 'authenticated'. Quem chama via edge function com service_role
--      passava direto, então a proteção valia pouco e a exceção legítima era invisível.
--   3. Sem carimbo de "quando o segundo fator foi confirmado", toda alteração de papel exigia
--      a sessão estar em aal2 em algum lugar do front — e a tela não faz isso. Resultado: ninguém,
--      nem o dono, conseguia dar papel. Era o travamento sem saída.
--
-- Como funciona agora:
--   * A alteração real de papel (user_roles) e a alteração de permissão de papel
--     (role_permissions, permissions) exigem que a sessão tenha confirmado o segundo fator.
--   * A confirmação fica carimbada em public.segundo_fator_confirmado (user_id, confirmado_em)
--     por fn_registrar_segundo_fator(), que só roda depois que o Supabase Auth valida o código
--     (edge function com service_role). Vale 15 minutos, renovado a cada uso.
--   * Administrador que ainda não confirmou recebe uma recusa que diz o que fazer, não
--     "sem permissão".
--   * Sem login (service_role, migrations, servidor) segue livre: é o mesmo critério que as
--     outras guardas do banco usam.
--
-- Não muda quem pode: a RLS das três tabelas continua a mesma. Isto é só o segundo passo.

SET lock_timeout TO '5s';

CREATE TABLE IF NOT EXISTS public.segundo_fator_confirmado (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  confirmado_em timestamptz NOT NULL DEFAULT now(),
  valido_ate timestamptz NOT NULL DEFAULT now() + interval '15 minutes'
);

COMMENT ON TABLE public.segundo_fator_confirmado IS
  'Ultima confirmacao do segundo fator por usuario. Carimbada por fn_registrar_segundo_fator(); lida pela guarda de papel e permissao.';

ALTER TABLE public.segundo_fator_confirmado ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS segundo_fator_confirmado_le_o_proprio ON public.segundo_fator_confirmado;
CREATE POLICY segundo_fator_confirmado_le_o_proprio ON public.segundo_fator_confirmado
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

REVOKE ALL ON TABLE public.segundo_fator_confirmado FROM anon;
GRANT SELECT ON TABLE public.segundo_fator_confirmado TO authenticated;
GRANT ALL ON TABLE public.segundo_fator_confirmado TO service_role;

-- Quem já entrou com segundo fator nesta sessão JWT fica valendo sem precisar carimbar de novo.
CREATE OR REPLACE FUNCTION public.fn_segundo_fator_recente()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT coalesce(auth.jwt()->>'aal', '') = 'aal2'
      OR exists (
           SELECT 1
             FROM public.segundo_fator_confirmado c
            WHERE c.user_id = auth.uid()
              AND c.valido_ate > now()
         );
$fn$;

CREATE OR REPLACE FUNCTION public.fn_registrar_segundo_fator()
RETURNS timestamptz
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_user uuid := auth.uid();
  v_ate  timestamptz;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Sem usuario autenticado para registrar o segundo fator' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.segundo_fator_confirmado AS c (user_id, confirmado_em, valido_ate)
  VALUES (v_user, now(), now() + interval '15 minutes')
  ON CONFLICT (user_id) DO UPDATE
     SET confirmado_em = now(),
         valido_ate    = now() + interval '15 minutes'
  RETURNING c.valido_ate INTO v_ate;

  RETURN v_ate;
END;
$fn$;

REVOKE ALL ON FUNCTION public.fn_registrar_segundo_fator() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_registrar_segundo_fator() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.fn_papel_exige_segundo_fator()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  -- Servidor, migrations e service_role: sem sessao de usuario, nao ha segundo fator a pedir.
  IF auth.uid() IS NULL THEN
    RETURN NULL;
  END IF;

  IF public.fn_segundo_fator_recente() THEN
    RETURN NULL;
  END IF;

  RAISE EXCEPTION 'Para dar, mudar ou tirar papel e permissao, confirme o segundo fator (autenticador) e repita. A confirmacao vale por 15 minutos.'
    USING ERRCODE = '42501',
          HINT = 'Abra Meu perfil > Seguranca > confirmar com autenticador e tente de novo.';
END;
$fn$;

REVOKE ALL ON FUNCTION public.fn_papel_exige_segundo_fator() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_papel_exige_segundo_fator() TO service_role;

DO $gatilhos$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['user_roles', 'role_permissions', 'permissions'] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_papel_exige_segundo_fator ON public.%I', t);
    EXECUTE format(
      'CREATE TRIGGER trg_papel_exige_segundo_fator BEFORE INSERT OR UPDATE OR DELETE ON public.%I '
      'FOR EACH ROW EXECUTE FUNCTION public.fn_papel_exige_segundo_fator()', t);
  END LOOP;
END $gatilhos$;

RESET lock_timeout;

-- DOWN MIGRATION (manual):
--   DROP TRIGGER IF EXISTS trg_papel_exige_segundo_fator ON public.user_roles;
--   DROP TRIGGER IF EXISTS trg_papel_exige_segundo_fator ON public.role_permissions;
--   DROP TRIGGER IF EXISTS trg_papel_exige_segundo_fator ON public.permissions;
--   DROP FUNCTION IF EXISTS public.fn_papel_exige_segundo_fator();
--   DROP FUNCTION IF EXISTS public.fn_registrar_segundo_fator();
--   DROP FUNCTION IF EXISTS public.fn_segundo_fator_recente();
--   DROP TABLE IF EXISTS public.segundo_fator_confirmado;