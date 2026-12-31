CREATE OR REPLACE FUNCTION public.trg_companies_eventos_cadastro()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  -- Lista de identidade: o que, mudando, e mudanca de cadastro para os outros
  -- sistemas. Campos de enriquecimento ficam fora de proposito (ver cabecalho).
  v_identidade text[] := ARRAY[
    'cnpj', 'cnpj_base', 'razao_social', 'nome_fantasia', 'nome_crm', 'status',
    'ramo_atividade', 'grupo_economico_id', 'is_customer', 'is_supplier',
    'is_carrier', 'is_matriz', 'matriz_id', 'deleted_at'
  ];
  v_alterados jsonb;
  v_selo text;
BEGIN
  IF public.fn_evento_cadastro_em_carga() THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    -- Carga do Bitrix e backfill, nao empresa nova.
    IF NEW.importacao_bitrix IS NOT NULL OR NEW.deleted_at IS NOT NULL THEN
      RETURN NEW;
    END IF;
    PERFORM public.eventos_publicar(
      'empresa.criada',
      'singu',
      public.fn_evento_empresa_dados(NEW),
      jsonb_build_object('singu_empresa_id', NEW.id::text),
      'empresa:' || NEW.id::text || ':criada'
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
      'empresa.atualizada',
      'singu',
      public.fn_evento_empresa_dados(NEW) || jsonb_build_object('campos_alterados', v_alterados),
      jsonb_build_object('singu_empresa_id', NEW.id::text),
      'empresa:' || NEW.id::text || ':atualizada:' || v_selo
    );
  END IF;

  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    PERFORM public.eventos_publicar(
      'responsavel.alterado',
      'singu',
      jsonb_strip_nulls(jsonb_build_object(
        'cnpj', nullif(regexp_replace(coalesce(NEW.cnpj, ''), '\D', '', 'g'), ''),
        'razao_social', NEW.razao_social,
        'nome_crm', NEW.nome_crm,
        'responsavel_anterior_id', OLD.user_id,
        'responsavel_anterior_nome', (SELECT p.full_name FROM public.profiles p WHERE p.id = OLD.user_id),
        'responsavel_id', NEW.user_id,
        'responsavel_nome', (SELECT p.full_name FROM public.profiles p WHERE p.id = NEW.user_id),
        'alterado_em', coalesce(NEW.updated_at, now())
      )),
      jsonb_build_object('singu_empresa_id', NEW.id::text),
      'empresa:' || NEW.id::text || ':responsavel:' || v_selo
    );
  END IF;

  RETURN NEW;
END;
$function$
