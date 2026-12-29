-- Volta de 20261231141000_campos_administrados_do_perfil.sql (trecho DOWN ja escrito na migration).

DROP TRIGGER IF EXISTS trg_profiles_campos_da_administracao ON public.profiles;
DROP FUNCTION IF EXISTS public.fn_profiles_campos_da_administracao();
