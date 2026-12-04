-- Cadastro de contatos: chave estável do Bitrix24 + guarda contra duplicata.
--
-- Causa: public.contacts não tinha nenhuma chave de unicidade para
-- bitrix_contact_id nem índice que a apoiasse. A sincronização fazia INSERT e,
-- quando o contato chegava de novo (ex.: a alteração de company_id feita em
-- 2026-04-17), nascia uma segunda linha com o mesmo bitrix_contact_id:
-- bitrix_contact_id = 4710 existe 2x (Ellen Santos / ellen.santos@cebrace.com.br).
-- Em public.companies a mesma coluna já era UNIQUE (companies_bitrix_company_id_key).
--
-- Escopo: apenas a guilda estrutural. A limpeza das linhas duplicadas existentes
-- é feita pela migration 20261203180100_contacts_bitrix_dedupe_cleanup.sql.

-- 1) Índice que falta para qualquer ON CONFLICT / lookup por bitrix_contact_id
CREATE INDEX IF NOT EXISTS idx_contacts_bitrix_contact_id
  ON public.contacts (bitrix_contact_id)
  WHERE bitrix_contact_id IS NOT NULL;

-- Rollback: DROP INDEX IF EXISTS public.idx_contacts_bitrix_contact_id;