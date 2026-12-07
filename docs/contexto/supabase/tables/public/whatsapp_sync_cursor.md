# public.whatsapp_sync_cursor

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
| 1 | `source` | `text` | não |  |  |  |
| 2 | `last_created_at` | `timestamp with time zone` | sim |  |  |  |
| 3 | `last_id` | `uuid` | sim |  |  |  |
| 4 | `last_stats` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 5 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| whatsapp_sync_cursor_pkey | PRIMARY KEY | `PRIMARY KEY (source)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| whatsapp_sync_cursor_pkey | btree | source | sim | sim |  | `CREATE UNIQUE INDEX whatsapp_sync_cursor_pkey ON public.whatsapp_sync_cursor USING btree (source)` |


## Policies (RLS)

### `whatsapp_sync_cursor_admin_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `has_role(auth.uid(), 'admin'::app_role)` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
