# public.contato_nao_contatar

> Pedidos para não receber contato comercial, com data e origem. "valendo" e "a_confirmar" seguram o envio automático. Mensagem de pedido em andamento continua. Nada se apaga.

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
| usada por views | public.vw_leads_full |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `contact_id` | `uuid` | não |  |  |  |
| 3 | `origem` | `text` | não |  |  |  |
| 4 | `referencia` | `text` | não |  |  |  |
| 5 | `pedido_em` | `timestamp with time zone` | não |  |  |  |
| 6 | `situacao` | `text` | não |  |  |  |
| 7 | `decidido_por` | `uuid` | sim |  |  |  |
| 8 | `decidido_em` | `timestamp with time zone` | sim |  |  |  |
| 9 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| contato_nao_contatar_contact_id_fkey | FOREIGN KEY | `FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE RESTRICT` | RESTRICT | NO ACTION | sim |
| contato_nao_contatar_pedido_unico | UNIQUE | `UNIQUE (origem, referencia)` |  |  | sim |
| contato_nao_contatar_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| contato_nao_contatar_situacao_valida | CHECK | `CHECK (situacao = ANY (ARRAY['a_confirmar'::text, 'valendo'::text, 'nao_procede'::text, 'autorizou_de_novo'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| contato_nao_contatar_pedido_unico | btree | origem, referencia | sim | sim |  | `CREATE UNIQUE INDEX contato_nao_contatar_pedido_unico ON public.contato_nao_contatar USING btree (origem, referencia)` |
| contato_nao_contatar_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX contato_nao_contatar_pkey ON public.contato_nao_contatar USING btree (id)` |
| idx_contato_nao_contatar_valendo | btree | contact_id | não | sim | `(situacao = 'valendo'::text)` | `CREATE INDEX idx_contato_nao_contatar_valendo ON public.contato_nao_contatar USING btree (contact_id) WHERE (situacao = 'valendo'::text)` |


## Policies (RLS)

### `contato_nao_contatar_decisao`

| campo | valor |
|---|---|
| comando | UPDATE |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM contacts c   WHERE (c.id = contato_nao_contatar.contact_id)))` |
| WITH CHECK | `(EXISTS ( SELECT 1    FROM contacts c   WHERE (c.id = contato_nao_contatar.contact_id)))` |

### `contato_nao_contatar_leitura`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM contacts c   WHERE (c.id = contato_nao_contatar.contact_id)))` |
| WITH CHECK |  |

### `contato_nao_contatar_servico`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | service_role |
| USING | `true` |
| WITH CHECK | `true` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_contato_nao_contatar_carimbo | BEFORE | UPDATE | ROW | enabled | public.fn_contato_nao_contatar_carimbo |


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | INSERT, SELECT, UPDATE |


Grants por coluna:

| coluna | role | privilégios |
|---|---|---|
| situacao | authenticated | UPDATE |
