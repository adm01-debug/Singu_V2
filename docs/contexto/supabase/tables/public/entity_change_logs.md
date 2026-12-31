# public.entity_change_logs

> Histórico de alterações por entidade (log_entity_change / get_entity_history / compare_entity_versions). Append-only; escrita só service_role; leitura só admin. user_id sem FK de propósito.

| propriedade | valor |
|---|---|
| tipo | table |
| owner | postgres |
| RLS habilitado | sim |
| RLS forçado (owner) | não |
| policies | 1 |
| realtime (publication) | não |
| replica identity | default |
| vem de extensão | não |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `entity_type` | `text` | não |  |  |  |
| 3 | `entity_id` | `uuid` | não |  |  |  |
| 4 | `action` | `text` | não |  |  |  |
| 5 | `old_data` | `jsonb` | sim |  |  |  |
| 6 | `new_data` | `jsonb` | sim |  |  |  |
| 7 | `changed_fields` | `text[]` | sim |  |  |  |
| 8 | `user_id` | `uuid` | sim |  |  |  |
| 9 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| entity_change_logs_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| entity_change_logs_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX entity_change_logs_pkey ON public.entity_change_logs USING btree (id)` |
| idx_change_logs_date | btree | created_at | não | sim |  | `CREATE INDEX idx_change_logs_date ON public.entity_change_logs USING btree (created_at)` |
| idx_change_logs_entity | btree | entity_type, entity_id | não | sim |  | `CREATE INDEX idx_change_logs_entity ON public.entity_change_logs USING btree (entity_type, entity_id)` |
| idx_change_logs_user | btree | user_id | não | sim |  | `CREATE INDEX idx_change_logs_user ON public.entity_change_logs USING btree (user_id)` |


## Policies (RLS)

### `entity_change_logs_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role)` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
