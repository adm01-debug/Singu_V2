-- Issue #224 — dois defeitos medidos em produção em 27/12/2026.
--
-- (1) A integração do Promo Champions não criava contato.
--     public.upsert_company_from_champion gravava em contacts.full_name, que é
--     coluna GERADA (first_name || last_name). O Postgres recusa a gravação:
--     "cannot insert a non-DEFAULT value into column full_name".
--     Correção: dividir o nome recebido em first_name/last_name.
--     O nome é sempre "Primeiro Resto"; sem espaço, tudo vai para first_name.
--
-- (2) Confirmar telefone dependia de uma pessoa só.
--     As policies de public.contact_phones JÁ deixam o vendedor da carteira
--     gravar (contact_phones_carteira e a RESTRICTIVE
--     contact_relation_active_owner_or_admin usam fn_carteira_minhas_empresas()).
--     O que barrava era o gatilho BEFORE serialize_contact_relation_write ->
--     guard_contact_relation_write(), que só aceitava o DONO do contato, admin
--     em aal2 ou service_role, e devolvia 'Contact relation write forbidden'.
--     Resultado: o vendedor via o botão "este número é da empresa" e recebia
--     erro, embora a empresa estivesse na carteira dele.
--     Correção: o guard passa a aceitar também o vendedor que tem a empresa do
--     contato na carteira — exatamente a mesma regra já usada pelas policies,
--     para não criar uma terceira regra de autorização.
--
-- Nenhuma das duas afrouxa acesso a dado de fora da carteira: a carteira é
-- calculada por fn_carteira_minhas_empresas(), que já é a base do SELECT e do
-- UPDATE de contact_phones hoje.
--
-- Também registra em migration o gatilho fn_contact_phones_numero_da_empresa,
-- que existe em produção e não estava no repositório (drift). O corpo é cópia
-- fiel do que roda hoje: nenhuma mudança de comportamento.

-- ---------------------------------------------------------------- (1) Champions
CREATE OR REPLACE FUNCTION public.upsert_company_from_champion(
  p_cnpj text,
  p_nome_fantasia text,
  p_razao_social text DEFAULT NULL,
  p_contato text DEFAULT NULL,
  p_email text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_company_id uuid;
  v_contact_id uuid;
  v_cnpj       text := nullif(btrim(regexp_replace(coalesce(p_cnpj, ''), '\D', '', 'g')), '');
  v_nome       text := nullif(btrim(p_nome_fantasia), '');
  v_razao      text := nullif(btrim(p_razao_social), '');
  v_contato    text := nullif(btrim(p_contato), '');
  v_email      text := nullif(lower(btrim(p_email)), '');
  v_phone      text := NULL;
  v_primeiro   text;
  v_resto      text;
BEGIN
  IF v_cnpj IS NULL THEN
    RAISE EXCEPTION 'upsert_company_from_champion: CNPJ obrigatório';
  END IF;

  SELECT id INTO v_company_id
    FROM public.companies
   WHERE regexp_replace(coalesce(cnpj, ''), '\D', '', 'g') = v_cnpj
   LIMIT 1;

  IF v_company_id IS NULL THEN
    INSERT INTO public.companies (name, cnpj, razao_social)
    VALUES (coalesce(v_nome, v_razao, v_cnpj), v_cnpj, v_razao)
    RETURNING id INTO v_company_id;
  ELSE
    UPDATE public.companies
       SET name        = coalesce(name, v_nome),
           razao_social = coalesce(razao_social, v_razao)
     WHERE id = v_company_id;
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
    -- full_name é GERADA: só entram as partes.
    v_primeiro := split_part(v_contato, ' ', 1);
    v_resto    := nullif(btrim(substr(v_contato, length(v_primeiro) + 1)), '');
    INSERT INTO public.contacts (company_id, first_name, last_name, email, phone)
    VALUES (v_company_id, v_primeiro, v_resto, v_email, v_phone)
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

COMMENT ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) IS
  'SINGU: upsert idempotente de empresa+contato publicado pelo Promo Champions (fonte unica de cadastro). #224: divide o nome em first_name/last_name porque full_name e coluna gerada.';

