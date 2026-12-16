# _dormant.dashboard_layouts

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
| 2 | `user_id` | `uuid` | não |  |  |  |
| 3 | `layout_name` | `text` | não | `'default'::text` |  |  |
| 4 | `widgets` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 5 | `is_active` | `boolean` | não | `true` |  |  |
| 6 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 7 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| dashboard_layouts_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| dashboard_layouts_user_id_fkey | FOREIGN KEY | `FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| dashboard_layouts_user_id_layout_name_key | UNIQUE | `UNIQUE (user_id, layout_name)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| dashboard_layouts_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX dashboard_layouts_pkey ON _dormant.dashboard_layouts USING btree (id)` |
| dashboard_layouts_user_id_layout_name_key | btree | user_id, layout_name | sim | sim |  | `CREATE UNIQUE INDEX dashboard_layouts_user_id_layout_name_key ON _dormant.dashboard_layouts USING btree (user_id, layout_name)` |


## Policies (RLS)

### `dormant_deny_all_dashboard_layouts`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | anon, authenticated |
| USING | `false` |
| WITH CHECK | `false` |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| anon | SELECT |
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
