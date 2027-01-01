-- Desfazer o E259 (revisão do lead e junção do cadastro pendente), na ordem inversa: 180000, 171000, 170000.
--
-- Nada se apaga: antes de tirar tabela, coluna ou índice, a volta para com erro se houver linha guardada.
-- O que a PR apenas reescreveu volta ao corpo que estava na main.

SET lock_timeout TO '5s';
BEGIN;
-- A tabela pode não existir se a 180000 nunca subiu: cria a mesma chave estrangeira para a conferência funcionar.
CREATE TABLE IF NOT EXISTS public.lead_vinculo_revisao (id uuid);
CREATE TABLE IF NOT EXISTS public.contato_fusoes (id uuid, empresa_do_certo uuid);
SET LOCAL client_min_messages TO warning;
-- Uma transação só: erro em qualquer ponto desfaz a volta inteira.


-- ===== 20270101180000_revisao_liga_o_lead =====

DROP TRIGGER IF EXISTS trg_fila_revisao_ligar_lead ON public.fila_revisao;
DROP FUNCTION IF EXISTS public.revisao_lead_desfazer(uuid);
DROP FUNCTION IF EXISTS public.revisao_lead_nenhum(uuid, text);
DROP FUNCTION IF EXISTS public.revisao_lead_vincular(uuid, uuid, text);
DROP FUNCTION IF EXISTS public.fn_revisao_lead_abrir(uuid);
DROP FUNCTION IF EXISTS public.fn_fila_revisao_ligar_lead();
DROP FUNCTION IF EXISTS public.fn_lead_vinculo_aplicar(uuid, uuid, text);
DROP FUNCTION IF EXISTS public.fn_contato_retrato(uuid, uuid);
DROP FUNCTION IF EXISTS public.revisao_lead_candidatos(uuid);
DROP FUNCTION IF EXISTS public.fn_lead_do_caso(uuid);
DO $chk$
BEGIN
  IF (SELECT count(*) FROM public.lead_vinculo_revisao) > 0 THEN
    RAISE EXCEPTION 'lead_vinculo_revisao tem % linha(s): nada se apaga. Decida o que fazer com os registros antes de desfazer.',
      (SELECT count(*) FROM public.lead_vinculo_revisao) USING ERRCODE = 'dependent_objects_still_exist';
  END IF;
END;
$chk$;

DROP TABLE IF EXISTS public.lead_vinculo_revisao;

-- revisao_fila_listar volta ao corpo de producao (sem o EXISTS em lead_vinculo_revisao).
CREATE OR REPLACE FUNCTION public.revisao_fila_listar(p_tipo text DEFAULT NULL::text, p_status text DEFAULT 'pendente'::text, p_limite integer DEFAULT 100, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, tipo text, chave_origem text, origem text, payload jsonb, status text, decidido_por uuid, decidido_em timestamp with time zone, motivo text, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT f.id, f.tipo, f.chave_origem, f.origem, f.payload, f.status, f.decidido_por, f.decidido_em, f.motivo, f.created_at
  FROM public.fila_revisao f
  WHERE (p_tipo IS NULL OR f.tipo = p_tipo)
    AND (p_status IS NULL OR f.status = p_status)
  ORDER BY (f.status = 'pendente') DESC, f.created_at ASC, f.id
  LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$;

-- fila_revisao_guarda volta ao corpo da main (sem a exceção da volta do caso).
CREATE OR REPLACE FUNCTION public.fila_revisao_guarda()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $function$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN
    RAISE EXCEPTION 'Casos da fila de revisão não podem ser apagados (dono, 25/12/2026).'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF OLD.status <> 'pendente' THEN
    RAISE EXCEPTION 'Caso % já foi decidido (%); a decisão é definitiva.', OLD.id, OLD.status
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF NEW.tipo IS DISTINCT FROM OLD.tipo OR NEW.chave_origem IS DISTINCT FROM OLD.chave_origem
     OR NEW.origem IS DISTINCT FROM OLD.origem OR NEW.payload IS DISTINCT FROM OLD.payload
     OR NEW.created_at IS DISTINCT FROM OLD.created_at OR NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'Na fila de revisão só a decisão muda; tipo, chave, origem e proposta ficam como chegaram.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END;
$function$;

-- ===== 20270101171000_volta_da_juncao_com_empresa_trocada =====

DROP INDEX IF EXISTS public.idx_contact_emails_email_minusculo;
DROP TRIGGER IF EXISTS trg_contato_fusao_empresa_volta ON public.contato_fusoes;
DROP TRIGGER IF EXISTS trg_contato_fusao_empresa ON public.contato_fusoes;
DROP FUNCTION IF EXISTS public.fn_contato_fusao_empresa();

DO $chk$
BEGIN
  IF (SELECT count(*) FROM public.contato_fusoes WHERE empresa_do_certo IS NOT NULL) > 0 THEN
    RAISE EXCEPTION 'contato_fusoes.empresa_do_certo tem % valor(es): nada se apaga. Guarde o dado antes de desfazer.',
      (SELECT count(*) FROM public.contato_fusoes WHERE empresa_do_certo IS NOT NULL) USING ERRCODE = 'dependent_objects_still_exist';
  END IF;
END;
$chk$;
ALTER TABLE public.contato_fusoes DROP COLUMN IF EXISTS empresa_do_certo;

-- ===== 20270101170000_juntar_cadastro_pendente =====

DO $chk$
BEGIN
  IF (SELECT count(*) FROM public.contato_fusoes) > 0 THEN
    RAISE EXCEPTION 'contato_fusoes tem % linha(s): nada se apaga. Decida o que fazer com as junções antes de desfazer.',
      (SELECT count(*) FROM public.contato_fusoes) USING ERRCODE = 'dependent_objects_still_exist';
  END IF;
END;
$chk$;

DROP FUNCTION IF EXISTS public.contato_fusao_desfazer(uuid);
DROP FUNCTION IF EXISTS public.contato_juntar_pendente(uuid, uuid, text, boolean, text);
DROP FUNCTION IF EXISTS public.contato_pendente_parecidos(uuid);
DROP TABLE IF EXISTS public.contato_fusoes;
DROP FUNCTION IF EXISTS public.fn_contato_referencias();

-- guard_contact_relation_write volta ao corpo de producao (sem a juncao em juntando).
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

-- A 170000 reescreve fn_contato_nao_contatar: volta ao corpo que o banco tinha em producao.
CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar(p_contact_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $function$ SELECT EXISTS (SELECT 1 FROM public.contato_nao_contatar n WHERE n.contact_id = p_contact_id AND n.situacao = 'valendo') $function$;

COMMIT;