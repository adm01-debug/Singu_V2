-- Corrige trigger_create_deal_on_qualification.
--
-- Causa: a função comparava companies.status (enum company_status =
-- 'ativo' | 'inativo' | 'suspenso') com o literal 'qualificado', que não existe
-- no enum. O Postgres converte o literal para o enum e falha com
-- "invalid input value for enum company_status" em QUALQUER mudança de status
-- (o gatilho trg_create_deal_on_qualification dispara em UPDATE de status).
-- Efeito: não dava para suspender, inativar ou reativar empresa, nem anonimizar
-- via LGPD alterando status.
--
-- Correção: compara como texto. Enquanto 'qualificado' não existir no enum, a
-- condição nunca é verdadeira (comportamento real de hoje, sem erro); se o enum
-- ganhar esse valor, a regra de negócio (criar deal ao qualificar) passa a valer
-- sem nova migration. Corpo do INSERT, grants e search_path inalterados.
--
-- Idempotente (CREATE OR REPLACE).
--
-- Rollback (restaura a versão com erro; não recomendado):
--   CREATE OR REPLACE FUNCTION public.trigger_create_deal_on_qualification() ...
--   com `NEW.status = 'qualificado' AND OLD.status != 'qualificado'`.

CREATE OR REPLACE FUNCTION public.trigger_create_deal_on_qualification()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.status::text = 'qualificado' AND OLD.status::text IS DISTINCT FROM 'qualificado' THEN
    INSERT INTO deals (company_id, user_id, titulo, pipeline_stage, status)
    VALUES (
      NEW.id,
      NEW.user_id,
      'Oportunidade - ' || COALESCE(NEW.nome_fantasia, NEW.nome_crm, 'Nova'),
      'qualificado',
      'aberto'
    )
    ON CONFLICT DO NOTHING;
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.trigger_create_deal_on_qualification() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.trigger_create_deal_on_qualification() TO service_role;
