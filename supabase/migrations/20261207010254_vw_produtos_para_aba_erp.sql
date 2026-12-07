-- Cria public.vw_produtos, a view que src/hooks/useErpData.ts:32 ja tentava consultar como primeiro
-- candidato e que nunca existiu: por isso a aba Produtos de /erp nunca carregou, apesar de
-- public.products ter 7.974 linhas.
-- Os aliases em PT-BR espelham a interface ErpProduct (src/hooks/useErpData.ts:5-15), que le
-- codigo/nome/descricao/preco/categoria/ativo/estoque.
--
-- public.products como as migrations a criavam (20260321125705) tinha so id, name, category, price,
-- sales_count, rating, status, created_at, updated_at. A producao ja evoluiu para o catalogo de
-- brindes -- sku, description, unit_price, cost_price, margin_pct, stock_qty, min_stock, is_active,
-- metadata (verificado na API REST de pgxfvjmuubtbowutlide em 08/12/2026) --, mas essa evolucao
-- nasceu fora do repositorio (drift), e o replay de banco vazio nao a reproduzia. Por isso as
-- colunas sao garantidas aqui, com ADD COLUMN IF NOT EXISTS (no-op em producao) e default derivado
-- das colunas antigas, antes de a view ser criada.
-- security_invoker = true: a view respeita a RLS de public.products (padrao de 100% das views do projeto).
-- Rollback: DROP VIEW IF EXISTS public.vw_produtos;

alter table public.products add column if not exists sku text;
alter table public.products add column if not exists description text;
alter table public.products add column if not exists unit_price numeric(12,2);
alter table public.products add column if not exists cost_price numeric(12,2);
alter table public.products add column if not exists margin_pct numeric(5,2);
alter table public.products add column if not exists stock_qty integer;
alter table public.products add column if not exists min_stock integer;
alter table public.products add column if not exists is_active boolean;
alter table public.products add column if not exists metadata jsonb not null default '{}'::jsonb;

-- Backfill apenas das linhas antigas (price/status preenchidos, unit_price/is_active nulos); em
-- producao unit_price/is_active ja vem preenchido e o UPDATE nao toca em nenhuma linha.
-- As colunas legadas so existem no estado reconstruido: a producao ja nasceu com o catalogo
-- novo e nao tem price/status, por isso o backfill e condicional em vez de direto.
do $mig$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'products' and column_name = 'price'
  ) then
    update public.products set unit_price = price where unit_price is null and price is not null;
  end if;
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'products' and column_name = 'status'
  ) then
    update public.products set is_active = (status = 'ativo') where is_active is null;
  end if;
end
$mig$;

create or replace view public.vw_produtos
with (security_invoker = true) as
select
  p.id,
  coalesce(p.sku, p.id::text)           as codigo,
  p.name                                 as nome,
  p.description                          as descricao,
  p.category                             as categoria,
  p.unit_price                           as preco,
  p.stock_qty                            as estoque,
  p.min_stock                            as estoque_minimo,
  coalesce(p.is_active, true)            as ativo,
  p.updated_at                           as atualizado_em
from public.products p;

comment on view public.vw_produtos is
  'Catalogo de produtos com nomes em PT-BR para a aba Produtos de /erp (ErpProduct). Somente leitura; herda a RLS de public.products.';

grant select on public.vw_produtos to authenticated;

-- A view e somente leitura: o schema public concede escrita por default privileges, o que contradiz
-- o contrato declarado no comentario acima. Quem precisa escrever continua escrevendo em public.products.
-- Rollback: grant insert, update, delete on public.vw_produtos to authenticated;
revoke insert, update, delete on public.vw_produtos from authenticated;
