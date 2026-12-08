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


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| contact_sensitive_personal_d_religiao_consentimento_forma_check | CHECK | `CHECK (religiao_consentimento_forma IS NULL OR (religiao_consentimento_forma = ANY (ARRAY['verbal'::text, 'escrito'::text, 'digital'::text, 'outro'::text])))` |  |  | sim |
| contact_sensitive_personal_data_consentimento_obrigatorio | CHECK | `CHECK (religiao IS NULL OR religiao_consentimento_em IS NOT NULL AND religiao_consentimento_forma IS NOT NULL)` |  |  | sim |
| contact_sensitive_personal_data_contact_id_fkey | FOREIGN KEY | `FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| contact_sensitive_personal_data_pkey | PRIMARY KEY | `PRIMARY KEY (contact_id)` |  |  | sim |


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
