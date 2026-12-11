# public.migration_password_reset_log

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
| 3 | `email_hash` | `text` | não |  |  |  |
| 4 | `status` | `text` | não |  |  |  |
| 5 | `attempts` | `integer` | não | `0` |  |  |
| 6 | `error_code` | `text` | sim |  |  |  |
| 7 | `error_message` | `text` | sim |  |  |  |
| 8 | `provider` | `text` | sim |  |  |  |
| 9 | `sent_at` | `timestamp with time zone` | sim |  |  |  |
| 10 | `completed_at` | `timestamp with time zone` | sim |  |  |  |
| 11 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 12 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| migration_password_reset_log_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| migration_password_reset_log_status_check | CHECK | `CHECK (status = ANY (ARRAY['pending'::text, 'sent'::text, 'skipped'::text, 'failed'::text]))` |  |  | sim |
| migration_password_reset_log_user_unique | UNIQUE | `UNIQUE (user_id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_mprl_completed | btree | completed_at | não | sim |  | `CREATE INDEX idx_mprl_completed ON public.migration_password_reset_log USING btree (completed_at DESC)` |
| idx_mprl_sent_at | btree | sent_at | não | sim |  | `CREATE INDEX idx_mprl_sent_at ON public.migration_password_reset_log USING btree (sent_at DESC)` |
| idx_mprl_status | btree | status | não | sim |  | `CREATE INDEX idx_mprl_status ON public.migration_password_reset_log USING btree (status)` |
| migration_password_reset_log_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX migration_password_reset_log_pkey ON public.migration_password_reset_log USING btree (id)` |
| migration_password_reset_log_user_unique | btree | user_id | sim | sim |  | `CREATE UNIQUE INDEX migration_password_reset_log_user_unique ON public.migration_password_reset_log USING btree (user_id)` |


## Policies (RLS)

### `mprl_admin_read`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `has_role(auth.uid(), 'admin'::app_role)` |
| WITH CHECK |  |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_mprl_touch | BEFORE | UPDATE | ROW | enabled | public.tg_mprl_touch_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
