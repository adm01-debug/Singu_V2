-- SUBSTITUICAO DO BITRIX24 (E182 - ultimos residuos).
--
-- zapp_history.runtime_config guardava tres configuracoes do Bitrix24 criadas por
-- 20260409234018_zapp_audit_m01_webhook_secret_infra. O conector Evolution/WhatsApp
-- que as lia (edge evolution-bitrix-connector) nao existe mais no repositorio nem
-- em producao: conferido com grep nas edges de supabase/functions (nenhuma pasta
-- com "bitrix" no nome) e no inventario (sem_chamador: true).
--
-- Conferido em producao em 29/12/2026, antes desta migration:
--   * zapp_history.runtime_config tem as 3 chaves BITRIX_PORTAL / BITRIX_CONNECTOR_ID / BITRIX_LINE_ID;
--   * nenhum arquivo de codigo (ts, tsx, sql, mjs) as le;
--   * cron.job sem nenhum job com "bitrix";
--   * connection_configs com 0 linhas (nenhuma conexao a perder).
--
-- Rollback: reexecutar o INSERT da migration 20260409234018.
DELETE FROM zapp_history.runtime_config
 WHERE key IN ('BITRIX_PORTAL', 'BITRIX_CONNECTOR_ID', 'BITRIX_LINE_ID');

-- A view v_bitrix_coverage ficou como ponte por uma release depois que a tela passou
-- a ler v_cobertura_vinculo_legado (migration 20261225182000). A ponte ja foi
-- percorrida: o codigo so cita v_cobertura_vinculo_legado (src/hooks/useQualidadeCadastral.ts)
-- e a view antiga nao tem dependente (pg_depend = 0). Os 9 contatos com bitrix_contact_id
-- continuam contados pela nova view - e so o nome do fornecedor que sai.
DROP VIEW IF EXISTS public.v_bitrix_coverage;
