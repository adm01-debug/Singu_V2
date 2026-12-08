# public.rate_limit_windows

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
| 1 | `bucket` | `text` | não |  |  |  |
| 2 | `window_start` | `timestamp with time zone` | não |  |  |  |
| 3 | `hits` | `integer` | não | `0` |  |  |
| 4 | `expires_at` | `timestamp with time zone` | não |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| rate_limit_windows_pkey | PRIMARY KEY | `PRIMARY KEY (bucket, window_start)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_rate_limit_windows_expires | btree | expires_at | não | sim |  | `CREATE INDEX idx_rate_limit_windows_expires ON public.rate_limit_windows USING btree (expires_at)` |
| rate_limit_windows_pkey | btree | bucket, window_start | sim | sim |  | `CREATE UNIQUE INDEX rate_limit_windows_pkey ON public.rate_limit_windows USING btree (bucket, window_start)` |


## Policies (RLS)

### `rate_limit_windows_service_only`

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
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
