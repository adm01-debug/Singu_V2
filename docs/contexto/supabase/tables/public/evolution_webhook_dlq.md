# public.evolution_webhook_dlq

> EDGE-190: eventos da Evolution que falharam no processamento, para reexecucao idempotente.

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
| 2 | `event` | `text` | não |  |  |  |
| 3 | `instance_name` | `text` | não |  |  |  |
| 4 | `user_id` | `uuid` | sim |  |  |  |
| 5 | `dedupe_key` | `text` | não |  |  |  |
| 6 | `payload` | `jsonb` | não |  |  |  |
| 7 | `origem` | `text` | não | `'webhook'::text` |  |  |
| 8 | `attempts` | `integer` | não | `0` |  |  |
| 9 | `max_attempts` | `integer` | não | `5` |  |  |
| 10 | `next_retry_at` | `timestamp with time zone` | não | `now()` |  |  |
| 11 | `status` | `text` | não | `'pending'::text` |  |  |
| 12 | `last_error` | `text` | sim |  |  |  |
| 13 | `claimed_by` | `uuid` | sim |  |  |  |
| 14 | `lease_expires_at` | `timestamp with time zone` | sim |  |  |  |
| 15 | `resolved_at` | `timestamp with time zone` | sim |  |  |  |
| 16 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 17 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| evolution_webhook_dlq_attempts_check | CHECK | `CHECK (attempts >= 0 AND max_attempts >= 1 AND max_attempts <= 20)` |  |  | sim |
| evolution_webhook_dlq_event_check | CHECK | `CHECK (event = ANY (ARRAY['messages.upsert'::text, 'messages.update'::text, 'connection.update'::text, 'contacts.upsert'::text, 'presence.update'::text, 'call'::text, 'send.message'::text]))` |  |  | sim |
| evolution_webhook_dlq_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| evolution_webhook_dlq_status_check | CHECK | `CHECK (status = ANY (ARRAY['pending'::text, 'processing'::text, 'succeeded'::text, 'failed'::text, 'abandoned'::text]))` |  |  | sim |
| evolution_webhook_dlq_user_id_fkey | FOREIGN KEY | `FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL` | SET NULL | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| evolution_webhook_dlq_dedupe_uidx | btree | dedupe_key | sim | sim | `(status = ANY (ARRAY['pending'::text, 'processing'::text]))` | `CREATE UNIQUE INDEX evolution_webhook_dlq_dedupe_uidx ON public.evolution_webhook_dlq USING btree (dedupe_key) WHERE (status = ANY (ARRAY['pending'::text, 'processing'::text]))` |
| evolution_webhook_dlq_fila_idx | btree | status, next_retry_at | não | sim |  | `CREATE INDEX evolution_webhook_dlq_fila_idx ON public.evolution_webhook_dlq USING btree (status, next_retry_at)` |
| evolution_webhook_dlq_instancia_idx | btree | instance_name | não | sim |  | `CREATE INDEX evolution_webhook_dlq_instancia_idx ON public.evolution_webhook_dlq USING btree (instance_name)` |
| evolution_webhook_dlq_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX evolution_webhook_dlq_pkey ON public.evolution_webhook_dlq USING btree (id)` |


## Policies (RLS)

### `Admins leem a fila de ingestao da Evolution`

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
| evolution_webhook_dlq_touch | BEFORE | UPDATE | ROW | enabled | public.evolution_webhook_dlq_touch_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
