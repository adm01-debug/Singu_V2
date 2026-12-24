CREATE OR REPLACE FUNCTION public.bloqueia_exclusao_de_interacao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  RAISE EXCEPTION 'Interações não podem ser apagadas (regra de negócio do dono, 10/12/2026). Tabela: %', TG_TABLE_NAME
    USING ERRCODE = 'insufficient_privilege',
          HINT = 'Corrija o conteúdo com UPDATE; para LGPD use a anonimização.';
END;
$function$
