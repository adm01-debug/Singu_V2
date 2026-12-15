# public.deal_stage_history

> Trilha de estagio da venda: uma linha por status, com entrada e saida.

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
| 3 | `stage` | `text` | não |  |  |  |
| 4 | `entered_at` | `timestamp with time zone` | não | `now()` |  |  |
| 5 | `exited_at` | `timestamp with time zone` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| deal_stage_history_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| deal_stage_history_sale_id_fkey | FOREIGN KEY | `FOREIGN KEY (sale_id) REFERENCES sales(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| deal_stage_history_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX deal_stage_history_pkey ON public.deal_stage_history USING btree (id)` |
| deal_stage_history_sale_aberto | btree | sale_id | não | sim | `(exited_at IS NULL)` | `CREATE INDEX deal_stage_history_sale_aberto ON public.deal_stage_history USING btree (sale_id) WHERE (exited_at IS NULL)` |


## Policies (RLS)

### `deal_stage_history_dono`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM sales s   WHERE ((s.id = deal_stage_history.sale_id) AND (s.salesperson_id = fn_vendas_meu_vendedor()))))` |
| WITH CHECK |  |

### `vendas_desempenho_service_deal_stage_history`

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
