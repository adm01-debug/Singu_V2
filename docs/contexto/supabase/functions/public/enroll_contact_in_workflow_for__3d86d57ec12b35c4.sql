CREATE OR REPLACE FUNCTION public.enroll_contact_in_workflow_for(_user_id uuid, _workflow_id uuid, _contact_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _id UUID;
  _inserted BOOLEAN := false;
BEGIN
  IF _user_id IS NULL OR _workflow_id IS NULL OR _contact_id IS NULL THEN
    RETURN NULL;
  END IF;

  INSERT INTO public.nurturing_executions (user_id, workflow_id, contact_id, status, next_action_at)
  VALUES (_user_id, _workflow_id, _contact_id, 'active', now())
  ON CONFLICT (workflow_id, contact_id) DO NOTHING
  RETURNING id INTO _id;

  IF _id IS NOT NULL THEN
    _inserted := true;
    UPDATE public.nurturing_workflows
       SET enrolled_count = enrolled_count + 1
     WHERE id = _workflow_id;
    RETURN _id;
  END IF;

  -- Ja existia: so reativa se estava parado (cancelado/falho). Ativo ou
  -- concluido nao recomeca para nao mandar o mesmo conteudo de novo.
  UPDATE public.nurturing_executions
     SET status = 'active', next_action_at = COALESCE(next_action_at, now())
   WHERE workflow_id = _workflow_id
     AND contact_id = _contact_id
     AND status IN ('cancelled', 'failed')
  RETURNING id INTO _id;

  RETURN _id;
END;
$function$
