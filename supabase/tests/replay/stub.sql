-- BD-1: stub de infraestrutura Supabase para o drill "replay desde banco vazio".
-- A imagem supabase/postgres entrega auth/storage/realtime VAZIOS; colunas e funcoes
-- reais sao criadas pelos servicos Go/Realtime em runtime. Este stub reproduz o minimo
-- que os servicos criam, para que as migrations do app sejam exercitadas isoladamente.
CREATE SCHEMA IF NOT EXISTS auth;
-- Lida no lote do zapp_history (20260408*), que o repositorio tem mas a producao nunca aplicou. As regras de arquivo
-- (20261231130000) tocam nela; sem o schema a primeira migration que a cita cai com 3F000 num banco novo.
CREATE SCHEMA IF NOT EXISTS zapp_history;
CREATE SCHEMA IF NOT EXISTS storage;
CREATE SCHEMA IF NOT EXISTS realtime;
CREATE SCHEMA IF NOT EXISTS extensions;
-- Criado pelo CLI no link; a migration 20261224130000 grava nele.
CREATE SCHEMA IF NOT EXISTS supabase_migrations;

DO $$ BEGIN CREATE ROLE anon NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE authenticated NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE service_role NOLOGIN BYPASSRLS; EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE authenticator NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN CREATE ROLE dashboard_user NOLOGIN; EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- auth helpers (created by GoTrue). DROP+CREATE porque no supabase/postgres os
-- originais pertencem a supabase_auth_admin e nao podem ser substituidos.
DROP FUNCTION IF EXISTS auth.jwt() CASCADE;
DROP FUNCTION IF EXISTS auth.uid() CASCADE;
DROP FUNCTION IF EXISTS auth.role() CASCADE;
DROP FUNCTION IF EXISTS auth.email() CASCADE;
CREATE OR REPLACE FUNCTION auth.jwt() RETURNS jsonb LANGUAGE sql STABLE
  AS $$ SELECT coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;
-- Como no Supabase: a sessão chega em request.jwt.claim.<campo> ou no JSON request.jwt.claims.
CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE
  AS $$ SELECT coalesce(nullif(current_setting('request.jwt.claim.sub', true), ''),
                        nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')::uuid $$;
CREATE OR REPLACE FUNCTION auth.role() RETURNS text LANGUAGE sql STABLE
  AS $$ SELECT coalesce(nullif(current_setting('request.jwt.claim.role', true), ''),
                        nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role', 'anon') $$;
CREATE OR REPLACE FUNCTION auth.email() RETURNS text LANGUAGE sql STABLE
  AS $$ SELECT coalesce(nullif(current_setting('request.jwt.claim.email', true), ''),
                        nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'email', '') $$;

CREATE TABLE IF NOT EXISTS auth.users (
  instance_id uuid, id uuid PRIMARY KEY DEFAULT gen_random_uuid(), aud varchar(255),
  role varchar(255), email varchar(255), encrypted_password varchar(255),
  email_confirmed_at timestamptz, invited_at timestamptz, confirmation_token varchar(255),
  confirmation_sent_at timestamptz, recovery_token varchar(255), recovery_sent_at timestamptz,
  email_change_token_new varchar(255), email_change varchar(255), email_change_sent_at timestamptz,
  last_sign_in_at timestamptz, raw_app_meta_data jsonb, raw_user_meta_data jsonb,
  is_super_admin boolean, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(),
  phone text, phone_confirmed_at timestamptz, phone_change text DEFAULT '',
  phone_change_token varchar(255), phone_change_sent_at timestamptz,
  email_change_token_current varchar(255) DEFAULT '', email_change_confirm_status smallint DEFAULT 0,
  banned_until timestamptz, reauthentication_token varchar(255), reauthentication_sent_at timestamptz,
  is_sso_user boolean NOT NULL DEFAULT false, deleted_at timestamptz,
  is_anonymous boolean NOT NULL DEFAULT false
);
CREATE TABLE IF NOT EXISTS auth.identities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), provider_id text,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  identity_data jsonb NOT NULL, provider text NOT NULL, last_sign_in_at timestamptz,
  created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now()
);
CREATE TABLE IF NOT EXISTS auth.refresh_tokens (
  instance_id uuid, id bigserial PRIMARY KEY, token varchar(255), user_id varchar(255),
  revoked boolean, created_at timestamptz, updated_at timestamptz, parent varchar(255), session_id uuid
);
CREATE TABLE IF NOT EXISTS auth.sessions (
  id uuid PRIMARY KEY, user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz, updated_at timestamptz, factor_id uuid, aal text, not_after timestamptz
);
CREATE TABLE IF NOT EXISTS auth.audit_log_entries (
  instance_id uuid, id uuid PRIMARY KEY DEFAULT gen_random_uuid(), payload jsonb,
  created_at timestamptz DEFAULT now(), ip_address varchar(64) NOT NULL DEFAULT ''
);

