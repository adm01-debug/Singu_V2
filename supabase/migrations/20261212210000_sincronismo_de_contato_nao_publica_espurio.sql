-- Sincronismo interno de contato nao publica evento espurio.
--
-- Sintoma: todo contato novo publicava DOIS eventos na outbox: `contato.criado` e, no mesmo
-- instante, `contato.atualizado` com campos_alterados = ["whatsapp"]. Apareceu no gate de RLS na
-- fixture `tests/rls/eventos_cadastro_produtor.sql` (passo 11), que espera o `contato.criado`:
-- `ERROR: tipo do contato: contato.atualizado`. O fixture lia a outbox sem ORDER BY, e a ordem
-- fisica das duas linhas e arbitraria — por isso o mesmo codigo passou em runs anteriores.
--
-- Causa: cadeia de gatilhos do cadastro.
--   1. INSERT em `public.contacts` (o que a aplicacao pede);
--   2. gatilho AFTER INSERT grava o telefone/e-mail em `contact_phones` / `contact_emails`;
--   3. `trg_singu_sync_contact_phone` / `trg_singu_sync_contact_email` espelham de volta o valor
--      primario em `contacts.phone`/`whatsapp`/`email` com um UPDATE interno;
--   4. o produtor do barramento (`z_eventos_cadastro_contacts`, 20261209190000) ve esse UPDATE como
--      edicao de identidade e publica `contato.atualizado`.
-- O passo de espelhamento nao e edicao do usuario: e o mesmo dado voltando para a linha que acabou
-- de ser criada.
--
-- Correcao minima: o espelhamento silencia o produtor com o mesmo mecanismo que a carga em massa ja
-- usa (`app.bulk_import_mode`, lido por `fn_evento_cadastro_em_carga()`), restaurando o valor
-- anterior no fim. Nada mais muda: os UPDATE continuam acontecendo, `contato.criado` segue saindo, e
-- `contato.atualizado` volta a significar apenas mudanca real de identidade (verificado no passo 13
-- do mesmo fixture, que troca `whatsapp` pela aplicacao e exige o evento).
--
-- Idempotente: CREATE OR REPLACE FUNCTION. Rollback: recriar as duas funcoes sem as duas linhas de
-- `set_config` (corpo original em 20261206231000 e anteriores).

CREATE OR REPLACE FUNCTION public.singu_sync_contact_phone()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_contact_id uuid;
  v_primary_phone text;
  v_primary_whatsapp text;
  v_carga_antes text;
BEGIN
  v_contact_id := COALESCE(NEW.contact_id, OLD.contact_id);
  v_carga_antes := current_setting('app.bulk_import_mode', true);

  SELECT numero INTO v_primary_phone
  FROM public.contact_phones
  WHERE contact_id = v_contact_id AND numero IS NOT NULL
  ORDER BY is_primary DESC, is_verified DESC, created_at DESC
  LIMIT 1;

  SELECT numero INTO v_primary_whatsapp
  FROM public.contact_phones
  WHERE contact_id = v_contact_id AND numero IS NOT NULL AND is_whatsapp = true
  ORDER BY is_primary DESC, created_at DESC
  LIMIT 1;

  -- Espelhamento interno: cala o produtor do barramento (ver cabecalho).
  PERFORM set_config('app.bulk_import_mode', 'true', true);

  UPDATE public.contacts
  SET
    phone = v_primary_phone,
    whatsapp = v_primary_whatsapp
  WHERE id = v_contact_id
    AND (COALESCE(phone,'') IS DISTINCT FROM COALESCE(v_primary_phone,'')
         OR COALESCE(whatsapp,'') IS DISTINCT FROM COALESCE(v_primary_whatsapp,''));

  PERFORM set_config('app.bulk_import_mode', COALESCE(v_carga_antes, 'false'), true);

  RETURN COALESCE(NEW, OLD);
END;
$function$;

CREATE OR REPLACE FUNCTION public.singu_sync_contact_email()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_contact_id uuid;
  v_primary_email text;
  v_carga_antes text;
BEGIN
  v_contact_id := COALESCE(NEW.contact_id, OLD.contact_id);
  v_carga_antes := current_setting('app.bulk_import_mode', true);

  SELECT email INTO v_primary_email
  FROM public.contact_emails
  WHERE contact_id = v_contact_id AND email IS NOT NULL
  ORDER BY is_primary DESC, is_verified DESC, created_at DESC
  LIMIT 1;

  PERFORM set_config('app.bulk_import_mode', 'true', true);

  UPDATE public.contacts
  SET email = v_primary_email
  WHERE id = v_contact_id AND COALESCE(email,'') IS DISTINCT FROM COALESCE(v_primary_email,'');

  PERFORM set_config('app.bulk_import_mode', COALESCE(v_carga_antes, 'false'), true);

  RETURN COALESCE(NEW, OLD);
END;
$function$;
