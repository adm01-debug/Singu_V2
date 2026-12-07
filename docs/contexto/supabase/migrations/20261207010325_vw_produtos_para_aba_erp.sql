-- Cria public.vw_produtos, a view que src/hooks/useErpData.ts:32 ja tentava consultar como primeiro
-- candidato e que nunca existiu: por isso a aba Produtos de /erp nunca carregou, apesar de
-- public.products ter 7.974 linhas.
-- security_invoker = true: a view respeita a RLS de public.products.
-- Rollback: DROP VIEW IF EXISTS public.vw_produtos;

create or replace view public.vw_produtos
with (security_invoker = true) as
select
  p.id,
  p.sku           as codigo,
  p.name          as nome,
  p.description   as descricao,
  p.category      as categoria,
  p.unit_price    as preco,
  p.stock_qty     as estoque,
  p.min_stock     as estoque_minimo,
  p.is_active     as ativo,
  p.updated_at    as atualizado_em
from public.products p;

comment on view public.vw_produtos is
  'Catalogo de produtos com nomes em PT-BR para a aba Produtos de /erp (ErpProduct). Somente leitura; herda a RLS de public.products.';

grant select on public.vw_produtos to authenticated;
