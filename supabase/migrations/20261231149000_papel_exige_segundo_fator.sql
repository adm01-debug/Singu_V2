-- Dar ou mudar papel e permissão pede o segundo fator do administrador. Espera a decisão do dono (pergunta 95): não aplicar antes.
--
-- Vale para user_roles, role_permissions e permissions, pela API. Tirar papel já pede desde a 20261231147000. O servidor e as
-- funções do banco seguem iguais. As regras de quem pode não mudam.

SET lock_timeout TO '5s';

CREATE OR REPLACE FUNCTION public.fn_papel_exige_segundo_fator()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF current_user = 'authenticated' AND coalesce(auth.jwt()->>'aal', '') <> 'aal2' THEN
    RAISE EXCEPTION 'Para dar ou mudar papel, o administrador precisa entrar com o segundo fator' USING ERRCODE = '42501';
  END IF;
  RETURN NULL;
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
    EXECUTE format('CREATE TRIGGER trg_papel_exige_segundo_fator BEFORE INSERT OR UPDATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fn_papel_exige_segundo_fator()', t);
  END LOOP;
END $gatilhos$;

RESET lock_timeout;

-- DOWN MIGRATION (manual): DROP FUNCTION IF EXISTS public.fn_papel_exige_segundo_fator() CASCADE;  -- leva só os três gatilhos
