# public.supplier_purchases

> Resumo de ordem de compra emitida a um fornecedor. O documento (itens, preços, negociação) é do Promo Supply; aqui fica o vínculo com o cadastro do fornecedor, para o histórico e a nota dele.

| propriedade | valor |
|---|---|
| tipo | table |
| owner | postgres |
| RLS habilitado | sim |
| RLS forçado (owner) | não |
| policies | 2 |
| realtime (publication) | não |
| replica identity | default |
| vem de extensão | não |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `company_id` | `uuid` | não |  |  |  |
| 3 | `supplier_id` | `uuid` | sim |  |  |  |
| 4 | `origem` | `text` | não | `'SUPPLY'::text` |  |  |
| 5 | `origem_compra_id` | `text` | não |  |  |  |
| 6 | `numero` | `text` | sim |  |  |  |
| 7 | `emitida_em` | `timestamp with time zone` | não |  |  |  |
| 8 | `previsao_chegada` | `timestamp with time zone` | sim |  |  |  |
| 9 | `valor_total` | `numeric(14,2)` | sim |  |  |  |
| 10 | `moeda` | `text` | sim |  |  |  |
| 11 | `qtd_itens` | `integer` | não | `0` |  |  |
| 12 | `pedidos_champions` | `text[]` | não | `'{}'::text[]` |  |  |
| 13 | `raw` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 14 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 15 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| supplier_purchases_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id)` | NO ACTION | NO ACTION | sim |
| supplier_purchases_origem_check | CHECK | `CHECK (origem = ANY (ARRAY['SUPPLY'::text, 'MANUAL'::text]))` |  |  | sim |
| supplier_purchases_origem_origem_compra_id_key | UNIQUE | `UNIQUE (origem, origem_compra_id)` |  |  | sim |
| supplier_purchases_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| supplier_purchases_supplier_id_fkey | FOREIGN KEY | `FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE SET NULL` | SET NULL | NO ACTION | sim |


## Referenciada por (FKs de outras tabelas)

| tabela | constraint | colunas | on delete |
|---|---|---|---|
| public.supplier_purchase_events | supplier_purchase_events_purchase_id_fkey | purchase_id | NO ACTION |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_supplier_purchases_company | btree | company_id, emitida_em | não | sim |  | `CREATE INDEX idx_supplier_purchases_company ON public.supplier_purchases USING btree (company_id, emitida_em DESC)` |
| supplier_purchases_origem_origem_compra_id_key | btree | origem, origem_compra_id | sim | sim |  | `CREATE UNIQUE INDEX supplier_purchases_origem_origem_compra_id_key ON public.supplier_purchases USING btree (origem, origem_compra_id)` |
| supplier_purchases_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX supplier_purchases_pkey ON public.supplier_purchases USING btree (id)` |


## Policies (RLS)

### `supplier_purchases_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'manager'::app_role) AS has_role) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'compras'::app_role) AS has_role) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'financeiro'::app_role) AS has_role) OR (EXISTS ( SELECT 1    FROM companies c   WHERE ((c.id = supplier_purchases.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))))` |
| WITH CHECK |  |

### `supplier_purchases_service`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | service_role |
| USING | `true` |
| WITH CHECK | `true` |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
