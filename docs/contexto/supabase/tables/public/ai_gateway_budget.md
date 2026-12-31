# public.ai_gateway_budget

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
| 1 | `function_name` | `text` | não |  |  |  |
| 2 | `window_minutes` | `integer` | não | `60` |  |  |
| 3 | `max_calls` | `integer` | sim |  |  |  |
| 4 | `enabled` | `boolean` | não | `true` |  |  |
| 5 | `note` | `text` | sim |  |  |  |
| 6 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |
| 7 | `max_calls_per_user_day` | `integer` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| ai_gateway_budget_max_calls_check | CHECK | `CHECK (max_calls > 0)` |  |  | sim |
| ai_gateway_budget_max_calls_per_user_day_check | CHECK | `CHECK (max_calls_per_user_day IS NULL OR max_calls_per_user_day > 0)` |  |  | sim |
| ai_gateway_budget_pkey | PRIMARY KEY | `PRIMARY KEY (function_name)` |  |  | sim |
| ai_gateway_budget_window_minutes_check | CHECK | `CHECK (window_minutes >= 1 AND window_minutes <= 10080)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| ai_gateway_budget_pkey | btree | function_name | sim | sim |  | `CREATE UNIQUE INDEX ai_gateway_budget_pkey ON public.ai_gateway_budget USING btree (function_name)` |


## Policies (RLS)

### `Service role manages ai_gateway_budget`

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
