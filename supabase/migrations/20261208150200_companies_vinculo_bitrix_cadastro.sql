-- UP MIGRATION
-- Descricao: vinculo da empresa com o requisito do Bitrix e rastro do importador de cadastro
-- (scripts/bitrix/importar_cadastro_bitrix.py). O dono vai desligar o Bitrix em 6 meses; o importador
-- traz as empresas que faltam e preenche CNPJ/IE/IM/razao social a partir dos requisitos
-- (crm.requisite.list, ENTITY_TYPE_ID=4), so em campo vazio.
--
-- bitrix_requisite_id: id do requisito principal da empresa no Bitrix (ativo, menor SORT/ID).
-- importacao_bitrix: rastro do que o importador gravou ({"cadastro"|"vinculo"|"requisitos"|"datas":
--   {"em": ..., "campos": [...]}}). companies nao tem extra_data, e merge_notes guarda texto de merge.
--
-- Idempotente: ADD COLUMN IF NOT EXISTS / CREATE INDEX IF NOT EXISTS. Sem DEFAULT: nao reescreve a tabela.
-- Nao cria tabela, policy nem funcao: as colunas herdam as policies de companies.
--
-- ROLLBACK (manual):
--   DROP INDEX IF EXISTS public.idx_companies_bitrix_requisite_id;
--   ALTER TABLE public.companies DROP COLUMN IF EXISTS importacao_bitrix, DROP COLUMN IF EXISTS bitrix_requisite_id;

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS bitrix_requisite_id integer,
  ADD COLUMN IF NOT EXISTS importacao_bitrix jsonb;

COMMENT ON COLUMN public.companies.bitrix_requisite_id IS
  'Id do requisito principal (crm.requisite, ENTITY_TYPE_ID=4) da empresa no Bitrix24.';
COMMENT ON COLUMN public.companies.importacao_bitrix IS
  'Rastro do importador de cadastro do Bitrix: o que foi gravado (campos) e quando.';

CREATE INDEX IF NOT EXISTS idx_companies_bitrix_requisite_id
  ON public.companies (bitrix_requisite_id) WHERE bitrix_requisite_id IS NOT NULL;
