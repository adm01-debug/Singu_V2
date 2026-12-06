-- Fixture mínimo para rbac_has_role_nao_expoe_papeis.sql: roles do PostgREST, auth.uid() e
-- user_roles com a RLS em vigor antes da migration 20261204120000.
DO $$
BEGIN
  -- as roles de grupo são do cluster, não do banco: em banco reaproveitado elas já existem
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN CREATE ROLE service_role NOLOGIN; END IF;
END $$;
CREATE SCHEMA IF NOT EXISTS auth;
GRANT USAGE ON SCHEMA auth TO anon, authenticated, service_role;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE
  AS $$ SELECT nullif(coalesce(
  nullif(current_setting('request.jwt.claim.sub', true), ''),
  nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'
), '')::uuid $$;
-- gen_random_uuid() ? nativo (pgcrypto s? vem como extens?o no PG12-; no 16 o CREATE EXTENSION
-- pgcrypto em public colide com public.gen_random_uuid() e derruba o backend).
-- persona: usuário de banco usado pelo teste para que a RLS seja realmente aplicada
-- (SET ROLE dentro de bloco DO, ou leitura como superusuário, esconde o vazamento)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'persona') THEN CREATE ROLE persona NOLOGIN; END IF;
END $$;
DO $$
BEGIN
  IF NOT pg_has_role('persona', 'authenticated', 'MEMBER') THEN GRANT authenticated TO persona; END IF;
END $$;
DO $$ BEGIN CREATE TYPE public.app_role AS ENUM ('admin', 'salesperson'); EXCEPTION WHEN duplicate_object THEN NULL; END $$;
CREATE TABLE public.user_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  role public.app_role NOT NULL
);
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT USAGE ON SCHEMA auth TO persona;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
GRANT SELECT ON public.user_roles TO authenticated, persona;
-- Mesmas policies da produção (listado por pg_policies): sem a de admin o ramo de admin
-- do has_role antigo não acha o papel e o teste passaria por engano.
CREATE POLICY "Users can view their own roles" ON public.user_roles
  FOR SELECT TO authenticated, persona USING ((SELECT auth.uid()) = user_id);

INSERT INTO public.user_roles (user_id, role)
SELECT u.user_id, u.role
  FROM (VALUES
    ('11111111-1111-1111-1111-111111111111'::uuid, 'admin'::public.app_role),
    ('22222222-2222-2222-2222-222222222222'::uuid, 'salesperson'::public.app_role),
    ('33333333-3333-3333-3333-333333333333'::uuid, 'salesperson'::public.app_role)
  ) AS u(user_id, role)
 WHERE NOT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = u.user_id AND r.role = u.role);
DO $$
BEGIN
  IF NOT pg_has_role('service_role', 'persona', 'MEMBER') THEN GRANT persona TO service_role; END IF;
END $$;
