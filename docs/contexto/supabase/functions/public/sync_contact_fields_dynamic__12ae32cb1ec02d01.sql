CREATE OR REPLACE FUNCTION public.sync_contact_fields_dynamic()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    has_nome_completo BOOLEAN;
    has_observacoes BOOLEAN;
BEGIN
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'contacts' AND column_name = 'nome_completo') INTO has_nome_completo;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'contacts' AND column_name = 'observacoes') INTO has_observacoes;

    -- Sincronizar nome (se coluna existir)
    IF has_nome_completo THEN
        IF NEW.nome_completo IS NOT NULL AND NEW.first_name IS NULL THEN
            NEW.first_name := split_part(NEW.nome_completo, ' ', 1);
            NEW.last_name := CASE WHEN position(' ' IN NEW.nome_completo) > 0
                THEN substring(NEW.nome_completo FROM position(' ' IN NEW.nome_completo) + 1) ELSE NULL END;
        ELSIF NEW.first_name IS NOT NULL AND NEW.nome_completo IS NULL THEN
            NEW.nome_completo := TRIM(COALESCE(NEW.first_name, '') || ' ' || COALESCE(NEW.last_name, ''));
        END IF;
    END IF;

    -- Aniversário: canônica = birthday; data_nascimento (OBSOLETA) vira espelho.
    IF TG_OP = 'INSERT' THEN
        IF NEW.birthday IS NULL THEN NEW.birthday := NEW.data_nascimento; END IF;
    ELSIF NEW.data_nascimento IS DISTINCT FROM OLD.data_nascimento
      AND NEW.birthday IS NOT DISTINCT FROM OLD.birthday THEN
        NEW.birthday := NEW.data_nascimento;  -- gravador antigo que só conhece data_nascimento
    END IF;
    NEW.data_nascimento := NEW.birthday;

    -- Interesses: canônica = interests_array; interests (OBSOLETA) vira espelho.
    IF TG_OP = 'INSERT' THEN
        IF coalesce(cardinality(NEW.interests_array), 0) = 0 AND coalesce(cardinality(NEW.interests), 0) > 0 THEN
            NEW.interests_array := NEW.interests;
        END IF;
    ELSIF NEW.interests IS DISTINCT FROM OLD.interests
      AND NEW.interests_array IS NOT DISTINCT FROM OLD.interests_array THEN
        NEW.interests_array := NEW.interests;  -- gravador antigo que só conhece interests
    END IF;
    NEW.interests := coalesce(NEW.interests_array, '{}'::text[]);

    -- Sincronizar observações
    IF has_observacoes THEN
        IF NEW.observacoes IS NOT NULL AND NEW.notes IS NULL THEN
            NEW.notes := NEW.observacoes;
        ELSIF NEW.notes IS NOT NULL AND NEW.observacoes IS NULL THEN
            NEW.observacoes := NEW.notes;
        END IF;
    END IF;

    RETURN NEW;
EXCEPTION WHEN undefined_column THEN
    RETURN NEW;
END;
$function$
