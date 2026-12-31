# public.contact_education

> Formacao academica do contato (multipla). Guarda a fonte e a data do dado (linkedin/importacao/manual).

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
| 4 | `level` | `text` | não | `'outro'::text` |  |  |
| 5 | `course` | `text` | sim |  |  |  |
| 6 | `institution` | `text` | sim |  |  |  |
| 7 | `status` | `text` | não | `'concluido'::text` |  |  |
| 8 | `start_year` | `integer` | sim |  |  |  |
| 9 | `end_year` | `integer` | sim |  |  |  |
| 10 | `source` | `text` | não | `'manual'::text` |  |  |
| 11 | `source_url` | `text` | sim |  |  |  |
| 12 | `source_date` | `date` | sim |  |  |  |
| 13 | `notes` | `text` | sim |  |  |  |
| 14 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 15 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| contact_education_contact_id_fkey | FOREIGN KEY | `FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| contact_education_end_year_check | CHECK | `CHECK (end_year IS NULL OR end_year >= 1900 AND end_year <= 2100)` |  |  | sim |
| contact_education_level_check | CHECK | `CHECK (level = ANY (ARRAY['fundamental'::text, 'medio'::text, 'tecnico'::text, 'graduacao'::text, 'pos_graduacao'::text, 'mestrado'::text, 'doutorado'::text, 'outro'::text]))` |  |  | sim |
| contact_education_periodo_valido | CHECK | `CHECK (start_year IS NULL OR end_year IS NULL OR end_year >= start_year)` |  |  | sim |
| contact_education_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| contact_education_source_check | CHECK | `CHECK (source = ANY (ARRAY['manual'::text, 'linkedin'::text, 'importacao'::text, 'outro'::text]))` |  |  | sim |
| contact_education_start_year_check | CHECK | `CHECK (start_year IS NULL OR start_year >= 1900 AND start_year <= 2100)` |  |  | sim |
| contact_education_status_check | CHECK | `CHECK (status = ANY (ARRAY['cursando'::text, 'concluido'::text, 'trancado'::text, 'outro'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| contact_education_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX contact_education_pkey ON public.contact_education USING btree (id)` |
| idx_contact_education_contact | btree | contact_id | não | sim |  | `CREATE INDEX idx_contact_education_contact ON public.contact_education USING btree (contact_id)` |
| idx_contact_education_user | btree | user_id | não | sim |  | `CREATE INDEX idx_contact_education_user ON public.contact_education USING btree (user_id)` |


## Policies (RLS)

### `contact_education_manager_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(has_role(( SELECT auth.uid() AS uid), 'manager'::app_role) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |
| WITH CHECK |  |

### `contact_education_owner_all`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = contact_education.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |
| WITH CHECK | `((EXISTS ( SELECT 1    FROM contacts c   WHERE ((c.id = contact_education.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT fn_contato_de_empresa_reprovada_ic(contact_id))))` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_contact_education_updated_at | BEFORE | UPDATE | ROW | enabled | public.set_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
