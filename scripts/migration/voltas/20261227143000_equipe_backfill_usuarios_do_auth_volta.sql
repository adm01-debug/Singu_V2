-- Volta da 20261227143000_equipe_backfill_usuarios_do_auth.sql (E180 - registro).
-- So registro; nao execute. A ida criou a sequencia/identidade users_id_seq, posicionou-a acima do maior id
-- e inseriu em public.users as linhas de auth.users sem dono (backfill). Nada se apaga em massa: o desfazer
-- remove so as linhas que o backfill inseriu (mesmo e-mail do Auth, is_vendedor = is_active do perfil) e
-- so a identidade quando ela ainda nao tem uso. As linhas de users existentes nao sao tocadas.
SET lock_timeout TO '5s';
-- 1. As linhas do backfill nao tem origem registrada; para nao apagar quem foi criado depois, o desfazer
--    nao DELETE: so registra o que a volta deveria fazer. Apagar usuarios e decisao do dono.
--    (Deixado como registro.)
