-- UP MIGRATION
-- Descricao: chave de idempotencia do importador de atividades do Bitrix
-- (scripts/bitrix/importar_atividades_bitrix.py). Rodar a importacao 2x nao duplica: o INSERT usa
-- ON CONFLICT (bitrix_activity_id) WHERE bitrix_activity_id IS NOT NULL DO NOTHING.
--
-- Parcial: as 10.462 interacoes de hoje (zapp, derivadas, manuais) tem bitrix_activity_id nulo e
-- ficam de fora. Em 08/12/2026: 0 linhas preenchidas, logo nao ha duplicado que impeca o indice.
-- O indice antigo nao unico (idx_interactions_bitrix_activity_id) foi removido em 20260721000047
-- por 0 scans; este passa a ser usado pela importacao e pela busca por id do Bitrix.
--
-- Idempotente: IF NOT EXISTS. Sem CONCURRENTLY (a migration roda em transacao; tabela com ~10 mil
-- linhas, bloqueio de escrita de fracao de segundo).

CREATE UNIQUE INDEX IF NOT EXISTS uq_interactions_bitrix_activity_id
  ON public.interactions (bitrix_activity_id)
  WHERE bitrix_activity_id IS NOT NULL;

-- ROLLBACK:
-- DROP INDEX IF EXISTS public.uq_interactions_bitrix_activity_id;
