# public.cooperativa_indicadores_ifdata

> Bureau de cooperativas: numeros oficiais do Banco Central (IF.data) por data-base trimestral. APPEND-ONLY: nunca sobrescreve trimestre anterior; correcao entra como nova revisao. Cobre confederacao, central e singular.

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
| usada por views | public.vw_cooperativa_indicadores_atual |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `company_id` | `uuid` | não |  |  |  |
| 3 | `data_base` | `date` | não |  |  | Ultimo dia do trimestre de referencia (31/03, 30/06, 30/09, 31/12). |
| 4 | `revisao` | `integer` | não | `1` |  | Versao do trimestre. 1 = publicacao original; >1 = correcao/republicacao sem perder a anterior. |
| 5 | `fonte` | `text` | não | `'bcb_ifdata'::text` |  |  |
| 6 | `fonte_url` | `text` | sim |  |  |  |
| 7 | `ranking` | `integer` | sim |  |  |  |
| 8 | `ativo_total` | `numeric(20,2)` | sim |  |  |  |
| 9 | `carteira_credito` | `numeric(20,2)` | sim |  |  |  |
| 10 | `depositos` | `numeric(20,2)` | sim |  |  |  |
| 11 | `captacoes` | `numeric(20,2)` | sim |  |  |  |
| 12 | `recursos_custodia` | `numeric(20,2)` | sim |  |  |  |
| 13 | `patrimonio_liquido` | `numeric(20,2)` | sim |  |  |  |
| 14 | `indice_basileia` | `numeric(8,4)` | sim |  |  |  |
| 15 | `numero_associados` | `integer` | sim |  |  |  |
| 16 | `numero_pas` | `integer` | sim |  |  |  |
| 17 | `indicadores_extra` | `jsonb` | não | `'{}'::jsonb` |  | Demais indicadores do painel publico do Bureau/BI.COOP sem coluna propria, com a fonte declarada. |
| 18 | `coletado_em` | `timestamp with time zone` | não | `now()` |  |  |
| 19 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| cooperativa_indicadores_data_base_minima | CHECK | `CHECK (data_base >= '2012-03-31'::date)` |  |  | sim |
| cooperativa_indicadores_data_base_trimestral | CHECK | `CHECK ((date_trunc('quarter'::text, data_base::timestamp with time zone)::date + '3 mons -1 days'::interval) = data_base)` |  |  | sim |
| cooperativa_indicadores_ifdata_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| cooperativa_indicadores_ifdata_fonte_check | CHECK | `CHECK (fonte = ANY (ARRAY['bcb_ifdata'::text, 'bureau_coop'::text, 'bi_coop'::text, 'manual'::text]))` |  |  | sim |
| cooperativa_indicadores_ifdata_numero_associados_check | CHECK | `CHECK (numero_associados IS NULL OR numero_associados >= 0)` |  |  | sim |
| cooperativa_indicadores_ifdata_numero_pas_check | CHECK | `CHECK (numero_pas IS NULL OR numero_pas >= 0)` |  |  | sim |
| cooperativa_indicadores_ifdata_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| cooperativa_indicadores_ifdata_ranking_check | CHECK | `CHECK (ranking IS NULL OR ranking > 0)` |  |  | sim |
| cooperativa_indicadores_ifdata_revisao_check | CHECK | `CHECK (revisao >= 1 AND revisao <= 99)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| cooperativa_indicadores_ifdata_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX cooperativa_indicadores_ifdata_pkey ON public.cooperativa_indicadores_ifdata USING btree (id)` |
| idx_cooperativa_indicadores_company | btree | company_id, data_base | não | sim |  | `CREATE INDEX idx_cooperativa_indicadores_company ON public.cooperativa_indicadores_ifdata USING btree (company_id, data_base DESC)` |
| uq_cooperativa_indicadores_ifdata | btree | company_id, data_base, revisao | sim | sim |  | `CREATE UNIQUE INDEX uq_cooperativa_indicadores_ifdata ON public.cooperativa_indicadores_ifdata USING btree (company_id, data_base, revisao)` |


## Policies (RLS)

### `cooperativa_indicadores_insert`

| campo | valor |
|---|---|
| comando | INSERT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING |  |
| WITH CHECK | `((EXISTS ( SELECT 1    FROM companies co   WHERE ((co.id = cooperativa_indicadores_ifdata.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))) OR (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))` |

### `cooperativa_indicadores_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `true` |
| WITH CHECK |  |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_cooperativa_indicadores_append_only | BEFORE | DELETE OR UPDATE | ROW | enabled | public.fn_cooperativa_indicadores_append_only |


## Grants

| role | privilégios |
|---|---|
| authenticated | INSERT, SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
