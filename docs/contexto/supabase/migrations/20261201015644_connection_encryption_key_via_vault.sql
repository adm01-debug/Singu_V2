-- IA-030 / SEG-048: `public._connection_encryption_key()` nao existe em producao
-- (conferido em 01/12/2026: 0 linhas em pg_proc). O gatilho
-- `trg_connection_configs_encrypt` (BEFORE INSERT/UPDATE em connection_configs) chama essa
-- funcao, e `encrypt_connection_config` / `decrypt_connection_config` tambem. Resultado:
-- qualquer gravacao na tela de Conexoes falharia com "function ... does not exist".
-- Nao havia estourado porque connection_configs tem 0 linhas.
--
-- A definicao que estava no repositorio (20260420120250) lia o GUC
-- `app.connection_encryption_key` e, na falta dele, caia numa chave FIXA derivada da
-- string 'singu-connection-default-key-v1' — isto e, um segredo em codigo-fonte, que
-- qualquer um com o repositorio reproduz. Esta versao usa o Supabase Vault, que o projeto
-- ja usa (singu_cron_secret, MULTIPLIX_SCOPE_HMAC_SECRET), e nao tem fallback: sem chave
-- configurada a funcao estoura, em vez de cifrar com uma chave publica.
--
-- A chave e gerada dentro do banco (gen_random_bytes), entao o valor nunca sai dele.
-- connection_configs esta vazia, logo nao existe dado cifrado com outra chave para migrar.
--
-- ROLLBACK:
--   DROP FUNCTION IF EXISTS public._connection_encryption_key();
--   (a chave fica no Vault; remover com vault.delete_secret tornaria ilegivel qualquer
--    config cifrada depois desta migration)

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM vault.secrets WHERE name = 'connection_encryption_key') THEN
    PERFORM vault.create_secret(
      encode(gen_random_bytes(32), 'hex'),
      'connection_encryption_key',
      'Chave simetrica de pgp_sym_encrypt para connection_configs.encrypted_config (IA-030).'
    );
  END IF;
END $$;

CREATE OR REPLACE FUNCTION public._connection_encryption_key()
RETURNS text
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, vault, pg_temp
AS $$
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
$$;

REVOKE ALL ON FUNCTION public._connection_encryption_key() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public._connection_encryption_key() TO service_role;
