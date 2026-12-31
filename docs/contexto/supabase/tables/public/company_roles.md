# public.company_roles

> Papéis da empresa por período. Uma empresa pode ter vários abertos ao mesmo tempo. Encerrar grava encerrado_em; não se apaga.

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
| 3 | `papel` | `text` | não |  |  |  |
| 4 | `subtipo` | `text` | sim |  |  |  |
| 5 | `origem` | `text` | não | `'cadastro'::text` |  |  |
| 6 | `iniciado_em` | `timestamp with time zone` | não | `now()` |  |  |
| 7 | `criado_por` | `uuid` | sim |  |  |  |
| 8 | `encerrado_em` | `timestamp with time zone` | sim |  |  |  |
| 9 | `encerrado_por` | `uuid` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| company_roles_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE RESTRICT` | RESTRICT | NO ACTION | sim |
| company_roles_origem_valida | CHECK | `CHECK (origem = ANY (ARRAY['cadastro'::text, 'tela'::text, 'carga_inicial'::text, 'juncao'::text]))` |  |  | sim |
| company_roles_papel_valido | CHECK | `CHECK (papel = ANY (ARRAY['cliente'::text, 'fornecedor'::text, 'prestador'::text, 'transportadora'::text, 'parceiro'::text]))` |  |  | sim |
| company_roles_periodo_valido | CHECK | `CHECK (encerrado_em IS NULL OR encerrado_em >= iniciado_em)` |  |  | sim |
| company_roles_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| company_roles_subtipo_valido | CHECK | `CHECK (subtipo IS NULL OR papel = 'fornecedor'::text AND (subtipo = ANY (ARRAY['revenda'::text, 'suprimentos'::text])))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| company_roles_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX company_roles_pkey ON public.company_roles USING btree (id)` |
| idx_company_roles_papel_aberto | btree | papel | não | sim | `(encerrado_em IS NULL)` | `CREATE INDEX idx_company_roles_papel_aberto ON public.company_roles USING btree (papel) WHERE (encerrado_em IS NULL)` |
| uq_company_roles_aberto | btree | company_id, papel | sim | sim | `(encerrado_em IS NULL)` | `CREATE UNIQUE INDEX uq_company_roles_aberto ON public.company_roles USING btree (company_id, papel) WHERE (encerrado_em IS NULL)` |


## Policies (RLS)

### `company_roles_abrir`

| campo | valor |
|---|---|
| comando | INSERT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING |  |
| WITH CHECK | `(EXISTS ( SELECT 1    FROM companies c   WHERE ((c.id = company_roles.company_id) AND ((c.user_id = ( SELECT auth.uid() AS uid)) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) OR (c.id IN ( SELECT fn_carteira_minhas_empresas() AS fn_carteira_minhas_empresas))))))` |

### `company_roles_encerrar`

| campo | valor |
|---|---|
| comando | UPDATE |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM companies c   WHERE ((c.id = company_roles.company_id) AND ((c.user_id = ( SELECT auth.uid() AS uid)) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) OR (c.id IN ( SELECT fn_carteira_minhas_empresas() AS fn_carteira_minhas_empresas))))))` |
| WITH CHECK | `(EXISTS ( SELECT 1    FROM companies c   WHERE ((c.id = company_roles.company_id) AND ((c.user_id = ( SELECT auth.uid() AS uid)) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role) OR (c.id IN ( SELECT fn_carteira_minhas_empresas() AS fn_carteira_minhas_empresas))))))` |

### `company_roles_leitura`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM companies c   WHERE (c.id = company_roles.company_id)))` |
| WITH CHECK |  |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_company_roles_guarda | BEFORE | INSERT OR UPDATE | ROW | enabled | public.fn_company_roles_guarda |


## Grants

| role | privilégios |
|---|---|
| authenticated | INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
