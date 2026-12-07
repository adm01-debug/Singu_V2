-- Cria public.vw_produtos, a view que src/hooks/useErpData.ts:32 ja tentava consultar como primeiro
-- candidato e que nunca existiu: por isso a aba Produtos de /erp nunca carregou, apesar de
-- public.products ter 7.974 linhas.
-- Os aliases em PT-BR espelham a interface ErpProduct (src/hooks/useErpData.ts:5-15), que le
-- codigo/nome/descricao/preco/categoria/ativo/estoque. public.products usa nomes em ingles.
-- security_invoker = true: a view respeita a RLS de public.products (padrao de 100% das views do projeto).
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

-- A view e somente leitura: o schema public concede escrita por default privileges, o que contradiz
-- o contrato declarado no comentario acima. Quem precisa escrever continua escrevendo em public.products.
-- Rollback: grant insert, update, delete on public.vw_produtos to authenticated;
revoke insert, update, delete on public.vw_produtos from authenticated;
