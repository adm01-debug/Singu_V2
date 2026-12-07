# public.carteira_alertas

> Marcos de alerta já emitidos por cliente: SAIDA (90/60/30/15 dias, referencia = data de saída) e PRIMEIRO_CONTATO (7/15 dias, referencia = início da posse). Escrita só por carteira_gerar_alertas().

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
| 2 | `customer_id` | `uuid` | não |  |  |  |
| 3 | `company_id` | `uuid` | sim |  |  |  |
| 4 | `vendedor_id` | `integer` | sim |  |  |  |
| 5 | `tipo` | `text` | não |  |  |  |
| 6 | `marco` | `integer` | não |  |  |  |
| 7 | `referencia` | `date` | não |  |  |  |
| 8 | `devolvido_ao_gestor` | `boolean` | não | `false` |  |  |
| 9 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| carteira_alertas_customer_id_fkey | FOREIGN KEY | `FOREIGN KEY (customer_id) REFERENCES customers(id)` | NO ACTION | NO ACTION | sim |
| carteira_alertas_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| carteira_alertas_tipo_check | CHECK | `CHECK (tipo = ANY (ARRAY['SAIDA'::text, 'PRIMEIRO_CONTATO'::text]))` |  |  | sim |
| carteira_alertas_unico | UNIQUE | `UNIQUE (customer_id, tipo, marco, referencia)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| carteira_alertas_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX carteira_alertas_pkey ON public.carteira_alertas USING btree (id)` |
| carteira_alertas_unico | btree | customer_id, tipo, marco, referencia | sim | sim |  | `CREATE UNIQUE INDEX carteira_alertas_unico ON public.carteira_alertas USING btree (customer_id, tipo, marco, referencia)` |
| idx_carteira_alertas_company | btree | company_id | não | sim |  | `CREATE INDEX idx_carteira_alertas_company ON public.carteira_alertas USING btree (company_id)` |
| idx_carteira_alertas_vendedor | btree | vendedor_id, created_at | não | sim |  | `CREATE INDEX idx_carteira_alertas_vendedor ON public.carteira_alertas USING btree (vendedor_id, created_at DESC)` |


## Policies (RLS)

### `carteira_alertas_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((vendedor_id = ( SELECT fn_usuario_app_id() AS fn_usuario_app_id)) OR ( SELECT fn_eh_gestor_ou_admin() AS fn_eh_gestor_ou_admin))` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
