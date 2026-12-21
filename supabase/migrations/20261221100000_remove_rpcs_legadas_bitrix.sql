-- Desligamento do Bitrix24 (fase 3): remove as duas RPCs legadas que continuavam
-- expostas em producao sem nenhum chamador no codigo depois da remocao da
-- integracao (#914).
--   * importar_apelidos_bitrix(jsonb): importava apelidos por bitrix_contact_id.
--     Substituto ja em producao: importacao de apelidos por formulario/planilha
--     (UUID do contato) via public.atualizar_apelidos_batch.
--   * sync_bitrix_company(uuid, integer): gravava companies.bitrix_company_id
--     para o Bitrix, que nao e mais usado.
-- Conferido em producao (21/12/2026): ambas sao SECURITY INVOKER, sem
-- dependencias em pg_depend (nenhuma view/funcao/trigger) e sem chamador em
-- src/, supabase/ ou scripts/. As colunas bitrix_* e o indice
-- idx_contacts_bitrix_contact_id ficam (dado historico).
--
-- Rollback: recriar as funcoes a partir de
-- supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql
-- (importar_apelidos_bitrix a partir da linha 20502; sync_bitrix_company a partir da 24467).
DROP FUNCTION IF EXISTS public.importar_apelidos_bitrix(jsonb);
DROP FUNCTION IF EXISTS public.sync_bitrix_company(uuid, integer);
