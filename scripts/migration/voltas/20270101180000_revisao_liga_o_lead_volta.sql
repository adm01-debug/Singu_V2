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
DROP FUNCTION IF EXISTS public.revisao_fila_listar(uuid, integer, integer);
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

-- A 170000 reescreve fn_contato_nao_contatar: volta ao corpo que o banco tinha (conferido no clone antes da ida).
CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar(p_contact_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT EXISTS (
    SELECT 1 FROM public.contato_nao_contatar n WHERE n.situacao IN ('valendo', 'a_confirmar') AND n.contact_id IN (
      SELECT p_contact_id
      UNION ALL SELECT o.contact_id FROM public.contact_phones m JOIN public.contact_phones o
        ON public.whatsapp_phone_key(o.numero_normalizado::text) = public.whatsapp_phone_key(m.numero_normalizado::text) WHERE m.contact_id = p_contact_id
      UNION ALL SELECT o.contact_id FROM public.contact_emails m JOIN public.contact_emails o ON lower(o.email::text) = lower(m.email::text) WHERE m.contact_id = p_contact_id));
$fn$;

COMMIT;