REVOKE ALL ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) TO service_role;

-- ------------------------------------------------- (2) telefone da empresa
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
  company_id_do_contato uuid;
  na_carteira boolean;
BEGIN
  IF TG_OP <> 'INSERT' THEN parent_ids := array_append(parent_ids, OLD.contact_id); END IF;
  IF TG_OP <> 'DELETE' THEN parent_ids := array_append(parent_ids, NEW.contact_id); END IF;
  IF NOT trusted_service AND actor_id IS NULL THEN
    RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
  END IF;
  admin_aal2 := coalesce(auth.jwt() ->> 'aal' = 'aal2'
    AND public.has_role(actor_id, 'admin'::public.app_role), false);
  FOR parent_id IN SELECT DISTINCT id FROM unnest(parent_ids) AS ids(id) ORDER BY id LOOP
    SELECT c.user_id, c.deleted_at, c.company_id
      INTO owner_id, archived_at, company_id_do_contato
      FROM public.contacts c WHERE c.id = parent_id FOR UPDATE;
    IF NOT FOUND AND TG_OP = 'DELETE' AND pg_trigger_depth() > 1 THEN CONTINUE; END IF;

    -- #224: quem tem a empresa do contato na carteira é vendedor responsável.
    -- Mesma regra que as policies de contact_phones já aplicam.
    na_carteira := false;
    IF FOUND AND archived_at IS NULL AND company_id_do_contato IS NOT NULL THEN
      na_carteira := company_id_do_contato IN (SELECT public.fn_carteira_minhas_empresas());
    END IF;

    IF NOT trusted_service AND (NOT FOUND OR parent_id IS NULL
      OR NOT (admin_aal2
              OR (owner_id IS NOT DISTINCT FROM actor_id AND archived_at IS NULL)
              OR na_carteira)) THEN
      RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
    END IF;
  END LOOP;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$function$;

COMMENT ON FUNCTION public.guard_contact_relation_write() IS
  'SINGU: dono do contato, admin aal2, service_role ou vendedor com a empresa na carteira (issue #224).';

-- --------------------------------------- (3) drift: numero_da_empresa
-- Cópia fiel do que roda em produção. Cria em banco que não tem a função
-- (o descartável do CI) e não altera o comportamento em produção.
DO $drift$
BEGIN
  IF to_regprocedure('public.fn_contact_phones_numero_da_empresa()') IS NULL THEN
    CREATE FUNCTION public.fn_contact_phones_numero_da_empresa()
    RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public', 'pg_temp'
    AS $f$
    DECLARE
      v_antes boolean := TG_OP = 'UPDATE' AND OLD.numero_da_empresa;
    BEGIN
      IF NEW.phone_type::text IN ('celular_pessoal', 'invalido')
         OR (v_antes AND NEW.numero_normalizado IS DISTINCT FROM OLD.numero_normalizado)
         OR (NOT v_antes AND auth.uid() IS NULL) THEN
        NEW.numero_da_empresa := false;
      END IF;
      IF NOT coalesce(NEW.numero_da_empresa, false) THEN
        NEW.numero_da_empresa := false;
        NEW.numero_da_empresa_em := NULL;
        NEW.numero_da_empresa_por := NULL;
      ELSIF v_antes THEN
        NEW.numero_da_empresa_em := OLD.numero_da_empresa_em;
        NEW.numero_da_empresa_por := OLD.numero_da_empresa_por;
      ELSE
        NEW.numero_da_empresa_em := now();
        NEW.numero_da_empresa_por := auth.uid();
      END IF;
      RETURN NEW;
    END;
    $f$;
  END IF;
END
$drift$;
