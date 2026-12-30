-- Campos administrados do perfil: ficha da equipe, situação, e-mail e plano mudam pelo administrador ou pelo servidor.
-- Nome, foto, telefone, preferências e o resto continuam com a própria pessoa.

SET lock_timeout TO '5s';

CREATE OR REPLACE FUNCTION public.fn_profiles_campos_da_administracao()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  -- Servidor, cadastro de login novo e rotinas do banco não têm auth.uid(). Administrador, com segundo fator.
  IF auth.uid() IS NULL OR (auth.jwt()->>'aal' = 'aal2' AND public.has_role(auth.uid(), 'admin'::public.app_role)) THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.bitrix_user_id IS NOT NULL THEN
      RAISE EXCEPTION 'A ficha da equipe é definida pelo administrador' USING ERRCODE = '42501';
    END IF;
  ELSIF NEW.bitrix_user_id IS DISTINCT FROM OLD.bitrix_user_id OR NEW.is_active IS DISTINCT FROM OLD.is_active
     OR lower(NEW.email) IS DISTINCT FROM lower(OLD.email) OR NEW.plan IS DISTINCT FROM OLD.plan OR NEW.plan_expires_at IS DISTINCT FROM OLD.plan_expires_at THEN
    RAISE EXCEPTION 'Ficha da equipe, situação, e-mail e plano são definidos pelo administrador' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_profiles_campos_da_administracao() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_profiles_campos_da_administracao() TO service_role;
DROP TRIGGER IF EXISTS trg_profiles_campos_da_administracao ON public.profiles;
CREATE TRIGGER trg_profiles_campos_da_administracao BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.fn_profiles_campos_da_administracao();

RESET lock_timeout;

-- DOWN MIGRATION (manual):
-- DROP TRIGGER IF EXISTS trg_profiles_campos_da_administracao ON public.profiles;
-- DROP FUNCTION IF EXISTS public.fn_profiles_campos_da_administracao();
