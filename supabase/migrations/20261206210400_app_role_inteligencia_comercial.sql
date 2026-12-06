-- Papel novo "Inteligência Comercial" (dono, 06/12/2026; regras.md, seção 2): valida, antes de entrar
-- no rodízio, a empresa cadastrada por um vendedor que não comprou em 6 meses.
--
-- Os papéis vivem no enum public.app_role (admin, manager, salesperson, moderator, user) atribuído em
-- public.user_roles e lido por has_role(). ADD VALUE fica sozinho nesta migration: um valor novo de enum
-- não pode ser usado na mesma transação em que foi criado, e a migration seguinte (validação da IC) só o
-- compara como texto (role::text), nunca como literal do enum.

ALTER TYPE public.app_role ADD VALUE IF NOT EXISTS 'inteligencia_comercial';

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- Postgres não remove valor de enum. Para desfazer: tirar o papel de quem o tem
--   DELETE FROM public.user_roles WHERE role::text = 'inteligencia_comercial';
-- e deixar o valor sem uso (recriar o tipo exigiria reescrever todas as colunas/funções que usam app_role).
