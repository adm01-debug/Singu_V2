-- Volta de 20261229130000_identidade_propria_do_usuario_sem_bitrix.
-- A ida cria a sequencia users_id_seq (se ainda nao houver) e troca fn_usuario_app_id para nao depender do
-- Bitrix. A volta devolve a funcao a versao anterior e derruba a sequencia so se ninguem a usar.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT p.bitrix_user_id FROM public.profiles p WHERE p.id = auth.uid();
$function$;

REVOKE ALL ON FUNCTION public.fn_usuario_app_id() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_usuario_app_id() TO authenticated, service_role;

DO $s$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_depend d
             JOIN pg_class c ON c.oid = d.objid AND c.relkind = 'S' AND c.relname = 'users_id_seq'
             WHERE d.refobjid <> 0) THEN
    RAISE NOTICE 'users_id_seq continua em uso; fica como esta';
  ELSE
    DROP SEQUENCE IF EXISTS public.users_id_seq;
  END IF;
END $s$;

COMMIT;
