-- REV-002 · uma comissão por negócio em public.commissions
--
-- Causa: public.calculate_commission(p_deal_id) faz INSERT cru em
-- public.commissions, sem checar se aquele negócio já tem comissão, e a tabela
-- não tem UNIQUE, nem trigger, nem updated_at, nem coluna de quem aprovou.
-- Dois cliques, duas abas ou um recarregar criam DUAS comissões pagáveis do
-- mesmo negócio, indistinguíveis entre si — e o gestor aprova e paga as duas.
--
-- Estado conferido antes de aplicar (produção pgxfvjmuubtbowutlide):
--   select count(*) from public.commissions            -> 0 linhas
--   select count(*) from public.commissions
--     where deal_id is not null
--     group by deal_id having count(*) > 1             -> nenhuma linha
-- Logo o índice nasce sem risco de falhar por duplicata preexistente, e com a
-- tabela vazia o CREATE INDEX é instantâneo (sem CONCURRENTLY de propósito:
-- migration roda em transação, e CONCURRENTLY não pode).
--
-- Comissão sem negócio vinculado (deal_id NULL) continua livre: o índice é
-- parcial, então lançamento manual futuro não fica preso a um negócio.
--
-- Rollback: DROP INDEX IF EXISTS public.commissions_deal_id_unico;

CREATE UNIQUE INDEX IF NOT EXISTS commissions_deal_id_unico
  ON public.commissions (deal_id)
  WHERE deal_id IS NOT NULL;

COMMENT ON INDEX public.commissions_deal_id_unico IS
  'REV-002: uma comissão por negócio. deal_id NULL fica fora do índice (parcial).';
