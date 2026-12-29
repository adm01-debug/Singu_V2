-- Modulo de Conexoes (connection_configs) quebrado em producao:
-- 1) pgcrypto mora no schema `extensions`, mas o trigger e decrypt_connection_config
--    chamavam pgp_sym_* sem qualificar e com search_path sem `extensions`. Todo
--    INSERT/UPDATE em connection_configs falhava com "function pgp_sym_encrypt(...)
--    does not exist" (a tabela estava com 0 linhas).
-- 2) O trigger mascara o token para '***' em config.token, e o mcp-server autenticava
--    comparando o header X-MCP-Token com config->>token: o literal '***' autenticava
--    qualquer chamador. A verificacao passa a ser feita por verify_mcp_connection(),
--    que le o valor real do encrypted_config (service_role only).
-- 3) Editar uma conexao reenviava os campos mascarados ('***') e sobrescrevia o
--    segredo real no encrypted_config. O trigger agora preserva o segredo anterior
--    quando recebe o placeholder '***'.
-- 4) Campos marcados como secretos na tela (database_url, auth_header) passam a ser
--    cifrados/mascarados como os demais.

CREATE OR REPLACE FUNCTION public.connection_configs_encrypt_trigger()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
DECLARE
  sensitive_keys text[] := ARRAY['token','api_key','apiKey','secret','password','service_role_key','webhook_secret','database_url','auth_header'];
  k text;
  v_old jsonb := '{}'::jsonb;
  v_incoming jsonb := COALESCE(NEW.config, '{}'::jsonb);
  v_config jsonb := COALESCE(NEW.config, '{}'::jsonb);
  v_secret_refs jsonb := COALESCE(NEW.secret_refs, '{}'::jsonb);
  combined jsonb;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.encrypted_config IS NOT NULL THEN
    BEGIN
      v_old := extensions.pgp_sym_decrypt(OLD.encrypted_config, public._connection_encryption_key())::jsonb;
    EXCEPTION WHEN OTHERS THEN
      v_old := '{}'::jsonb;
    END;
  END IF;

  FOREACH k IN ARRAY sensitive_keys LOOP
    -- Placeholder mascarado devolvido pela tela: mantem o segredo real (ou descarta)
    IF v_config ? k AND v_config->>k = '***' THEN
      IF v_old ? k THEN
        v_config := jsonb_set(v_config, ARRAY[k], v_old -> k, true);
      ELSE
        v_config := v_config - k;
      END IF;
    END IF;
    -- secret_refs nao vem da tela (sempre {}): preserva o que ja estava cifrado
    IF v_old ? k AND NOT (v_secret_refs ? k) AND NOT (v_incoming ? k) THEN
      v_secret_refs := jsonb_set(v_secret_refs, ARRAY[k], v_old -> k, true);
    END IF;
  END LOOP;

  NEW.config := v_config;
  combined := v_config || v_secret_refs;
  IF combined <> '{}'::jsonb THEN
    NEW.encrypted_config := extensions.pgp_sym_encrypt(combined::text, public._connection_encryption_key());
  ELSE
    NEW.encrypted_config := NULL;
  END IF;

  -- Remove valores sensiveis da coluna `config` em texto puro (mantem a chave mascarada)
  IF NEW.config IS NOT NULL THEN
    FOREACH k IN ARRAY sensitive_keys LOOP
      IF NEW.config ? k THEN
        NEW.config := jsonb_set(NEW.config, ARRAY[k], '"***"'::jsonb, false);
      END IF;
    END LOOP;
  END IF;

  -- Limpa secret_refs (nao persiste em texto puro)
  NEW.secret_refs := '{}'::jsonb;
  NEW.encryption_version := 1;

  RETURN NEW;
END;
$function$;

