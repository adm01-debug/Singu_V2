CREATE OR REPLACE FUNCTION public.upsert_contact_from_capture(_user_id uuid, _name text, _email text, _phone text, _source text, _payload jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _contact_id UUID;
  _email TEXT := NULLIF(lower(btrim(COALESCE(_email, ''))), '');
  _digits TEXT := public.normalize_phone_capture(_phone);
  _first TEXT;
  _last TEXT;
BEGIN
  IF _user_id IS NULL THEN
    RETURN NULL;
  END IF;
  IF _email IS NULL AND _digits IS NULL THEN
    RETURN NULL;
  END IF;

  -- 1) casa por e-mail exato do mesmo dono
  IF _email IS NOT NULL THEN
    SELECT id INTO _contact_id
      FROM public.contacts
     WHERE user_id = _user_id AND lower(btrim(COALESCE(email, ''))) = _email
     LIMIT 1;
  END IF;

  -- 2) casa por telefone: compara apenas os digitos (55 / formatacao variam)
  IF _contact_id IS NULL AND _digits IS NOT NULL THEN
    SELECT id INTO _contact_id
      FROM public.contacts
     WHERE user_id = _user_id
       AND public.normalize_phone_capture(COALESCE(NULLIF(whatsapp, ''), phone)) = _digits
     LIMIT 1;
  END IF;

  IF _contact_id IS NOT NULL THEN
    -- Completa o que estiver faltando sem sobrescrever dado bom do CRM.
    UPDATE public.contacts SET
      email = COALESCE(NULLIF(email, ''), _email),
      phone = COALESCE(NULLIF(phone, ''), _phone),
      whatsapp = COALESCE(NULLIF(whatsapp, ''), _phone),
      relationship_stage = CASE
        WHEN relationship_stage IN ('unknown', 'prospect') THEN 'prospect'
        ELSE relationship_stage
      END,
      updated_at = now()
    WHERE id = _contact_id;
    RETURN _contact_id;
  END IF;

  _first := NULLIF(btrim(split_part(COALESCE(_name, ''), ' ', 1)), '');
  _last := NULLIF(btrim(substr(COALESCE(_name, ''), length(COALESCE(_first, '')) + 2)), '');

  INSERT INTO public.contacts (
    user_id, first_name, last_name, email, phone, whatsapp,
    relationship_stage, role, tags, notes
  ) VALUES (
    _user_id,
    COALESCE(_first, 'Lead'),
    COALESCE(_last, ''),
    _email,
    _phone,
    _phone,
    'prospect',
    'contact',
    ARRAY['captura'] || CASE WHEN _source IS NOT NULL THEN ARRAY[_source] ELSE ARRAY[]::text[] END,
    _source
  )
  RETURNING id INTO _contact_id;

  RETURN _contact_id;
END;
$function$
