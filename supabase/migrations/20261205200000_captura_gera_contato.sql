-- FLX-04/FLX-05: captura de marketing passa a gerar contato.
--
-- Antes: submit_public_form gravava form_submissions e touchpoint com
-- contact_id NULL; landing_page_submissions nao tinha consumer nenhum e
-- landing_pages.submission_count nunca era incrementado (a lista mostrava
-- sempre "0 leads"). Resultado: lead capturado nunca entrava no CRM.
--
-- Agora: uma funcao de upsert deduplica por telefone/e-mail dentro do mesmo
-- dono; triggers em form_submissions e landing_page_submissions chamam essa
-- funcao e preenchem contact_id / contador. A logica fica no banco para valer
-- para qualquer caminho de escrita (RPC, edge function ou insert direto).

-- =========================
-- Dedupe de contato
-- =========================
-- Normaliza telefone para comparacao: mantem so digitos e remove DDI 55 quando
-- sobra DDD + numero (10 ou 11 digitos), de modo que "+55 11 98765-4321" e
-- "11987654321" caiam no mesmo valor.
CREATE OR REPLACE FUNCTION public.normalize_phone_capture(_phone TEXT)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
SET search_path = public
AS $$
  SELECT CASE
    WHEN d IS NULL OR d = '' THEN NULL
    WHEN length(d) IN (12, 13) AND left(d, 2) = '55' THEN substr(d, 3)
    ELSE d
  END
  FROM (SELECT regexp_replace(COALESCE(_phone, ''), '[^0-9]', '', 'g') AS d) t;
$$;

REVOKE ALL ON FUNCTION public.normalize_phone_capture(TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.normalize_phone_capture(TEXT) TO service_role;

CREATE OR REPLACE FUNCTION public.upsert_contact_from_capture(
  _user_id UUID,
  _name TEXT,
  _email TEXT,
  _phone TEXT,
  _source TEXT,
  _payload JSONB DEFAULT '{}'::jsonb
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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
$$;

REVOKE ALL ON FUNCTION public.upsert_contact_from_capture(UUID, TEXT, TEXT, TEXT, TEXT, JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.upsert_contact_from_capture(UUID, TEXT, TEXT, TEXT, TEXT, JSONB) FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_contact_from_capture(UUID, TEXT, TEXT, TEXT, TEXT, JSONB) TO service_role;

-- =========================
-- form_submissions -> contato
-- =========================
ALTER TABLE public.form_submissions
  ADD COLUMN IF NOT EXISTS contact_id UUID REFERENCES public.contacts(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_form_submissions_contact ON public.form_submissions(contact_id);

CREATE OR REPLACE FUNCTION public.form_submissions_link_contact()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _name TEXT := COALESCE(NEW.data->>'name', NEW.data->>'nome', NEW.data->>'full_name');
  _email TEXT := COALESCE(NEW.data->>'email', NEW.data->>'e-mail');
  _phone TEXT := COALESCE(NEW.data->>'phone', NEW.data->>'telefone', NEW.data->>'whatsapp');
  _contact_id UUID;
BEGIN
  IF NEW.contact_id IS NULL THEN
    _contact_id := public.upsert_contact_from_capture(NEW.user_id, _name, _email, _phone, 'formulario', NEW.data);
    IF _contact_id IS NOT NULL THEN
      NEW.contact_id := _contact_id;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_form_submissions_link_contact ON public.form_submissions;
CREATE TRIGGER trg_form_submissions_link_contact
  BEFORE INSERT ON public.form_submissions
  FOR EACH ROW EXECUTE FUNCTION public.form_submissions_link_contact();

-- =========================
-- landing_page_submissions -> contato + contador
-- =========================
ALTER TABLE public.landing_page_submissions
  ADD COLUMN IF NOT EXISTS contact_id UUID REFERENCES public.contacts(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_lp_submissions_contact ON public.landing_page_submissions(contact_id);

CREATE OR REPLACE FUNCTION public.landing_page_submissions_link_contact()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _contact_id UUID;
BEGIN
  IF NEW.contact_id IS NULL THEN
    _contact_id := public.upsert_contact_from_capture(
      NEW.user_id,
      COALESCE(NEW.name, NEW.data->>'name', NEW.data->>'nome'),
      COALESCE(NEW.email, NEW.data->>'email'),
      COALESCE(NEW.phone, NEW.data->>'phone', NEW.data->>'telefone', NEW.data->>'whatsapp'),
      'landing_page',
      NEW.data
    );
    IF _contact_id IS NOT NULL THEN
      NEW.contact_id := _contact_id;
    END IF;
  END IF;

  UPDATE public.landing_pages
     SET submission_count = submission_count + 1
   WHERE id = NEW.landing_page_id;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_landing_page_submissions_link_contact ON public.landing_page_submissions;
CREATE TRIGGER trg_landing_page_submissions_link_contact
  BEFORE INSERT ON public.landing_page_submissions
  FOR EACH ROW EXECUTE FUNCTION public.landing_page_submissions_link_contact();

-- =========================
-- touchpoint com o contato resolvido (FLX-04)
-- =========================
CREATE OR REPLACE FUNCTION public.form_submissions_touchpoint_contact()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.contact_id IS NOT NULL THEN
    UPDATE public.attribution_touchpoints
       SET contact_id = NEW.contact_id
     WHERE source = 'form_submission'
       AND contact_id IS NULL
       AND user_id = NEW.user_id
       AND metadata->>'submission_id' = NEW.id::text;
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_form_submissions_touchpoint_contact ON public.form_submissions;
CREATE TRIGGER trg_form_submissions_touchpoint_contact
  AFTER INSERT ON public.form_submissions
  FOR EACH ROW EXECUTE FUNCTION public.form_submissions_touchpoint_contact();

-- =========================
-- backfill: contador das LPs existentes
-- =========================
UPDATE public.landing_pages lp
   SET submission_count = sub.total
  FROM (
    SELECT landing_page_id, COUNT(*)::int AS total
      FROM public.landing_page_submissions
     GROUP BY landing_page_id
  ) sub
 WHERE lp.id = sub.landing_page_id
   AND lp.submission_count <> sub.total;
