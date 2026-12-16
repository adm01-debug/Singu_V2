# public.lead_history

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
| 2 | `lead_id` | `uuid` | não |  |  |  |
| 3 | `campo` | `character varying(100)` | não |  |  |  |
| 4 | `valor_anterior` | `text` | sim |  |  |  |
| 5 | `valor_novo` | `text` | sim |  |  |  |
| 6 | `stage_anterior_id` | `uuid` | sim |  |  |  |
| 7 | `stage_novo_id` | `uuid` | sim |  |  |  |
| 8 | `changed_by` | `uuid` | sim |  |  |  |
| 9 | `changed_at` | `timestamp with time zone` | sim | `now()` |  |  |
| 10 | `observacao` | `text` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| lead_history_lead_id_fkey | FOREIGN KEY | `FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| lead_history_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| lead_history_stage_anterior_id_fkey | FOREIGN KEY | `FOREIGN KEY (stage_anterior_id) REFERENCES pipeline_stages(id)` | NO ACTION | NO ACTION | sim |
| lead_history_stage_novo_id_fkey | FOREIGN KEY | `FOREIGN KEY (stage_novo_id) REFERENCES pipeline_stages(id)` | NO ACTION | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_lead_history_lead_id | btree | lead_id | não | sim |  | `CREATE INDEX idx_lead_history_lead_id ON public.lead_history USING btree (lead_id)` |
| lead_history_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX lead_history_pkey ON public.lead_history USING btree (id)` |


## Policies (RLS)

### `lead_history_insert`

| campo | valor |
|---|---|
| comando | INSERT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING |  |
| WITH CHECK | `((EXISTS ( SELECT 1    FROM leads l   WHERE ((l.id = lead_history.lead_id) AND ((l.owner_id = ( SELECT auth.uid() AS uid)) OR (l.created_by_id = ( SELECT auth.uid() AS uid)))))) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role))` |

### `lead_history_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((EXISTS ( SELECT 1    FROM leads l   WHERE ((l.id = lead_history.lead_id) AND ((l.owner_id = ( SELECT auth.uid() AS uid)) OR (l.created_by_id = ( SELECT auth.uid() AS uid)))))) OR ( SELECT has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AS has_role))` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | INSERT, SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
