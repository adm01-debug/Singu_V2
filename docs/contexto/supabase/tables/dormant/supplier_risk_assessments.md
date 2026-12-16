# _dormant.supplier_risk_assessments

| propriedade | valor |
|---|---|
| tipo | table |
| owner | postgres |
| RLS habilitado | sim |
| RLS forçado (owner) | não |
| policies | 1 |
| realtime (publication) | não |
| replica identity | default |
| vem de extensão | não |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `supplier_id` | `uuid` | sim |  |  |  |
| 3 | `assessment_date` | `date` | não | `CURRENT_DATE` |  |  |
| 4 | `financial_risk` | `numeric(3,2)` | sim | `0.5` |  |  |
| 5 | `delivery_risk` | `numeric(3,2)` | sim | `0.5` |  |  |
| 6 | `quality_risk` | `numeric(3,2)` | sim | `0.5` |  |  |
| 7 | `overall_risk` | `numeric(3,2)` | sim | `0.5` |  |  |
| 8 | `risk_level` | `text` | sim | `'medium'::text` |  |  |
| 9 | `factors` | `jsonb` | sim | `'{}'::jsonb` |  |  |
| 10 | `recommendations` | `text` | sim |  |  |  |
| 11 | `assessed_by` | `uuid` | sim |  |  |  |
| 12 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| supplier_risk_assessments_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| supplier_risk_assessments_risk_level_check | CHECK | `CHECK (risk_level = ANY (ARRAY['low'::text, 'medium'::text, 'high'::text, 'critical'::text]))` |  |  | sim |
| supplier_risk_assessments_supplier_id_fkey | FOREIGN KEY | `FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| supplier_risk_assessments_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX supplier_risk_assessments_pkey ON _dormant.supplier_risk_assessments USING btree (id)` |


## Policies (RLS)

### `dormant_deny_all_supplier_risk_assessments`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | anon, authenticated |
| USING | `false` |
| WITH CHECK | `false` |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| anon | SELECT |
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
