# public.deal_chat_history

> Perguntas e respostas registradas sobre a venda.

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
| 2 | `deal_id` | `uuid` | não |  |  |  |
| 3 | `salesperson_id` | `uuid` | sim |  |  |  |
| 4 | `question` | `text` | não |  |  |  |
| 5 | `response` | `text` | sim |  |  |  |
| 6 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| deal_chat_history_deal_id_fkey | FOREIGN KEY | `FOREIGN KEY (deal_id) REFERENCES sales(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| deal_chat_history_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| deal_chat_history_salesperson_id_fkey | FOREIGN KEY | `FOREIGN KEY (salesperson_id) REFERENCES salespeople(id) ON DELETE SET NULL` | SET NULL | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| deal_chat_history_deal_data | btree | deal_id, created_at | não | sim |  | `CREATE INDEX deal_chat_history_deal_data ON public.deal_chat_history USING btree (deal_id, created_at DESC)` |
| deal_chat_history_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX deal_chat_history_pkey ON public.deal_chat_history USING btree (id)` |


## Policies (RLS)

### `deal_chat_history_dono`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((salesperson_id = fn_vendas_meu_vendedor()) OR (EXISTS ( SELECT 1    FROM sales s   WHERE ((s.id = deal_chat_history.deal_id) AND (s.salesperson_id = fn_vendas_meu_vendedor())))))` |
| WITH CHECK |  |

### `vendas_desempenho_service_deal_chat_history`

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
