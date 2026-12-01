-- Indice parcial em audit_log.entity_id.
--
-- Causa: audit_log tem 404.837 linhas e heap de 1742 MB (os jsonb old_data/new_data pesam
-- ~4,3 KB por linha). Nao havia indice em entity_id, so em id, action, created_at e
-- (table_name, action, created_at). Toda consulta por entity_id caia em Parallel Seq Scan
-- sobre a tabela inteira: cost 90.000 medido em producao em 01/12/2026.
--
-- Quem se beneficia: public.get_access_audit_log (unica funcao do app que filtra por
-- entity_id) e as 6 assercoes de tests/rls/merge_*.sql. Medido depois do indice:
-- "Index Only Scan using idx_audit_log_entity_id, cost=0.42..3.82" (de 90.000).
--
-- Parcial (WHERE entity_id IS NOT NULL) porque 68.362 das 404.837 linhas tem entity_id nulo
-- e nao servem a nenhuma busca. Tamanho resultante em producao: 4440 kB.
--
-- Em producao foi criado com CREATE INDEX CONCURRENTLY, para nao bloquear escrita na tabela.
-- Aqui vai sem CONCURRENTLY de proposito: tests/rls/run.sh aplica as migrations pendentes
-- dentro de uma transacao, e CONCURRENTLY nao e permitido em bloco de transacao.
--
-- Rollback:
--   -- DROP INDEX IF EXISTS public.idx_audit_log_entity_id;

CREATE INDEX IF NOT EXISTS idx_audit_log_entity_id
  ON public.audit_log (entity_id)
  WHERE entity_id IS NOT NULL;
