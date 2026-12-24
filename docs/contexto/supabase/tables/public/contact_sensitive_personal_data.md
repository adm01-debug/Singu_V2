# public.contact_sensitive_personal_data

> Dado pessoal sensivel do contato (LGPD art. 11). Hoje: religiao. Tabela separada de contacts para nao aparecer em listas, exportacoes ou consultas amplas. Valor so existe com consentimento (data e forma) registrado. Visivel apenas ao dono da carteira e ao gestor.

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
| 1 | `contact_id` | `uuid` | não |  |  |  |
| 2 | `user_id` | `uuid` | não |  |  |  |
| 3 | `religiao` | `text` | sim |  |  |  |
| 4 | `religiao_consentimento_em` | `timestamp with time zone` | sim |  |  |  |
| 5 | `religiao_consentimento_forma` | `text` | sim |  |  |  |
| 6 | `religiao_consentimento_evidencia` | `text` | sim |  |  |  |
| 7 | `observacoes` | `text` | sim |  |  |  |
| 8 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 9 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |
| 10 | `rg_numero` | `text` | sim |  |  |  |
| 11 | `rg_orgao_emissor` | `text` | sim |  |  |  |
| 12 | `rg_uf` | `text` | sim |  |  |  |
| 13 | `cnh_numero` | `text` | sim |  |  |  |
| 14 | `cnh_categoria` | `text` | sim |  |  |  |
| 15 | `cnh_validade` | `date` | sim |  |  |  |
| 16 | `documentos_consentimento_em` | `timestamp with time zone` | sim |  |  |  |
| 17 | `documentos_consentimento_forma` | `text` | sim |  |  |  |
| 18 | `documentos_consentimento_evidencia` | `text` | sim |  |  |  |
| 19 | `saude_alergias` | `text[]` | não | `'{}'::text[]` |  |  |
| 20 | `saude_restricoes_alimentares` | `text[]` | não | `'{}'::text[]` |  |  |
| 21 | `saude_observacoes` | `text` | sim |  |  |  |
| 22 | `saude_consentimento_em` | `timestamp with time zone` | sim |  |  |  |
| 23 | `saude_consentimento_forma` | `text` | sim |  |  |  |
| 24 | `saude_consentimento_evidencia` | `text` | sim |  |  |  |
| 25 | `religiao_origem` | `text` | sim |  |  | De onde veio a religiao: vendedor (com consentimento) ou bitrix_sem_consentimento (importada, falta confirmar). |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| contact_sensitive_documentos_consentimento_obrigatorio | CHECK | `CHECK (rg_numero IS NULL AND cnh_numero IS NULL OR documentos_consentimento_em IS NOT NULL AND documentos_consentimento_forma IS NOT NULL)` |  |  | sim |
| contact_sensitive_documentos_forma_valida | CHECK | `CHECK (documentos_consentimento_forma IS NULL OR (documentos_consentimento_forma = ANY (ARRAY['verbal'::text, 'escrito'::text, 'digital'::text, 'outro'::text])))` |  |  | sim |
| contact_sensitive_personal_d_religiao_consentimento_forma_check | CHECK | `CHECK (religiao_consentimento_forma IS NULL OR (religiao_consentimento_forma = ANY (ARRAY['verbal'::text, 'escrito'::text, 'digital'::text, 'outro'::text])))` |  |  | sim |
| contact_sensitive_personal_data_consentimento_obrigatorio | CHECK | `CHECK (religiao IS NULL OR religiao_consentimento_em IS NOT NULL AND religiao_consentimento_forma IS NOT NULL OR COALESCE(religiao_origem, ''::text) = 'bitrix_sem_consentimento'::text)` |  |  | sim |
| contact_sensitive_personal_data_contact_id_fkey | FOREIGN KEY | `FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| contact_sensitive_personal_data_pkey | PRIMARY KEY | `PRIMARY KEY (contact_id)` |  |  | sim |
| contact_sensitive_personal_data_religiao_origem_valida | CHECK | `CHECK (religiao_origem IS NULL OR (religiao_origem = ANY (ARRAY['vendedor'::text, 'bitrix_sem_consentimento'::text])))` |  |  | sim |
| contact_sensitive_saude_consentimento_obrigatorio | CHECK | `CHECK (cardinality(saude_alergias) = 0 AND cardinality(saude_restricoes_alimentares) = 0 AND saude_observacoes IS NULL OR saude_consentimento_em IS NOT NULL AND saude_consentimento_forma IS NOT NULL)` |  |  | sim |
| contact_sensitive_saude_forma_valida | CHECK | `CHECK (saude_consentimento_forma IS NULL OR (saude_consentimento_forma = ANY (ARRAY['verbal'::text, 'escrito'::text, 'digital'::text, 'outro'::text])))` |  |  | sim |
| contact_sensitive_ufs_validas | CHECK | `CHECK (rg_uf IS NULL OR rg_uf ~ '^[A-Z]{2}$'::text)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| contact_sensitive_personal_data_pkey | btree | contact_id | sim | sim |  | `CREATE UNIQUE INDEX contact_sensitive_personal_data_pkey ON public.contact_sensitive_personal_data USING btree (contact_id)` |


## Policies (RLS)

### `contact_sensitive_personal_data_manager_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(has_role(( SELECT auth.uid() AS uid), 'manager'::app_role) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |
| WITH CHECK |  |

### `contact_sensitive_personal_data_owner_all`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = contact_sensitive_personal_data.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |
| WITH CHECK | `((EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = contact_sensitive_personal_data.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_contact_sensitive_personal_data_updated_at | BEFORE | UPDATE | ROW | enabled | public.set_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
