-- UP MIGRATION
-- Descricao: religiao importada do Bitrix24 sem consentimento registrado (decisao do dono em
-- 08/12/2026: "importe essas informacoes tb", com o Bitrix sendo desligado em ~6 meses).
--
-- O dado NAO ganha consentimento inventado: fica marcado em religiao_origem =
-- 'bitrix_sem_consentimento' e a ficha mostra o aviso para o vendedor confirmar com o titular.
-- Visibilidade continua a da tabela (RLS existente: so a carteira dona do contato e o gestor,
-- sem admin; fora de listas e exportacoes). Quando o vendedor registra o consentimento, a
-- origem passa a 'vendedor'.
--
-- Idempotente: ADD COLUMN IF NOT EXISTS e DROP CONSTRAINT IF EXISTS antes de ADD CONSTRAINT.

ALTER TABLE public.contact_sensitive_personal_data
  ADD COLUMN IF NOT EXISTS religiao_origem text;

COMMENT ON COLUMN public.contact_sensitive_personal_data.religiao_origem IS
  'De onde veio a religiao: vendedor (com consentimento) ou bitrix_sem_consentimento (importada, falta confirmar).';

ALTER TABLE public.contact_sensitive_personal_data
  DROP CONSTRAINT IF EXISTS contact_sensitive_personal_data_religiao_origem_valida,
  DROP CONSTRAINT IF EXISTS contact_sensitive_personal_data_consentimento_obrigatorio;

ALTER TABLE public.contact_sensitive_personal_data
  ADD CONSTRAINT contact_sensitive_personal_data_religiao_origem_valida CHECK (
    religiao_origem IS NULL OR religiao_origem IN ('vendedor', 'bitrix_sem_consentimento')),
  ADD CONSTRAINT contact_sensitive_personal_data_consentimento_obrigatorio CHECK (
    religiao IS NULL
    OR (religiao_consentimento_em IS NOT NULL AND religiao_consentimento_forma IS NOT NULL)
    OR coalesce(religiao_origem, '') = 'bitrix_sem_consentimento');  -- coalesce: NULL nao pode liberar o CHECK

-- DOWN MIGRATION (Rollback)
/*
-- Antes de voltar, apague ou confirme as religioes sem consentimento:
-- UPDATE public.contact_sensitive_personal_data SET religiao = NULL WHERE religiao_origem = 'bitrix_sem_consentimento' AND religiao_consentimento_em IS NULL;
ALTER TABLE public.contact_sensitive_personal_data
  DROP CONSTRAINT IF EXISTS contact_sensitive_personal_data_religiao_origem_valida,
  DROP CONSTRAINT IF EXISTS contact_sensitive_personal_data_consentimento_obrigatorio;
ALTER TABLE public.contact_sensitive_personal_data
  ADD CONSTRAINT contact_sensitive_personal_data_consentimento_obrigatorio CHECK (
    religiao IS NULL OR (religiao_consentimento_em IS NOT NULL AND religiao_consentimento_forma IS NOT NULL));
ALTER TABLE public.contact_sensitive_personal_data DROP COLUMN IF EXISTS religiao_origem;
*/
