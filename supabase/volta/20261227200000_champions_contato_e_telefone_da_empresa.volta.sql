-- Volta de 20261227200000_champions_contato_e_telefone_da_empresa.
-- A ida acrescenta full_name em contacts, as 3 colunas de "numero da empresa" em contact_phones, dois gatilhos
-- e troca upsert_company_from_champion, guard_contact_relation_write e singu_contacts_full_name_espelho.
--
-- As colunas ficam: numero_da_empresa ja existe na producao e guarda decisao humana (quem marcou o numero como
-- sendo da empresa); apagar isso perderia trabalho. full_name e coluna calculada do nome, sem dado proprio.
-- O que volta e o comportamento: gatilhos caem e as tres funcoes voltam ao original.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DROP TRIGGER IF EXISTS trg_contact_phones_numero_da_empresa ON public.contact_phones;
DROP TRIGGER IF EXISTS singu_contacts_full_name_espelho ON public.contacts;

-- As funcoes de gatilho nao servem sem o gatilho: saem junto.
DROP FUNCTION IF EXISTS public.fn_contact_phones_numero_da_empresa();
DROP FUNCTION IF EXISTS public.singu_contacts_full_name_espelho();

-- upsert_company_from_champion e guard_contact_relation_write voltam ao corpo anterior.
-- O corpo original vem do rascunho da conferencia (estrutura real da producao).
CREATE OR REPLACE FUNCTION public.guard_contact_relation_write()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  parent_ids uuid[] := ARRAY[]::uuid[];
  parent_id uuid;
  owner_id uuid;
  archived_at timestamptz;
  actor_id uuid := auth.uid();
  trusted_service boolean := current_setting('role', true) = 'service_role'
    OR (current_setting('role', true) = 'none'
      AND session_user IN ('postgres', 'supabase_admin'));
  admin_aal2 boolean;
BEGIN
  IF TG_OP <> 'INSERT' THEN parent_ids := array_append(parent_ids, OLD.contact_id); END IF;
  IF TG_OP <> 'DELETE' THEN parent_ids := array_append(parent_ids, NEW.contact_id); END IF;
  IF NOT trusted_service AND actor_id IS NULL THEN
    RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
  END IF;
  admin_aal2 := coalesce(auth.jwt() ->> 'aal' = 'aal2'
    AND public.has_role(actor_id, 'admin'::public.app_role), false);
  FOR parent_id IN SELECT DISTINCT id FROM unnest(parent_ids) AS ids(id) ORDER BY id LOOP
    SELECT c.user_id, c.deleted_at INTO owner_id, archived_at
      FROM public.contacts c WHERE c.id = parent_id FOR UPDATE;
    IF NOT FOUND AND TG_OP = 'DELETE' AND pg_trigger_depth() > 1 THEN CONTINUE; END IF;
    IF NOT trusted_service AND (NOT FOUND OR parent_id IS NULL
      OR NOT (admin_aal2 OR (owner_id IS NOT DISTINCT FROM actor_id AND archived_at IS NULL))) THEN
      RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
    END IF;
  END LOOP;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$function$;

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
       AND lower(btrim(coalesce(full_name, ''))) = lower(v_contato)
     LIMIT 1;
  END IF;

  IF v_contact_id IS NULL THEN
    INSERT INTO public.contacts (company_id, full_name, email, phone)
    VALUES (v_company_id, v_contato, v_email, v_phone)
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

COMMIT;
