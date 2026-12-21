-- UP MIGRATION
-- Descricao: indices que sustentam a tela /leads (lista paginada de public.leads via vw_leads_full).
--   A tabela tinha so os unicos de id, codigo e bitrix_lead_id: toda pagina da lista fazia
--   varredura + ordenacao em 20 mil linhas. O RLS de leads e
--   (owner_id = auth.uid() OR created_by_id = auth.uid()), por isso sao dois indices, um por
--   coluna, para o planner montar o BitmapOr; o terceiro cobre o filtro por status da tela.
-- Idempotente: CREATE INDEX IF NOT EXISTS. Nao altera dado, policy nem estrutura de coluna.
-- [singu-idem]

CREATE INDEX IF NOT EXISTS idx_leads_owner_criado
  ON public.leads (owner_id, created_at DESC)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_leads_criador_criado
  ON public.leads (created_by_id, created_at DESC)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_leads_status_criado
  ON public.leads (status, created_at DESC)
  WHERE deleted_at IS NULL;

-- DOWN MIGRATION (rollback manual)
-- DROP INDEX IF EXISTS public.idx_leads_status_criado;
-- DROP INDEX IF EXISTS public.idx_leads_criador_criado;
-- DROP INDEX IF EXISTS public.idx_leads_owner_criado;
