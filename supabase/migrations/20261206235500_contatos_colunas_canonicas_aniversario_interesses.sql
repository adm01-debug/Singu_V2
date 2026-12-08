-- UP MIGRATION
-- Descrição: uma coluna canônica para aniversário e uma para interesses em public.contacts.
--
--   aniversário → contacts.birthday         (obsoleta: data_nascimento)
--   interesses  → contacts.interests_array  (obsoleta: interests)
--
-- Por quê: os dois pares eram lidos e gravados de forma cruzada. Os lembretes
-- (check-notifications, client-notifications) e o formulário usam `birthday`; o formulário,
-- a view vw_singu_rapport_intel e get_contact_intelligence_by_phone usam `interests_array`.
-- O card "Família e interesses" gravava só em `interests` e o interesse sumia da tela.
--
-- Nada é apagado: as colunas antigas ficam, marcadas como OBSOLETAS, e passam a ser espelho
-- automático da canônica (gatilho sync_contact_fields_dynamic) para quem ainda as lê.
-- Idempotente.

-- 1) Copia para a canônica quando ela está vazia (produção em 06/12/2026: 0 linhas em cada caso).
UPDATE public.contacts
   SET birthday = data_nascimento
 WHERE birthday IS NULL
   AND data_nascimento IS NOT NULL;

UPDATE public.contacts
   SET interests_array = interests
 WHERE coalesce(cardinality(interests_array), 0) = 0
   AND coalesce(cardinality(interests), 0) > 0;

-- 2) Espelho: a canônica vence; a obsoleta só alimenta a canônica quando é a única gravada.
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
$function$;

-- 3) Histórico de tags passa a observar a canônica (o gatilho só disparava com UPDATE de `interests`).
CREATE OR REPLACE FUNCTION public.log_contact_tag_changes()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  changed boolean := false;
BEGIN
  IF coalesce(old.hobbies, '{}') IS DISTINCT FROM coalesce(new.hobbies, '{}') THEN
    changed := true;
  END IF;
  IF coalesce(old.interests_array, '{}') IS DISTINCT FROM coalesce(new.interests_array, '{}') THEN
    changed := true;
  END IF;
  IF changed THEN
    INSERT INTO public.audit_log (table_name, record_id, entity_type, entity_id, action, old_data, new_data, user_id)
    VALUES (
      TG_TABLE_NAME,
      new.id::text,
      'contact_tags',
      new.id,
      'UPDATE',
      jsonb_build_object(
        'hobbies', to_jsonb(coalesce(old.hobbies, '{}'::text[])),
        'interests', to_jsonb(coalesce(old.interests_array, '{}'::text[]))
      ),
      jsonb_build_object(
        'hobbies', to_jsonb(coalesce(new.hobbies, '{}'::text[])),
        'interests', to_jsonb(coalesce(new.interests_array, '{}'::text[]))
      ),
      coalesce(auth.uid(), new.user_id)
    );
  END IF;
  RETURN new;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.log_contact_tag_changes() FROM authenticated, anon, PUBLIC;

DROP TRIGGER IF EXISTS trg_log_contact_tag_changes ON public.contacts;
CREATE TRIGGER trg_log_contact_tag_changes
  AFTER UPDATE OF hobbies, interests, interests_array ON public.contacts
  FOR EACH ROW EXECUTE FUNCTION public.log_contact_tag_changes();

-- 4) RPCs leem só a canônica. O NOME do campo devolvido (`data_nascimento`) é contrato com o
--    front (useBirthdayContacts) e com o Zapp (sidebar por telefone) e não muda.
CREATE OR REPLACE FUNCTION public.get_birthday_contacts(p_days_ahead integer DEFAULT 30)
 RETURNS TABLE(id uuid, nome text, cargo text, email text, telefone text, empresa text, data_nascimento date)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT ct.id,
         COALESCE(ct.full_name, ct.first_name) as nome,
         COALESCE(ct.cargo, '')::text,
         (SELECT COALESCE(ce.email, '')::text FROM contact_emails ce WHERE ce.contact_id = ct.id AND ce.is_primary LIMIT 1),
         (SELECT COALESCE(cp.numero, '')::text FROM contact_phones cp WHERE cp.contact_id = ct.id AND cp.is_primary LIMIT 1),
         COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social, '') as empresa,
         ct.birthday::date as data_nascimento
  FROM contacts ct
  LEFT JOIN companies c ON c.id = ct.company_id
  WHERE ct.deleted_at IS NULL
    AND ct.birthday IS NOT NULL
  ORDER BY EXTRACT(MONTH FROM ct.birthday),
           EXTRACT(DAY FROM ct.birthday)
  LIMIT 50;
