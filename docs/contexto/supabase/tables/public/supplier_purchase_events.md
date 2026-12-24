# public.supplier_purchase_events

> Pagamentos feitos e divergências de recebimento de cada compra com fornecedor (resumo; o comprovante fica no Promo Finance e a ocorrência no Estoki).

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
| 2 | `purchase_id` | `uuid` | não |  |  |  |
| 3 | `tipo` | `text` | não |  |  |  |
| 4 | `origem_ref` | `text` | não |  |  |  |
| 5 | `ocorrido_em` | `timestamp with time zone` | não |  |  |  |
| 6 | `valor` | `numeric(14,2)` | sim |  |  |  |
| 7 | `parcela_numero` | `integer` | sim |  |  |  |
| 8 | `quantidade` | `numeric` | sim |  |  |  |
| 9 | `motivo` | `text` | sim |  |  |  |
| 10 | `raw` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 11 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| supplier_purchase_events_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| supplier_purchase_events_purchase_id_fkey | FOREIGN KEY | `FOREIGN KEY (purchase_id) REFERENCES supplier_purchases(id)` | NO ACTION | NO ACTION | sim |
| supplier_purchase_events_tipo_check | CHECK | `CHECK (tipo = ANY (ARRAY['PAGAMENTO'::text, 'OCORRENCIA'::text]))` |  |  | sim |
| supplier_purchase_events_tipo_origem_ref_key | UNIQUE | `UNIQUE (tipo, origem_ref)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_supplier_purchase_events_purchase | btree | purchase_id, ocorrido_em | não | sim |  | `CREATE INDEX idx_supplier_purchase_events_purchase ON public.supplier_purchase_events USING btree (purchase_id, ocorrido_em DESC)` |
| supplier_purchase_events_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX supplier_purchase_events_pkey ON public.supplier_purchase_events USING btree (id)` |
| supplier_purchase_events_tipo_origem_ref_key | btree | tipo, origem_ref | sim | sim |  | `CREATE UNIQUE INDEX supplier_purchase_events_tipo_origem_ref_key ON public.supplier_purchase_events USING btree (tipo, origem_ref)` |


## Policies (RLS)

### `supplier_purchase_events_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM supplier_purchases p   WHERE (p.id = supplier_purchase_events.purchase_id)))` |
| WITH CHECK |  |

### `supplier_purchase_events_service`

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
