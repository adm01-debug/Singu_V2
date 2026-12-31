# public.cadastro_triagem

> Funil de entrada: papel e empresa de cada contato que chegou sozinho pelo Zapp ou Hello.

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
| 1 | `contact_id` | `uuid` | não |  |  |  |
| 2 | `origem` | `text` | não | `'outro'::text` |  |  |
| 3 | `status` | `text` | não | `'aguardando'::text` |  |  |
| 4 | `papel` | `text` | sim |  |  |  |
| 5 | `confianca` | `text` | sim |  |  |  |
| 6 | `categoria_fornecedor` | `text` | sim |  |  |  |
| 7 | `prova` | `text` | sim |  |  |  |
| 8 | `empresa_citada` | `text` | sim |  |  |  |
| 9 | `company_id` | `uuid` | sim |  |  |  |
| 10 | `metodo` | `text` | sim |  |  |  |
| 11 | `tentativas` | `integer` | não | `0` |  |  |
| 12 | `proxima_em` | `timestamp with time zone` | não | `now()` |  |  |
| 13 | `textos_ate` | `timestamp with time zone` | sim |  |  |  |
| 14 | `decidido_por` | `uuid` | sim |  |  |  |
| 15 | `decidido_em` | `timestamp with time zone` | sim |  |  |  |
| 16 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 17 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| cadastro_triagem_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE SET NULL` | SET NULL | NO ACTION | sim |
| cadastro_triagem_confianca_check | CHECK | `CHECK (confianca = ANY (ARRAY['alta'::text, 'media'::text, 'baixa'::text]))` |  |  | sim |
| cadastro_triagem_contact_id_fkey | FOREIGN KEY | `FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| cadastro_triagem_origem_check | CHECK | `CHECK (origem = ANY (ARRAY['zapp'::text, 'hello'::text, 'site'::text, 'outro'::text]))` |  |  | sim |
| cadastro_triagem_papel_check | CHECK | `CHECK (papel = ANY (ARRAY['cliente'::text, 'fornecedor'::text, 'prestador'::text, 'transportadora'::text, 'parceiro'::text, 'concorrente'::text, 'outro'::text]))` |  |  | sim |
| cadastro_triagem_pkey | PRIMARY KEY | `PRIMARY KEY (contact_id)` |  |  | sim |
| cadastro_triagem_status_check | CHECK | `CHECK (status = ANY (ARRAY['aguardando'::text, 'sugerido'::text, 'aplicado'::text, 'confirmado'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| cadastro_triagem_abertos_idx | btree | status, proxima_em | não | sim | `(status = ANY (ARRAY['aguardando'::text, 'sugerido'::text]))` | `CREATE INDEX cadastro_triagem_abertos_idx ON public.cadastro_triagem USING btree (status, proxima_em) WHERE (status = ANY (ARRAY['aguardando'::text, 'sugerido'::text]))` |
| cadastro_triagem_company_idx | btree | company_id | não | sim |  | `CREATE INDEX cadastro_triagem_company_idx ON public.cadastro_triagem USING btree (company_id)` |
| cadastro_triagem_pkey | btree | contact_id | sim | sim |  | `CREATE UNIQUE INDEX cadastro_triagem_pkey ON public.cadastro_triagem USING btree (contact_id)` |


## Policies (RLS)

### `cadastro_triagem_insert`

| campo | valor |
|---|---|
| comando | INSERT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING |  |
| WITH CHECK | `(EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = cadastro_triagem.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))` |

### `cadastro_triagem_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM contacts c   WHERE (c.id = cadastro_triagem.contact_id)))` |
| WITH CHECK |  |

### `cadastro_triagem_update`

| campo | valor |
|---|---|
| comando | UPDATE |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = cadastro_triagem.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))` |
| WITH CHECK | `(EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = cadastro_triagem.contact_id) AND (c.user_id = ( SELECT auth.uid() AS uid)))))` |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
