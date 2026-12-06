-- AUDC-01: o RPC execute_readonly_query rodava como service_role, sem identidade
-- do usuario; uma pergunta maliciosa lia user_roles sem filtro.
-- Agora a query roda com role authenticated + claims do usuario (RLS e auth.uid()
-- valem como na request original) e user_roles fica barrada explicitamente.
-- Mantem a assinatura de 1 argumento funcionando (defaults).

CREATE OR REPLACE FUNCTION public.execute_readonly_query(
  query_text text,
  _user_id uuid DEFAULT NULL,
  _user_email text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
SET statement_timeout = '5000'
AS $$
DECLARE
  q text := btrim(query_text);
  resultado jsonb;
  claims text;
BEGIN
  IF q !~* '^select\s' THEN
    RAISE EXCEPTION 'Apenas SELECT e permitido';
  END IF;
  IF position(';' in q) > 0 THEN
    RAISE EXCEPTION 'Multiplos statements nao sao permitidos';
  END IF;
  IF q ~ '--|/[*]' THEN
    RAISE EXCEPTION 'Comentarios SQL nao sao permitidos';
  END IF;
  IF q ~* '\b(insert|update|delete|drop|alter|create|truncate|grant|revoke|execute|copy|call|do|vacuum|analyze|cluster|listen|notify|recursive)\b' THEN
    RAISE EXCEPTION 'Apenas leitura e aceita';
  END IF;
  IF q ~* '\b(auth[.])|information_schema|supabase_|execute_readonly_query' THEN
    RAISE EXCEPTION 'Schema de sistema nao e acessivel';
  END IF;
  IF q ~* '\b(user_roles|has_role|has_permission)\b' THEN
    RAISE EXCEPTION 'Papeis nao sao consultaveis por IA';
  END IF;

  IF _user_id IS NOT NULL THEN
    claims := jsonb_build_object(
      'sub', _user_id::text,
      'role', 'authenticated',
      'email', coalesce(_user_email, '')
    )::text;
    PERFORM set_config('request.jwt.claims', claims, true);
    PERFORM set_config('role', 'authenticated', true);
  END IF;

  EXECUTE 'SELECT coalesce(jsonb_agg(t), ''[]''::jsonb) FROM (' || q || ') t' INTO resultado;
  RETURN resultado;
END;
$$;

REVOKE ALL ON FUNCTION public.execute_readonly_query(text, uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.execute_readonly_query(text, uuid, text) FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION public.execute_readonly_query(text, uuid, text) TO service_role;
