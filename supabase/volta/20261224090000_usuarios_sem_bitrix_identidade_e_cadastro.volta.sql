-- Volta de 20261224090000_usuarios_sem_bitrix_identidade_e_cadastro.
-- A ida cria a sequencia users_id_seq e troca handle_new_user. A volta devolve handle_new_user ao
-- original (que nao depende da sequencia) e so derruba a sequencia se nenhuma tabela a usar.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $s$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_depend d
             JOIN pg_class c ON c.oid = d.objid AND c.relkind = 'S' AND c.relname = 'users_id_seq'
             WHERE d.refobjid <> 0) THEN
    RAISE NOTICE 'users_id_seq continua em uso por outra tabela; fica como esta';
  ELSE
    DROP SEQUENCE IF EXISTS public.users_id_seq;
  END IF;
END $s$;

COMMIT;
