-- Champions -> Singu: upsert_company_from_champion volta a criar o contato.
--
-- Gravava contacts.full_name, que é coluna calculada, e não informava o dono (user_id é obrigatório). Todo cliente
-- enviado com nome, e-mail ou telefone de contato era recusado inteiro, inclusive a empresa. Passa a gravar first_name e
-- last_name, com o mesmo dono das outras entradas automáticas. Parâmetros, retorno e permissões não mudam.

CREATE OR REPLACE FUNCTION public.upsert_company_from_champion(p_name text, p_contact_name text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_source text DEFAULT 'promo-champions'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_nome       text := btrim(coalesce(p_name, ''));
  v_contato    text := nullif(btrim(coalesce(p_contact_name, '')), '');
  v_email      text := lower(nullif(btrim(coalesce(p_email, '')), ''));
  v_phone      text := nullif(btrim(coalesce(p_phone, '')), '');
  v_company_id uuid;
  v_contact_id uuid;
  v_dono       uuid;
BEGIN
  IF v_nome = '' THEN
    RAISE EXCEPTION 'upsert_company_from_champion: p_name obrigatorio'
      USING ERRCODE = '22023';
  END IF;

  SELECT id INTO v_company_id
    FROM public.companies
   WHERE deleted_at IS NULL
     AND lower(btrim(nome_crm)) = lower(v_nome)
   ORDER BY created_at NULLS LAST
   LIMIT 1;

  IF v_company_id IS NULL THEN
    INSERT INTO public.companies (nome_crm, is_customer)
    VALUES (v_nome, true)
    RETURNING id INTO v_company_id;
  ELSIF NOT EXISTS (
    SELECT 1 FROM public.companies WHERE id = v_company_id AND is_customer IS TRUE
  ) THEN
    UPDATE public.companies SET is_customer = true WHERE id = v_company_id;
  END IF;

  IF v_contato IS NULL AND v_email IS NULL AND v_phone IS NULL THEN
    RETURN v_company_id;
  END IF;

  v_contato := coalesce(v_contato, v_email, v_phone, v_nome);

  IF v_email IS NOT NULL THEN
    SELECT id INTO v_contact_id
      FROM public.contacts
     WHERE company_id = v_company_id
       AND deleted_at IS NULL
       AND lower(btrim(email)) = v_email
     LIMIT 1;
  END IF;

  IF v_contact_id IS NULL THEN
    SELECT id INTO v_contact_id
      FROM public.contacts
     WHERE company_id = v_company_id
       AND deleted_at IS NULL
       AND lower(btrim(concat_ws(' ', first_name, last_name))) = lower(regexp_replace(v_contato, '\s+', ' ', 'g'))
     LIMIT 1;
  END IF;

  IF v_contact_id IS NULL THEN
    -- Dono: o mesmo critério das outras entradas automáticas (Hello, funil): o primeiro administrador ativo.
    SELECT p.id INTO v_dono
      FROM public.profiles p
     WHERE p.is_active IS TRUE
     ORDER BY EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin') DESC,
              p.created_at ASC NULLS LAST
     LIMIT 1;
    IF v_dono IS NULL THEN
      RAISE EXCEPTION 'upsert_company_from_champion: nenhum responsavel ativo no Singu' USING ERRCODE = '55000';
    END IF;
    v_contato := regexp_replace(v_contato, '\s+', ' ', 'g');
    INSERT INTO public.contacts (user_id, company_id, first_name, last_name, email, phone)
    VALUES (v_dono, v_company_id, split_part(v_contato, ' ', 1), nullif(substr(v_contato, length(split_part(v_contato, ' ', 1)) + 2), ''), v_email, v_phone)
    RETURNING id INTO v_contact_id;
  ELSE
    UPDATE public.contacts
       SET email = coalesce(email, v_email),
           phone = coalesce(phone, v_phone)
     WHERE id = v_contact_id;
  END IF;

  RETURN v_company_id;
END;
$function$;

-- DOWN MIGRATION: corpo de produção em 27/12/2026 (falha sempre que vem dado de contato).
-- CREATE OR REPLACE FUNCTION public.upsert_company_from_champion(p_name text, p_contact_name text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_source text DEFAULT 'promo-champions'::text)
--  RETURNS uuid
--  LANGUAGE plpgsql
--  SECURITY DEFINER
--  SET search_path TO 'public', 'pg_temp'
-- AS $function$
-- DECLARE
--   v_nome       text := btrim(coalesce(p_name, ''));
--   v_contato    text := nullif(btrim(coalesce(p_contact_name, '')), '');
--   v_email      text := lower(nullif(btrim(coalesce(p_email, '')), ''));
--   v_phone      text := nullif(btrim(coalesce(p_phone, '')), '');
--   v_company_id uuid;
--   v_contact_id uuid;
-- BEGIN
--   IF v_nome = '' THEN
--     RAISE EXCEPTION 'upsert_company_from_champion: p_name obrigatorio'
--       USING ERRCODE = '22023';
--   END IF;
--
--   SELECT id INTO v_company_id
--     FROM public.companies
--    WHERE deleted_at IS NULL
--      AND lower(btrim(nome_crm)) = lower(v_nome)
--    ORDER BY created_at NULLS LAST
--    LIMIT 1;
--
--   IF v_company_id IS NULL THEN
--     INSERT INTO public.companies (nome_crm, is_customer)
--     VALUES (v_nome, true)
--     RETURNING id INTO v_company_id;
--   ELSIF NOT EXISTS (
--     SELECT 1 FROM public.companies WHERE id = v_company_id AND is_customer IS TRUE
--   ) THEN
--     UPDATE public.companies SET is_customer = true WHERE id = v_company_id;
--   END IF;
--
--   IF v_contato IS NULL AND v_email IS NULL AND v_phone IS NULL THEN
--     RETURN v_company_id;
--   END IF;
--
--   v_contato := coalesce(v_contato, v_email, v_phone, v_nome);
--
--   IF v_email IS NOT NULL THEN
--     SELECT id INTO v_contact_id
--       FROM public.contacts
--      WHERE company_id = v_company_id
--        AND deleted_at IS NULL
--        AND lower(btrim(email)) = v_email
--      LIMIT 1;
--   END IF;
--
--   IF v_contact_id IS NULL THEN
--     SELECT id INTO v_contact_id
--       FROM public.contacts
--      WHERE company_id = v_company_id
--        AND deleted_at IS NULL
--        AND lower(btrim(coalesce(full_name, ''))) = lower(v_contato)
--      LIMIT 1;
--   END IF;
--
--   IF v_contact_id IS NULL THEN
--     INSERT INTO public.contacts (company_id, full_name, email, phone)
--     VALUES (v_company_id, v_contato, v_email, v_phone)
--     RETURNING id INTO v_contact_id;
--   ELSE
--     UPDATE public.contacts
--        SET email = coalesce(email, v_email),
--            phone = coalesce(phone, v_phone)
--      WHERE id = v_contact_id;
--   END IF;
--
--   RETURN v_company_id;
-- END;
-- $function$;
