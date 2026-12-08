# public.carrier_pracas

> Pracas (cidades atendidas) da transportadora. Fonte da verdade: carriers.cidades_atendidas e estados_atendidos passam a ser espelho mantido por trigger. Regra do dono: o cadastro MANUAL vence o automatico (API/raspagem), e o automatico exige conferencia antes de valer.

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
| 2 | `carrier_id` | `uuid` | não |  |  |  |
| 3 | `uf` | `character(2)` | não |  |  |  |
| 4 | `cidade` | `text` | não |  |  |  |
| 5 | `codigo_ibge` | `text` | sim |  |  |  |
| 6 | `atendida` | `boolean` | não | `true` |  |  |
| 7 | `prazo_dias` | `integer` | sim |  |  |  |
| 8 | `origem` | `text` | não | `'manual'::text` |  | manual = cadastro humano (vence sempre); api/raspagem/importacao = automatico (nao sobrescreve manual, nasce com conferida = false). |
| 9 | `conferida` | `boolean` | não | `false` |  | Conferencia humana da praca automatica. Praca manual nasce conferida. |
| 10 | `conferida_em` | `timestamp with time zone` | sim |  |  |  |
| 11 | `conferida_por` | `uuid` | sim |  |  |  |
| 12 | `observacoes` | `text` | sim |  |  |  |
| 13 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 14 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| carrier_pracas_carrier_id_fkey | FOREIGN KEY | `FOREIGN KEY (carrier_id) REFERENCES carriers(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| carrier_pracas_cidade_check | CHECK | `CHECK (btrim(cidade) <> ''::text)` |  |  | sim |
| carrier_pracas_origem_check | CHECK | `CHECK (origem = ANY (ARRAY['manual'::text, 'api'::text, 'raspagem'::text, 'importacao'::text]))` |  |  | sim |
| carrier_pracas_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| carrier_pracas_prazo_dias_check | CHECK | `CHECK (prazo_dias IS NULL OR prazo_dias >= 0 AND prazo_dias <= 365)` |  |  | sim |
| carrier_pracas_uf_check | CHECK | `CHECK (uf ~ '^[A-Z]{2}$'::text)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| carrier_pracas_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX carrier_pracas_pkey ON public.carrier_pracas USING btree (id)` |
| idx_carrier_pracas_carrier | btree | carrier_id | não | sim |  | `CREATE INDEX idx_carrier_pracas_carrier ON public.carrier_pracas USING btree (carrier_id)` |
| idx_carrier_pracas_uf | btree | uf | não | sim |  | `CREATE INDEX idx_carrier_pracas_uf ON public.carrier_pracas USING btree (uf)` |
| uq_carrier_pracas_praca | btree | carrier_id, uf | sim | sim |  | `CREATE UNIQUE INDEX uq_carrier_pracas_praca ON public.carrier_pracas USING btree (carrier_id, uf, lower(btrim(cidade)))` |


## Policies (RLS)

### `carrier_pracas_gestor_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `has_role(( SELECT auth.uid() AS uid), 'manager'::app_role)` |
| WITH CHECK |  |

### `carrier_pracas_owner_or_admin`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(((EXISTS ( SELECT 1    FROM (carriers ca      JOIN companies co ON ((co.id = ca.company_id)))   WHERE ((ca.id = carrier_pracas.carrier_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))) OR (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))) AND (fn_pode_ver_reprovadas_ic() OR (NOT (EXISTS ( SELECT 1    FROM carriers ca2   WHERE ((ca2.id = carrier_pracas.carrier_id) AND fn_empresa_reprovada_ic(ca2.company_id)))))))` |
| WITH CHECK | `(((EXISTS ( SELECT 1    FROM (carriers ca      JOIN companies co ON ((co.id = ca.company_id)))   WHERE ((ca.id = carrier_pracas.carrier_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))) OR (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))) AND (fn_pode_ver_reprovadas_ic() OR (NOT (EXISTS ( SELECT 1    FROM carriers ca2   WHERE ((ca2.id = carrier_pracas.carrier_id) AND fn_empresa_reprovada_ic(ca2.company_id)))))))` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_carrier_pracas_manual_vence | BEFORE | INSERT OR UPDATE | ROW | enabled | public.fn_carrier_pracas_manual_vence |
| trg_carrier_pracas_sync_arrays | AFTER | INSERT OR DELETE OR UPDATE | ROW | enabled | public.fn_carrier_pracas_sync_arrays |
| trg_carrier_pracas_updated_at | BEFORE | UPDATE | ROW | enabled | public.set_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
