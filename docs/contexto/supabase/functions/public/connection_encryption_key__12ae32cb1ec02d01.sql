CREATE OR REPLACE FUNCTION public._connection_encryption_key()
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'vault', 'pg_temp'
AS $function$
DECLARE
  k text;
BEGIN
  SELECT decrypted_secret INTO k
  FROM vault.decrypted_secrets
  WHERE name = 'connection_encryption_key'
  LIMIT 1;

  IF k IS NULL OR length(k) < 32 THEN
    RAISE EXCEPTION 'Chave de criptografia de conexoes ausente ou curta: cadastre o segredo "connection_encryption_key" no Supabase Vault com pelo menos 32 caracteres';
  END IF;

  RETURN k;
END;
$function$
