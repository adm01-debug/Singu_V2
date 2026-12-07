# public.validacoes_ic

> Fila da Inteligência Comercial: empresa nova do vendedor sem compra em 6 meses; 7 dias para validar (dono, 06/12/2026).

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
| 3 | `company_id` | `uuid` | não |  |  |  |
| 4 | `vendedor_id` | `integer` | sim |  |  |  |
| 5 | `entrou_em` | `timestamp with time zone` | não | `now()` |  |  |
| 6 | `prazo` | `date` | não |  |  |  |
| 7 | `status` | `text` | não | `'PENDENTE'::text` |  |  |
| 8 | `motivo` | `text` | sim |  |  |  |
| 9 | `decidido_por` | `uuid` | sim |  |  |  |
| 10 | `decidido_em` | `timestamp with time zone` | sim |  |  |  |
| 11 | `atraso_registrado_em` | `timestamp with time zone` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| validacoes_ic_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id)` | NO ACTION | NO ACTION | sim |
| validacoes_ic_customer_id_fkey | FOREIGN KEY | `FOREIGN KEY (customer_id) REFERENCES customers(id)` | NO ACTION | NO ACTION | sim |
| validacoes_ic_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| validacoes_ic_reprovacao_com_motivo | CHECK | `CHECK (status <> 'REPROVADA'::text OR NULLIF(btrim(motivo), ''::text) IS NOT NULL)` |  |  | sim |
| validacoes_ic_status_check | CHECK | `CHECK (status = ANY (ARRAY['PENDENTE'::text, 'APROVADA'::text, 'REPROVADA'::text, 'CANCELADA'::text]))` |  |  | sim |
| validacoes_ic_vendedor_id_fkey | FOREIGN KEY | `FOREIGN KEY (vendedor_id) REFERENCES users(id)` | NO ACTION | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_validacoes_ic_cliente | btree | customer_id | não | sim |  | `CREATE INDEX idx_validacoes_ic_cliente ON public.validacoes_ic USING btree (customer_id)` |
| idx_validacoes_ic_company | btree | company_id | não | sim |  | `CREATE INDEX idx_validacoes_ic_company ON public.validacoes_ic USING btree (company_id)` |
| idx_validacoes_ic_pendente_prazo | btree | prazo | não | sim | `(status = 'PENDENTE'::text)` | `CREATE INDEX idx_validacoes_ic_pendente_prazo ON public.validacoes_ic USING btree (prazo) WHERE (status = 'PENDENTE'::text)` |
| uq_validacoes_ic_pendente_cliente | btree | customer_id | sim | sim | `(status = 'PENDENTE'::text)` | `CREATE UNIQUE INDEX uq_validacoes_ic_pendente_cliente ON public.validacoes_ic USING btree (customer_id) WHERE (status = 'PENDENTE'::text)` |
| validacoes_ic_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX validacoes_ic_pkey ON public.validacoes_ic USING btree (id)` |


## Policies (RLS)

### `validacoes_ic_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `( SELECT fn_pode_ver_reprovadas_ic() AS fn_pode_ver_reprovadas_ic)` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
