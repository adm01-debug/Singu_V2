CREATE OR REPLACE FUNCTION public.restore_contact(p_contact_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  result   jsonb;
  affected int;
BEGIN
  UPDATE contacts
  SET deleted_at = NULL
  WHERE id = p_contact_id
    AND deleted_at IS NOT NULL
    AND (auth.uid() IS NULL OR user_id = auth.uid());
  GET DIAGNOSTICS affected = ROW_COUNT;

  IF affected = 0 THEN
    result := jsonb_build_object('success', false, 'message', 'Contato não encontrado, ativo ou acesso negado');
  ELSE
    result := jsonb_build_object('success', true, 'contact_id', p_contact_id, 'message', 'Contato restaurado');
  END IF;
  RETURN result;
END;
$function$
