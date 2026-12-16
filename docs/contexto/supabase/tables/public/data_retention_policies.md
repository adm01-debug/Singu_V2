# public.data_retention_policies

| propriedade | valor |
|---|---|
| tipo | table |
| owner | postgres |
| RLS habilitado | sim |
| RLS forçado (owner) | não |
| policies | 3 |
| realtime (publication) | não |
| replica identity | default |
| vem de extensão | não |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `table_name` | `text` | não |  |  |  |
| 3 | `date_column` | `text` | não | `'created_at'::text` |  |  |
| 4 | `retention_days` | `integer` | não |  |  |  |
| 5 | `action` | `text` | não | `'delete'::text` |  |  |
| 6 | `extra_where` | `text` | sim |  |  |  |
| 7 | `is_active` | `boolean` | não | `true` |  |  |
| 8 | `description` | `text` | sim |  |  |  |
| 9 | `last_run_at` | `timestamp with time zone` | sim |  |  |  |
| 10 | `last_deleted_count` | `bigint` | sim |  |  |  |
| 11 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 12 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| data_retention_policies_action_check | CHECK | `CHECK (action = ANY (ARRAY['delete'::text, 'anonymize'::text]))` |  |  | sim |
| data_retention_policies_interacoes_nunca_apagadas | CHECK | `CHECK (NOT is_active OR (table_name <> ALL (ARRAY['interactions'::text, 'interactions_audit'::text, 'whatsapp_messages'::text, 'call_logs'::text])))` |  |  | sim |
| data_retention_policies_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| data_retention_policies_preserva_ultima_interacao | CHECK | `CHECK (table_name <> 'interactions'::text OR COALESCE(extra_where, ''::text) ~~ '%ultima-interacao-preservada%'::text OR NOT is_active)` |  |  | sim |
| data_retention_policies_retention_days_check | CHECK | `CHECK (retention_days > 0)` |  |  | sim |
| data_retention_policies_table_name_key | UNIQUE | `UNIQUE (table_name)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| data_retention_policies_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX data_retention_policies_pkey ON public.data_retention_policies USING btree (id)` |
| data_retention_policies_table_name_key | btree | table_name | sim | sim |  | `CREATE UNIQUE INDEX data_retention_policies_table_name_key ON public.data_retention_policies USING btree (table_name)` |


## Policies (RLS)

### `Admins manage retention policies`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `has_role(auth.uid(), 'admin'::app_role)` |
| WITH CHECK | `has_role(auth.uid(), 'admin'::app_role)` |

### `Admins view retention policies`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `has_role(auth.uid(), 'admin'::app_role)` |
| WITH CHECK |  |

### `Service role manages retention policies`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | service_role |
| USING | `true` |
| WITH CHECK | `true` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| update_data_retention_policies_updated_at | BEFORE | UPDATE | ROW | enabled | public.update_updated_at_column |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