-- storage (created by storage-api)
CREATE TABLE IF NOT EXISTS storage.buckets (
  id text PRIMARY KEY, name text NOT NULL, owner uuid, public boolean DEFAULT false,
  file_size_limit bigint, allowed_mime_types text[], avif_autodetection boolean DEFAULT false,
  created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now()
);
CREATE TABLE IF NOT EXISTS storage.objects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), bucket_id text REFERENCES storage.buckets(id),
  name text, owner uuid, owner_id text, version text, metadata jsonb, user_metadata jsonb,
  path_tokens text[], created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now(),
  last_accessed_at timestamptz
);

-- O storage-api instala a troca crua na tabela: sem regra de fila, o Storage concede os privilegios direto e a
-- regra de pasta (RLS) e o unico portao. A base de ensaio precisa disto, senao o 42501 vem do GRANT e nao da regra.
GRANT SELECT, INSERT, UPDATE, DELETE ON storage.objects TO anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON storage.buckets TO anon, authenticated, service_role;
ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
ALTER TABLE storage.buckets ENABLE ROW LEVEL SECURITY;

-- realtime (created by realtime server)
CREATE TABLE IF NOT EXISTS realtime.messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), topic text, extension text, payload jsonb,
  event text, private boolean DEFAULT false, inserted_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- helpers que a plataforma Supabase instala antes das migrations do app
DROP FUNCTION IF EXISTS public.update_updated_at_column() CASCADE;
CREATE OR REPLACE FUNCTION public.update_updated_at_column() RETURNS trigger
  LANGUAGE plpgsql AS $$ BEGIN NEW.updated_at = now(); RETURN NEW; END $$;
DROP FUNCTION IF EXISTS public.handle_updated_at() CASCADE;
CREATE OR REPLACE FUNCTION public.handle_updated_at() RETURNS trigger
  LANGUAGE plpgsql AS $$ BEGIN NEW.updated_at = now(); RETURN NEW; END $$;

GRANT USAGE ON SCHEMA extensions, auth, storage, realtime, public TO anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA auth TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA auth TO service_role;

-- extensoes no schema `extensions` (como o Supabase instala)
DO $$ BEGIN CREATE EXTENSION IF NOT EXISTS "vector" WITH SCHEMA extensions; EXCEPTION WHEN OTHERS THEN NULL; END $$;
DO $$ BEGIN CREATE EXTENSION IF NOT EXISTS pgmq SCHEMA pgmq; EXCEPTION WHEN OTHERS THEN NULL; END $$;
DO $$ BEGIN CREATE EXTENSION IF NOT EXISTS pgsodium; EXCEPTION WHEN OTHERS THEN NULL; END $$;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS unaccent WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;

-- immutable_unaccent: helper criado pela plataforma Supabase
DROP FUNCTION IF EXISTS public.immutable_unaccent(text) CASCADE;
CREATE OR REPLACE FUNCTION public.immutable_unaccent(text) RETURNS text
  LANGUAGE sql IMMUTABLE PARALLEL SAFE STRICT
  AS $$ SELECT extensions.unaccent($1) $$;

-- realtime helpers (criados pelo realtime server)
DROP FUNCTION IF EXISTS realtime.topic() CASCADE;
CREATE OR REPLACE FUNCTION realtime.topic() RETURNS text
  LANGUAGE sql STABLE AS $$ SELECT coalesce(nullif(current_setting('realtime.topic', true), ''), '') $$;
CREATE OR REPLACE FUNCTION realtime.messages_read_check() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RETURN NEW; END $$;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname='realtime' AND tablename='messages')
     AND NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname='messages_read_check') THEN
    EXECUTE 'CREATE TRIGGER messages_read_check BEFORE INSERT ON realtime.messages
             FOR EACH ROW EXECUTE FUNCTION realtime.messages_read_check()';
  END IF;
