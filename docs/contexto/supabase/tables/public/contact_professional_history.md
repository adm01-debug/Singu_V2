# public.contact_professional_history

> Historico profissional do contato (multiplas empresas/cargos). Guarda a fonte e a data do dado.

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
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `user_id` | `uuid` | não |  |  |  |
| 3 | `contact_id` | `uuid` | não |  |  |  |
| 4 | `company_name` | `text` | não |  |  |  |
| 5 | `role_title` | `text` | sim |  |  |  |
| 6 | `area` | `text` | sim |  |  |  |
| 7 | `start_date` | `date` | sim |  |  |  |
| 8 | `end_date` | `date` | sim |  |  |  |
| 9 | `is_current` | `boolean` | não | `false` |  |  |
| 10 | `description` | `text` | sim |  |  |  |
| 11 | `source` | `text` | não | `'manual'::text` |  |  |
| 12 | `source_url` | `text` | sim |  |  |  |
| 13 | `source_date` | `date` | sim |  |  |  |
| 14 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 15 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| contact_professional_history_contact_id_fkey | FOREIGN KEY | `FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| contact_professional_history_periodo_valido | CHECK | `CHECK (start_date IS NULL OR end_date IS NULL OR end_date >= start_date)` |  |  | sim |
| contact_professional_history_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| contact_professional_history_source_check | CHECK | `CHECK (source = ANY (ARRAY['manual'::text, 'linkedin'::text, 'importacao'::text, 'outro'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| contact_professional_history_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX contact_professional_history_pkey ON public.contact_professional_history USING btree (id)` |
| idx_contact_professional_history_contact | btree | contact_id | não | sim |  | `CREATE INDEX idx_contact_professional_history_contact ON public.contact_professional_history USING btree (contact_id)` |
| idx_contact_professional_history_user | btree | user_id | não | sim |  | `CREATE INDEX idx_contact_professional_history_user ON public.contact_professional_history USING btree (user_id)` |


## Policies (RLS)

### `contact_professional_history_manager_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(has_role(( SELECT auth.uid() AS uid), 'manager'::app_role) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |
| WITH CHECK |  |

### `contact_professional_history_owner_all`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = contact_professional_history.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |
| WITH CHECK | `((EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = contact_professional_history.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_contact_professional_history_updated_at | BEFORE | UPDATE | ROW | enabled | public.set_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
