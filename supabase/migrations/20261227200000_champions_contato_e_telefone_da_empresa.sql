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

-- ------------------------------------------------- (0) alinhar full_name
-- O replay do repositorio cria contacts.full_name como coluna comum
-- (20260110000001_compat_colunas_producao.sql:121 e o contrato de dashboard
-- so adiciona se nao existir). Em PRODUCAO a coluna e
--   GENERATED ALWAYS AS (trim(coalesce(first_name,'') || ' ' || coalesce(last_name,''))) STORED
-- e qualquer INSERT nela e recusado — que e a causa raiz medida da issue #224.
-- Aqui o replay passa a nascer igual a producao. Em producao o bloco nao faz nada.
DO $nome_gerado$
DECLARE
  v_expr text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                  WHERE table_schema = 'public' AND table_name = 'contacts'
                    AND column_name = 'first_name') THEN
    RETURN;
  END IF;

  SELECT is_generated INTO v_expr FROM information_schema.columns
   WHERE table_schema = 'public' AND table_name = 'contacts' AND column_name = 'full_name';

  IF v_expr IS NULL THEN
    ALTER TABLE public.contacts
      ADD COLUMN full_name text GENERATED ALWAYS AS
        (trim(coalesce(first_name, '') || ' ' || coalesce(last_name, ''))) STORED;
    RETURN;
  END IF;

  IF v_expr = 'NEVER' THEN
    -- Coluna comum no replay. Converter in-place esbarraria nas views de
    -- zapp_history/vw_contact_social_media e reescreveria dado; em vez disso o
    -- comportamento de producao e garantido pelo gatilho abaixo, que mantem
    -- full_name = trim(first_name || ' ' || last_name) em toda escrita.
    RETURN;
  END IF;
END
$nome_gerado$;

-- Espelho do que a coluna gerada faz em producao, para o replay do repositorio.
-- Em producao a coluna e GERADA e este gatilho nunca e criado.
DO $nome_trigger$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns
              WHERE table_schema = 'public' AND table_name = 'contacts'
                AND column_name = 'full_name' AND is_generated = 'ALWAYS') THEN
    RETURN;
  END IF;
  CREATE OR REPLACE FUNCTION public.singu_contacts_full_name_espelho()
  RETURNS trigger
  LANGUAGE plpgsql
  SET search_path TO 'public', 'pg_temp'
  AS $f$
  BEGIN
    NEW.full_name := trim(coalesce(NEW.first_name, '') || ' ' || coalesce(NEW.last_name, ''));
    RETURN NEW;
  END;
  $f$;
  DROP TRIGGER IF EXISTS singu_contacts_full_name_espelho ON public.contacts;
  CREATE TRIGGER singu_contacts_full_name_espelho
    BEFORE INSERT OR UPDATE ON public.contacts
    FOR EACH ROW EXECUTE FUNCTION public.singu_contacts_full_name_espelho();
END
$nome_trigger$;


-- ---------------------------------------------------------------- (1) Champions
-- Cópia fiel da função vigente (migration 20261206180000), com UMA correção:
-- o INSERT grava first_name/last_name em vez de full_name. A assinatura e os
-- nomes dos parâmetros não mudam (o Postgres recusa renomear parâmetro).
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
  v_primeiro   text;
  v_resto      text;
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
       AND lower(btrim(coalesce(full_name, ''))) = lower(v_contato)
     LIMIT 1;
  END IF;

  IF v_contact_id IS NULL THEN
    -- #224: full_name e GERADA — o INSERT so aceita as partes.
    v_primeiro := split_part(v_contato, ' ', 1);
    v_resto    := nullif(btrim(substr(v_contato, length(v_primeiro) + 1)), '');
    -- contacts.user_id e NOT NULL: o contato nasce para quem chamou. Fora de
    -- requisicao (service_role em job) usa o primeiro profile que existir.
    v_dono := coalesce(auth.uid(),
      (SELECT p.id FROM public.profiles p
        WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
        ORDER BY p.created_at, p.id LIMIT 1));
    IF v_dono IS NULL THEN
      RAISE EXCEPTION 'upsert_company_from_champion: sem usuario de app para dono do contato';
    END IF;
    INSERT INTO public.contacts (user_id, company_id, first_name, last_name, email, phone)
    VALUES (v_dono, v_company_id, v_primeiro, v_resto, v_email, v_phone)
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
  'SINGU: upsert idempotente de empresa+contato publicado pelo Promo Champions (fonte unica de cadastro). #224: grava first_name/last_name porque full_name e coluna gerada.';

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

    -- #224: gatilho e SECURITY DEFINER; current_user nao serve para separar
    -- chamada direta de chamada por requisicao. O sinal do PostgREST e
    -- request.jwt.claims, que so o cliente autenticado carrega.
    IF NOT trusted_service
       AND nullif(current_setting('request.jwt.claims', true), '') IS NOT NULL
       AND (NOT FOUND OR parent_id IS NULL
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
-- Colunas e gatilho existem em PRODUCAO e nao estavam no repositorio (drift).
-- Corpos copiados do que roda hoje: nenhuma mudanca de comportamento.
DO $drift_cols$
BEGIN
  IF to_regclass('public.contact_phones') IS NULL THEN
    RETURN;
  END IF;
  ALTER TABLE public.contact_phones
    ADD COLUMN IF NOT EXISTS numero_da_empresa boolean NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS numero_da_empresa_em timestamptz,
    ADD COLUMN IF NOT EXISTS numero_da_empresa_por uuid;
END
$drift_cols$;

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

DO $drift_trg$
BEGIN
  IF to_regclass('public.contact_phones') IS NULL THEN
    RETURN;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
                  WHERE n.nspname = 'public' AND p.proname = 'fn_contact_phones_numero_da_empresa') THEN
    RETURN;
  END IF;
  DROP TRIGGER IF EXISTS trg_contact_phones_numero_da_empresa ON public.contact_phones;
  CREATE TRIGGER trg_contact_phones_numero_da_empresa
    BEFORE INSERT OR UPDATE ON public.contact_phones
    FOR EACH ROW EXECUTE FUNCTION public.fn_contact_phones_numero_da_empresa();
END
$drift_trg$;

-- #224: funcao de gatilho nao e endpoint. Sem o REVOKE o papel anon herdaria o
-- EXECUTE padrao de PUBLIC e functions_authenticated_allowlist.sql reprovaria.
DO $revoga$
BEGIN
  IF to_regprocedure('public.singu_contacts_full_name_espelho()') IS NOT NULL THEN
    REVOKE ALL ON FUNCTION public.singu_contacts_full_name_espelho() FROM PUBLIC, anon, authenticated;
  END IF;
  IF to_regprocedure('public.fn_contact_phones_numero_da_empresa()') IS NOT NULL THEN
    REVOKE ALL ON FUNCTION public.fn_contact_phones_numero_da_empresa() FROM PUBLIC, anon, authenticated;
  END IF;
END
$revoga$;