-- 5) O trigger de auditoria de connection_configs (e incoming_webhooks) inseria em
--    audit_log sem as colunas NOT NULL table_name/record_id, entao TODO INSERT/UPDATE/
--    DELETE em connection_configs falhava em "null value in column table_name".
--    Tambem referenciava NEW.created_by no DELETE e deixava secret_refs cru no log.
CREATE OR REPLACE FUNCTION public.audit_connection_changes()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_old jsonb;
  v_new jsonb;
  v_user uuid;
  v_id uuid;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_id := OLD.id;
    v_user := COALESCE(auth.uid(), OLD.created_by);
    v_old := to_jsonb(OLD);
    v_new := NULL;
  ELSIF TG_OP = 'INSERT' THEN
    v_id := NEW.id;
    v_user := COALESCE(auth.uid(), NEW.created_by);
    v_old := NULL;
    v_new := to_jsonb(NEW);
  ELSE
    v_id := NEW.id;
    v_user := COALESCE(auth.uid(), NEW.created_by, OLD.created_by);
    v_old := to_jsonb(OLD);
    v_new := to_jsonb(NEW);
  END IF;

  -- Mascarar campos sensiveis
  IF v_old IS NOT NULL THEN
    IF v_old ? 'config' THEN v_old := jsonb_set(v_old, '{config}', '"***masked***"'::jsonb); END IF;
    IF v_old ? 'secret_refs' THEN v_old := jsonb_set(v_old, '{secret_refs}', '"***masked***"'::jsonb); END IF;
    IF v_old ? 'encrypted_config' THEN v_old := v_old - 'encrypted_config'; END IF;
    IF v_old ? 'webhook_secret' AND v_old->>'webhook_secret' IS NOT NULL THEN
      v_old := jsonb_set(v_old, '{webhook_secret}', '"***masked***"'::jsonb);
    END IF;
    IF v_old ? 'token' THEN v_old := jsonb_set(v_old, '{token}', '"***masked***"'::jsonb); END IF;
  END IF;
  IF v_new IS NOT NULL THEN
    IF v_new ? 'config' THEN v_new := jsonb_set(v_new, '{config}', '"***masked***"'::jsonb); END IF;
    IF v_new ? 'secret_refs' THEN v_new := jsonb_set(v_new, '{secret_refs}', '"***masked***"'::jsonb); END IF;
    IF v_new ? 'encrypted_config' THEN v_new := v_new - 'encrypted_config'; END IF;
    IF v_new ? 'webhook_secret' AND v_new->>'webhook_secret' IS NOT NULL THEN
      v_new := jsonb_set(v_new, '{webhook_secret}', '"***masked***"'::jsonb);
    END IF;
    IF v_new ? 'token' THEN v_new := jsonb_set(v_new, '{token}', '"***masked***"'::jsonb); END IF;
  END IF;

  INSERT INTO public.audit_log (user_id, action, table_name, record_id, entity_type, entity_id, old_data, new_data)
  VALUES (v_user, TG_OP, TG_TABLE_NAME, v_id::text, TG_TABLE_NAME, v_id, v_old, v_new);

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$function$;

-- Somente admin (via JWT de usuario) descriptografa a configuracao exibida na tela.
CREATE OR REPLACE FUNCTION public.decrypt_connection_config(p_encrypted bytea)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
DECLARE
  plain text;
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin'::app_role) THEN
    RAISE EXCEPTION 'Apenas administradores podem descriptografar configuracoes';
  END IF;
  IF p_encrypted IS NULL THEN RETURN NULL; END IF;
  plain := extensions.pgp_sym_decrypt(p_encrypted, public._connection_encryption_key());
  RETURN plain::jsonb;
END;
$function$;

-- Valida o X-MCP-Token do mcp-server contra o segredo cifrado da conexao ativa.
-- service_role only: devolve a conexao dona do token e a allowlist de tools.
CREATE OR REPLACE FUNCTION public.verify_mcp_connection(p_token text)
RETURNS TABLE (id uuid, created_by uuid, allowed_tools text[])
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
DECLARE
  r record;
  v_combined jsonb;
  v_real text;
  v_tools text[];
BEGIN
  IF p_token IS NULL OR btrim(p_token) = '' OR p_token = '***' THEN
    RETURN;
  END IF;

  FOR r IN
    SELECT cc.id, cc.created_by, cc.config, cc.encrypted_config, cc.secret_refs
    FROM public.connection_configs cc
    WHERE cc.connection_type = 'mcp_claude' AND cc.is_active = true
    ORDER BY cc.created_at DESC
  LOOP
    v_combined := NULL;
    IF r.encrypted_config IS NOT NULL THEN
      BEGIN
        v_combined := extensions.pgp_sym_decrypt(r.encrypted_config, public._connection_encryption_key())::jsonb;
      EXCEPTION WHEN OTHERS THEN
        v_combined := NULL;
      END;
    END IF;
    IF v_combined IS NULL THEN
      v_combined := COALESCE(r.config, '{}'::jsonb) || COALESCE(r.secret_refs, '{}'::jsonb);
    END IF;

    v_real := v_combined->>'token';
    IF v_real IS NULL OR btrim(v_real) = '' OR v_real = '***' THEN
      CONTINUE;
    END IF;

    IF extensions.digest(v_real, 'sha256') = extensions.digest(p_token, 'sha256') THEN
      IF jsonb_typeof(v_combined->'allowed_tools') = 'array' THEN
        SELECT COALESCE(array_agg(value), ARRAY[]::text[]) INTO v_tools
        FROM jsonb_array_elements_text(v_combined->'allowed_tools');
      ELSIF jsonb_typeof(v_combined->'allowed_tools') = 'string' THEN
        SELECT COALESCE(array_agg(btrim(t)), ARRAY[]::text[]) INTO v_tools
        FROM unnest(string_to_array(v_combined->>'allowed_tools', ',')) AS t
        WHERE btrim(t) <> '';
      ELSE
        v_tools := NULL;
      END IF;
      IF v_tools IS NOT NULL AND cardinality(v_tools) = 0 THEN
        v_tools := NULL;
      END IF;

      id := r.id;
      created_by := r.created_by;
      allowed_tools := v_tools;
      RETURN NEXT;
      RETURN;
    END IF;
  END LOOP;
END;
$function$;

REVOKE ALL ON FUNCTION public.verify_mcp_connection(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.verify_mcp_connection(text) TO service_role;
