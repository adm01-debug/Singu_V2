# public.xp_history

> Extrato de XP do vendedor, uma linha por origem (venda, atividade, conquista).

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
| 2 | `salesperson_id` | `uuid` | não |  |  |  |
| 3 | `xp_amount` | `integer` | não |  |  |  |
| 4 | `source_type` | `text` | não |  |  |  |
| 5 | `source_id` | `text` | sim |  |  |  |
| 6 | `description` | `text` | sim |  |  |  |
| 7 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| xp_history_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| xp_history_salesperson_id_fkey | FOREIGN KEY | `FOREIGN KEY (salesperson_id) REFERENCES salespeople(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| xp_history_fonte_unica | btree | salesperson_id, source_type, source_id | sim | sim | `(source_id IS NOT NULL)` | `CREATE UNIQUE INDEX xp_history_fonte_unica ON public.xp_history USING btree (salesperson_id, source_type, source_id) WHERE (source_id IS NOT NULL)` |
| xp_history_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX xp_history_pkey ON public.xp_history USING btree (id)` |
| xp_history_vendedor_data | btree | salesperson_id, created_at | não | sim |  | `CREATE INDEX xp_history_vendedor_data ON public.xp_history USING btree (salesperson_id, created_at DESC)` |


## Policies (RLS)

### `vendas_desempenho_service_xp_history`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | service_role |
| USING | `true` |
| WITH CHECK | `true` |

### `xp_history_dono`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(salesperson_id = fn_vendas_meu_vendedor())` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
