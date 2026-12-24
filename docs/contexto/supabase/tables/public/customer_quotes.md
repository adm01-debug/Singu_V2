# public.customer_quotes

> Resumo de orçamento enviado ao cliente. O documento (itens, PDF) é do Promo Gifts; aqui fica só o vínculo com empresa/contato e o marco, para o histórico de relacionamento.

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
| 2 | `company_id` | `uuid` | não |  |  |  |
| 3 | `contact_id` | `uuid` | sim |  |  |  |
| 4 | `origem` | `text` | não | `'GIFTS'::text` |  |  |
| 5 | `origem_orcamento_id` | `text` | não |  |  |  |
| 6 | `numero` | `text` | sim |  |  |  |
| 7 | `enviado_em` | `timestamp with time zone` | não |  |  |  |
| 8 | `validade` | `date` | sim |  |  |  |
| 9 | `valor_total` | `numeric(14,2)` | sim |  |  |  |
| 10 | `canais` | `text[]` | não | `'{}'::text[]` |  |  |
| 11 | `pedido_id` | `text` | sim |  |  |  |
| 12 | `convertido_em` | `timestamp with time zone` | sim |  |  |  |
| 13 | `raw` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 14 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 15 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| customer_quotes_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id)` | NO ACTION | NO ACTION | sim |
| customer_quotes_contact_id_fkey | FOREIGN KEY | `FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE SET NULL` | SET NULL | NO ACTION | sim |
| customer_quotes_origem_check | CHECK | `CHECK (origem = ANY (ARRAY['GIFTS'::text, 'MANUAL'::text]))` |  |  | sim |
| customer_quotes_origem_origem_orcamento_id_key | UNIQUE | `UNIQUE (origem, origem_orcamento_id)` |  |  | sim |
| customer_quotes_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| customer_quotes_origem_origem_orcamento_id_key | btree | origem, origem_orcamento_id | sim | sim |  | `CREATE UNIQUE INDEX customer_quotes_origem_origem_orcamento_id_key ON public.customer_quotes USING btree (origem, origem_orcamento_id)` |
| customer_quotes_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX customer_quotes_pkey ON public.customer_quotes USING btree (id)` |
| idx_customer_quotes_company | btree | company_id, enviado_em | não | sim |  | `CREATE INDEX idx_customer_quotes_company ON public.customer_quotes USING btree (company_id, enviado_em DESC)` |
| idx_customer_quotes_contact | btree | contact_id | não | sim | `(contact_id IS NOT NULL)` | `CREATE INDEX idx_customer_quotes_contact ON public.customer_quotes USING btree (contact_id) WHERE (contact_id IS NOT NULL)` |


## Policies (RLS)

### `customer_quotes_carteira_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(company_id IN ( SELECT fn_carteira_minhas_empresas() AS fn_carteira_minhas_empresas))` |
| WITH CHECK |  |

### `customer_quotes_gestor_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'manager'::app_role) AS has_role))` |
| WITH CHECK |  |

### `customer_quotes_service`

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
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
