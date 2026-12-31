# public.carteira_protecoes

> 20 empresas protegidas por vendedor (dono, 06/12/2026). Proteção de 6 meses; uma vez por ciclo de compra. Escrita só por carteira_proteger/carteira_desproteger/carteira_expirar_protecoes e pela compra.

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
| 4 | `vendedor_id` | `integer` | não |  |  |  |
| 5 | `protegida_em` | `date` | não | `CURRENT_DATE` |  |  |
| 6 | `expira_em` | `date` | não |  |  |  |
| 7 | `encerrada_em` | `timestamp with time zone` | sim |  |  |  |
| 8 | `motivo_fim` | `text` | sim |  |  |  |
| 9 | `criada_por` | `uuid` | sim |  |  |  |
| 10 | `encerrada_por` | `uuid` | sim |  |  |  |
| 11 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| carteira_protecoes_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id)` | NO ACTION | NO ACTION | sim |
| carteira_protecoes_customer_id_fkey | FOREIGN KEY | `FOREIGN KEY (customer_id) REFERENCES customers(id)` | NO ACTION | NO ACTION | sim |
| carteira_protecoes_fim_coerente | CHECK | `CHECK ((encerrada_em IS NULL) = (motivo_fim IS NULL))` |  |  | sim |
| carteira_protecoes_motivo_fim_check | CHECK | `CHECK (motivo_fim = ANY (ARRAY['COMPROU'::text, 'VENCEU'::text, 'RETIRADA'::text]))` |  |  | sim |
| carteira_protecoes_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| carteira_protecoes_prazo | CHECK | `CHECK (expira_em > protegida_em)` |  |  | sim |
| carteira_protecoes_vendedor_id_fkey | FOREIGN KEY | `FOREIGN KEY (vendedor_id) REFERENCES users(id)` | NO ACTION | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| carteira_protecoes_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX carteira_protecoes_pkey ON public.carteira_protecoes USING btree (id)` |
| idx_carteira_protecoes_cliente | btree | customer_id, protegida_em | não | sim |  | `CREATE INDEX idx_carteira_protecoes_cliente ON public.carteira_protecoes USING btree (customer_id, protegida_em DESC)` |
| idx_carteira_protecoes_company | btree | company_id | não | sim |  | `CREATE INDEX idx_carteira_protecoes_company ON public.carteira_protecoes USING btree (company_id)` |
| idx_carteira_protecoes_expira_ativas | btree | expira_em | não | sim | `(encerrada_em IS NULL)` | `CREATE INDEX idx_carteira_protecoes_expira_ativas ON public.carteira_protecoes USING btree (expira_em) WHERE (encerrada_em IS NULL)` |
| idx_carteira_protecoes_vendedor_ativas | btree | vendedor_id | não | sim | `(encerrada_em IS NULL)` | `CREATE INDEX idx_carteira_protecoes_vendedor_ativas ON public.carteira_protecoes USING btree (vendedor_id) WHERE (encerrada_em IS NULL)` |
| uq_carteira_protecoes_ativa_cliente | btree | customer_id | sim | sim | `(encerrada_em IS NULL)` | `CREATE UNIQUE INDEX uq_carteira_protecoes_ativa_cliente ON public.carteira_protecoes USING btree (customer_id) WHERE (encerrada_em IS NULL)` |


## Policies (RLS)

### `carteira_protecoes_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((vendedor_id = ( SELECT fn_usuario_app_id() AS fn_usuario_app_id)) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'manager'::app_role) AS has_role))` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
