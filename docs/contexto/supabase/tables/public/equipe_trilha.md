# public.equipe_trilha

> Campos que uma correção mudou em uma ficha ou perfil da equipe, como estavam antes. Só o banco escreve; nada se apaga.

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
| 1 | `id` | `bigint` | não |  | a |  |
| 2 | `tabela` | `text` | não |  |  |  |
| 3 | `registro` | `text` | não |  |  |  |
| 4 | `antes` | `jsonb` | não |  |  |  |
| 5 | `motivo` | `text` | não |  |  |  |
| 6 | `origem` | `text` | não |  |  |  |
| 7 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| equipe_trilha_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| equipe_trilha_tabela_valida | CHECK | `CHECK (tabela = ANY (ARRAY['users'::text, 'profiles'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| equipe_trilha_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX equipe_trilha_pkey ON public.equipe_trilha USING btree (id)` |


## Policies (RLS)

### `equipe_trilha_admin`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role)` |
| WITH CHECK |  |

### `equipe_trilha_servico`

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
| authenticated | SELECT |
| service_role | INSERT, SELECT |
