# public.deal_outcomes

> Desfecho da venda (won/lost) com motivo. Uma linha por venda.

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
| 2 | `sale_id` | `uuid` | sim |  |  |  |
| 3 | `salesperson_id` | `uuid` | sim |  |  |  |
| 4 | `outcome` | `text` | não |  |  |  |
| 5 | `reason` | `text` | não |  |  |  |
| 6 | `notes` | `text` | sim |  |  |  |
| 7 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| deal_outcomes_outcome_check | CHECK | `CHECK (outcome = ANY (ARRAY['won'::text, 'lost'::text]))` |  |  | sim |
| deal_outcomes_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| deal_outcomes_sale_id_fkey | FOREIGN KEY | `FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| deal_outcomes_salesperson_id_fkey | FOREIGN KEY | `FOREIGN KEY (salesperson_id) REFERENCES salespeople(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| deal_outcomes_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX deal_outcomes_pkey ON public.deal_outcomes USING btree (id)` |
| deal_outcomes_sale_unica | btree | sale_id | sim | sim |  | `CREATE UNIQUE INDEX deal_outcomes_sale_unica ON public.deal_outcomes USING btree (sale_id)` |


## Policies (RLS)

### `deal_outcomes_dono`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((salesperson_id = fn_vendas_meu_vendedor()) OR (EXISTS ( SELECT 1    FROM sales s   WHERE ((s.id = deal_outcomes.sale_id) AND (s.salesperson_id = fn_vendas_meu_vendedor())))))` |
| WITH CHECK |  |

### `vendas_desempenho_service_deal_outcomes`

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
