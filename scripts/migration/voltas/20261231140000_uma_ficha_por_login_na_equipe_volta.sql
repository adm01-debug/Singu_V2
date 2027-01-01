-- Volta da 20261231140000_uma_ficha_por_login_na_equipe.sql (E180 - registro).
-- So registro; nao execute. A ida criou fn_equipe_uma_ficha_por_login() e os gatilhos
-- trg_users_uma_ficha_por_login e trg_profiles_uma_ficha_por_login. O desfazer tira os gatilhos e a funcao.
SET lock_timeout TO '5s';
DROP TRIGGER IF EXISTS trg_users_uma_ficha_por_login ON public.users;
DROP TRIGGER IF EXISTS trg_profiles_uma_ficha_por_login ON public.profiles;
DROP FUNCTION IF EXISTS public.fn_equipe_uma_ficha_por_login();
