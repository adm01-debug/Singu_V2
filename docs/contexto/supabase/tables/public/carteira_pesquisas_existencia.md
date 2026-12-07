# public.carteira_pesquisas_existencia

> Auditoria da pesquisa de existência de empresa (quem, quando, termo, veredito). Escrita só pela RPC carteira_pesquisar_existencia; leitura só admin/gestor (dono, 06/12/2026).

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
| 3 | `vendedor_id` | `integer` | sim |  |  |  |
| 4 | `tipo` | `text` | não |  |  |  |
| 5 | `termo` | `text` | não |  |  |  |
| 6 | `vereditos` | `text[]` | não | `'{}'::text[]` |  |  |
| 7 | `resultados` | `integer` | não | `0` |  |  |
| 8 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| carteira_pesquisas_existencia_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| carteira_pesquisas_existencia_tipo_check | CHECK | `CHECK (tipo = ANY (ARRAY['CNPJ'::text, 'NOME'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| carteira_pesquisas_existencia_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX carteira_pesquisas_existencia_pkey ON public.carteira_pesquisas_existencia USING btree (id)` |
| idx_carteira_pesquisas_data | btree | created_at | não | sim |  | `CREATE INDEX idx_carteira_pesquisas_data ON public.carteira_pesquisas_existencia USING btree (created_at DESC)` |
| idx_carteira_pesquisas_usuario_data | btree | user_id, created_at | não | sim |  | `CREATE INDEX idx_carteira_pesquisas_usuario_data ON public.carteira_pesquisas_existencia USING btree (user_id, created_at DESC)` |


## Policies (RLS)

### `carteira_pesquisas_existencia_select_gestor`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'manager'::app_role) AS has_role))` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