END;
$function$;

-- As duas RPCs por telefone só existem no banco (corpo longo, ~200 e ~370 linhas): troca pontual
-- do trecho que lia a coluna obsoleta, preservando o resto do corpo e os GRANTs.
DO $$
DECLARE
  v_def text;
  v_novo text;
BEGIN
  IF to_regprocedure('public.get_contact_intelligence_by_phone(text)') IS NOT NULL THEN
    v_def := pg_get_functiondef('public.get_contact_intelligence_by_phone(text)'::regprocedure);
    v_novo := replace(v_def, 'v_contact.data_nascimento', 'v_contact.birthday');
    IF v_novo <> v_def THEN EXECUTE v_novo; END IF;
  END IF;

  IF to_regprocedure('public.get_contact_sidebar_by_phone(text)') IS NOT NULL THEN
    v_def := pg_get_functiondef('public.get_contact_sidebar_by_phone(text)'::regprocedure);
    v_novo := replace(v_def,
      'coalesce(v_contact.data_nascimento::text, v_contact.birthday::text)',
      'v_contact.birthday::text');
    IF v_novo <> v_def THEN EXECUTE v_novo; END IF;
  END IF;
END $$;

-- 5) Marca canônicas e obsoletas.
COMMENT ON COLUMN public.contacts.birthday IS
  'CANÔNICA: data de aniversário do contato. Front, edges e RPCs leem e gravam só aqui.';
COMMENT ON COLUMN public.contacts.data_nascimento IS
  'OBSOLETA: use birthday. Mantida como espelho automático de birthday (gatilho sync_contact_fields_dynamic). Não gravar.';
COMMENT ON COLUMN public.contacts.interests_array IS
  'CANÔNICA: interesses do contato. Front, edges e RPCs leem e gravam só aqui.';
COMMENT ON COLUMN public.contacts.interests IS
  'OBSOLETA: use interests_array. Mantida como espelho automático de interests_array (gatilho sync_contact_fields_dynamic). Não gravar.';

-- DOWN MIGRATION (Rollback)
-- Os dados copiados no passo 1 ficam (são cópia, não perda). Restaura funções, gatilho e comentários.
/*
DROP TRIGGER IF EXISTS trg_log_contact_tag_changes ON public.contacts;
CREATE TRIGGER trg_log_contact_tag_changes AFTER UPDATE OF hobbies, interests ON public.contacts
  FOR EACH ROW EXECUTE FUNCTION public.log_contact_tag_changes();
-- log_contact_tag_changes: recriar a versão de 20261005230000_fix_contacts_companies_write_triggers.sql (compara `interests`).
-- sync_contact_fields_dynamic: bloco de nascimento anterior =
--   IF NEW.data_nascimento IS NOT NULL AND NEW.birthday IS NULL THEN NEW.birthday := NEW.data_nascimento;
--   ELSIF NEW.birthday IS NOT NULL AND NEW.data_nascimento IS NULL THEN NEW.data_nascimento := NEW.birthday; END IF;
--   (sem bloco de interesses).
-- get_birthday_contacts: voltar a COALESCE(ct.birthday, ct.data_nascimento) nos 4 pontos.
DO $$ DECLARE v text; BEGIN
  v := pg_get_functiondef('public.get_contact_intelligence_by_phone(text)'::regprocedure);
  EXECUTE replace(v, 'v_contact.birthday', 'v_contact.data_nascimento');
  v := pg_get_functiondef('public.get_contact_sidebar_by_phone(text)'::regprocedure);
  EXECUTE replace(v, '''data_nascimento'', v_contact.birthday::text',
    '''data_nascimento'', coalesce(v_contact.data_nascimento::text, v_contact.birthday::text)');
END $$;
COMMENT ON COLUMN public.contacts.birthday IS NULL;
COMMENT ON COLUMN public.contacts.data_nascimento IS NULL;
COMMENT ON COLUMN public.contacts.interests_array IS NULL;
COMMENT ON COLUMN public.contacts.interests IS NULL;
*/
