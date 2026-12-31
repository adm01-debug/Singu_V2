CREATE OR REPLACE FUNCTION public.trg_contacts_eventos_cadastro()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_identidade text[] := ARRAY[
    'company_id', 'full_name', 'first_name', 'last_name', 'apelido', 'cargo',
    'role_title', 'departamento', 'email', 'phone', 'whatsapp', 'deleted_at'
  ];
  v_alterados jsonb;
  v_selo text;
BEGIN
  IF public.fn_evento_cadastro_em_carga() THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF NEW.bitrix_contact_id IS NOT NULL OR NEW.deleted_at IS NOT NULL THEN
      RETURN NEW;                                    -- sincronismo do Bitrix e backfill
    END IF;
    PERFORM public.eventos_publicar(
      'contato.criado',
      'singu',
      public.fn_evento_contato_dados(NEW),
      jsonb_strip_nulls(jsonb_build_object(
        'singu_contato_id', NEW.id::text,
        'singu_empresa_id', NEW.company_id::text
      )),
      'contato:' || NEW.id::text || ':criado'
    );
    RETURN NEW;
  END IF;

  v_selo := coalesce(NEW.version, 0)::text || ':' ||
            date_part('epoch', coalesce(NEW.updated_at, now()))::bigint::text;

  SELECT coalesce(jsonb_agg(k ORDER BY k), '[]'::jsonb)
    INTO v_alterados
    FROM unnest(v_identidade) AS k
   WHERE to_jsonb(NEW) -> k IS DISTINCT FROM to_jsonb(OLD) -> k;

  IF jsonb_array_length(v_alterados) > 0 THEN
    PERFORM public.eventos_publicar(
      'contato.atualizado',
      'singu',
      public.fn_evento_contato_dados(NEW) || jsonb_build_object('campos_alterados', v_alterados),
      jsonb_strip_nulls(jsonb_build_object(
        'singu_contato_id', NEW.id::text,
        'singu_empresa_id', NEW.company_id::text
      )),
      'contato:' || NEW.id::text || ':atualizado:' || v_selo
    );
  END IF;

  RETURN NEW;
END;
$function$