END $$;

-- publication do Realtime (criada pelo supabase/postgres)
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    CREATE PUBLICATION supabase_realtime;
  END IF;
END $$;

ALTER TABLE storage.buckets ADD COLUMN IF NOT EXISTS public boolean DEFAULT false;
ALTER TABLE storage.buckets ADD COLUMN IF NOT EXISTS file_size_limit bigint;
ALTER TABLE storage.buckets ADD COLUMN IF NOT EXISTS allowed_mime_types text[];
ALTER TABLE storage.buckets ADD COLUMN IF NOT EXISTS avif_autodetection boolean DEFAULT false;

-- storage helpers (criados pela storage-api)
DROP FUNCTION IF EXISTS storage.foldername(text) CASCADE;
CREATE OR REPLACE FUNCTION storage.foldername(name text) RETURNS text[]
  LANGUAGE plpgsql AS $$ DECLARE _parts text[]; BEGIN
    _parts := string_to_array(name, '/'); RETURN _parts[1:array_length(_parts,1)-1]; END $$;
DROP FUNCTION IF EXISTS storage.filename(text) CASCADE;
CREATE OR REPLACE FUNCTION storage.filename(name text) RETURNS text
  LANGUAGE plpgsql AS $$ DECLARE _parts text[]; BEGIN
    _parts := string_to_array(name, '/'); RETURN _parts[array_length(_parts,1)]; END $$;
DROP FUNCTION IF EXISTS storage.extension(text) CASCADE;
CREATE OR REPLACE FUNCTION storage.extension(name text) RETURNS text
  LANGUAGE plpgsql AS $$ DECLARE _filename text; _ext text; BEGIN
    _filename := storage.filename(name);
    IF position('.' in _filename) = 0 THEN RETURN ''; END IF;
    _ext := substring(_filename from '\.([^\.]*)$'); RETURN lower(_ext); END $$;

-- public.zz_rt_pol existe em producao sem migration que a crie (drift SEGU-034).
-- O stub reproduz a forma real (colunas e grants abertos a authenticated) para o
-- replay exercitar a migration que fecha RLS/grants nela. Sem isso, o replay de um
-- banco vazio falha numa migration que so apertava um objeto inexistente.
CREATE TABLE IF NOT EXISTS public.zz_rt_pol (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  table_name text NOT NULL,
  date_column text NOT NULL,
  retention_days integer NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  extra_where text,
  description text,
  last_run_at timestamptz,
  last_deleted_count bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.zz_rt_pol TO anon, authenticated, service_role;

-- public.trigger_templates existe em producao antes das migrations e a
-- 20261206031500 troca a policy aberta pelo controle por dono. Num banco vazio a
-- tabela nao nascia ate a 20261207245000 (07/12), depois do bloco de policy, entao
-- o replay nunca exercitava aquele trecho. O stub antecipa a forma de producao
-- (colunas da 20261207245000) para o passo rodar de verdade; `CREATE TABLE IF NOT
-- EXISTS` na 20261207245000 vira no-op e as constraints entram depois.
CREATE TABLE IF NOT EXISTS public.trigger_templates (
  id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
  trigger_type_id uuid,
  template_type character varying(50) NOT NULL,
  title character varying(200) NOT NULL,
  content text NOT NULL,
  trigger_application text,
  best_for text[],
  combine_with uuid[],
  is_active boolean DEFAULT true,
  success_rate numeric(5,2) DEFAULT 0,
  usage_count integer DEFAULT 0,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now(),
  created_by uuid
);
ALTER TABLE public.trigger_templates ENABLE ROW LEVEL SECURITY;
CREATE POLICY trigger_templates_owner_access ON public.trigger_templates
  FOR ALL TO authenticated USING (true) WITH CHECK (true);
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.trigger_templates TO authenticated, service_role;

-- public._stg_pac_nums: staging de carga criada fora de migration, com RLS ligada,
-- sem policy e com grant aberto ao authenticated.
CREATE TABLE IF NOT EXISTS public._stg_pac_nums (
  numero text,
  uf text,
  regiao text,
  criado_em timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public._stg_pac_nums ENABLE ROW LEVEL SECURITY;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public._stg_pac_nums TO anon, authenticated, service_role;
