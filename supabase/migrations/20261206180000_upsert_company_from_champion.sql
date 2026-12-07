-- Recebe um cliente publicado pelo Promo Champions (edge function
-- publish-client-to-singu) e faz upsert idempotente em companies + contacts.
--
-- Contexto: o Singu e a fonte da verdade de empresas e contatos do ecossistema
-- (clientes, fornecedores e transportadoras). O Champions vinha mantendo uma
-- copia propria em public.clients, que divergia. Esta RPC e o ponto de entrada
-- oficial para o CRM publicar cadastro aqui, via HTTP autenticado por secret.
--
-- Idempotencia: casa a empresa por nome_crm (normalizado, case-insensitive) e o
-- contato por (company_id, email) quando houver email, senao por
-- (company_id, full_name). Reexecutar o mesmo lote nao duplica nada.

CREATE OR REPLACE FUNCTION public.upsert_company_from_champion(
  p_name text,
  p_contact_name text DEFAULT NULL,
  p_email text DEFAULT NULL,
  p_phone text DEFAULT NULL,
  p_source text DEFAULT 'promo-champions'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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
$$;

COMMENT ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) IS
  'SINGU: upsert idempotente de empresa+contato publicado pelo Promo Champions (fonte unica de cadastro).';

REVOKE ALL ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) TO service_role;