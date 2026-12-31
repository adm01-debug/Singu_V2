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
$function$
