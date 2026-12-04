# public.zz_rt_pol

| propriedade | valor |
|---|---|
| tipo | table |
| owner | postgres |
| RLS habilitado | não |
| RLS forçado (owner) | não |
| policies | 0 |
| realtime (publication) | não |
| replica identity | default |
| vem de extensão | não |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `table_name` | `text` | não |  |  |  |
| 3 | `date_column` | `text` | não |  |  |  |
| 4 | `retention_days` | `integer` | não |  |  |  |
| 5 | `is_active` | `boolean` | não | `true` |  |  |
| 6 | `extra_where` | `text` | sim |  |  |  |
| 7 | `description` | `text` | sim |  |  |  |
| 8 | `last_run_at` | `timestamp with time zone` | sim |  |  |  |
| 9 | `last_deleted_count` | `bigint` | sim |  |  |  |
| 10 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 11 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| zz_rt_pol_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| zz_rt_pol_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX zz_rt_pol_pkey ON public.zz_rt_pol USING btree (id)` |


## Policies (RLS)

> ⚠️ RLS **desabilitado** nesta tabela.



## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
