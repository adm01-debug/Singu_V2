-- public.vw_produtos e somente leitura (aba Produtos de /erp). O schema public concede escrita por
-- default privileges, o que contradiz o contrato da view. Nao remove nenhuma capacidade real:
-- quem precisa escrever continua escrevendo em public.products.
-- Rollback: grant insert, update, delete on public.vw_produtos to authenticated;

revoke insert, update, delete on public.vw_produtos from authenticated;
grant select on public.vw_produtos to authenticated;
