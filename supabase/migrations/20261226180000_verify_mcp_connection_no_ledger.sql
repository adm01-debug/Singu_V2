-- verify_mcp_connection existia apenas em produção: foi criada fora das migrations na entrega do
-- MCP server (PR #1083). O banco descartável montado só com migrations não a tinha, e um restore
-- do zero deixaria o MCP sem como autenticar. O security_definer_hardening.sql acusava 209 x 208
-- exatamente por causa dela.

CREATE OR REPLACE FUNCTION public.verify_mcp_connection(p_token text)
 RETURNS TABLE(id uuid, created_by uuid, allowed_tools text[])
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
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

-- Só o service_role (edge function mcp-server) chama; anon/authenticated ficam sem EXECUTE.
REVOKE ALL ON FUNCTION public.verify_mcp_connection(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.verify_mcp_connection(text) FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION public.verify_mcp_connection(text) TO service_role;
