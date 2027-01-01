-- Volta da 20261231141000_campos_administrados_do_perfil.sql (E180 - registro).
-- So registro; nao execute. A ida criou fn_profiles_campos_da_administracao() e o gatilho
-- trg_profiles_campos_da_administracao (bloqueia mudar ficha da equipe, situacao, e-mail e plano).
SET lock_timeout TO '5s';
DROP TRIGGER IF EXISTS trg_profiles_campos_da_administracao ON public.profiles;
DROP FUNCTION IF EXISTS public.fn_profiles_campos_da_administracao();
