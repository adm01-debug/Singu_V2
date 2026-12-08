# public.company_regime_tributario

> Regime tributario da empresa por ANO-BASE (MEI, Simples Nacional, Lucro Presumido, Lucro Real, Lucro Arbitrado, Imune/Isenta), com a fonte do dado. Uma linha por empresa e ano-base.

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
| usada por views | public.vw_company_regime_atual |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `company_id` | `uuid` | não |  |  |  |
| 3 | `ano_base` | `integer` | não |  |  | Exercicio a que o regime se refere. O regime de um ano nao vale para o outro. |
| 4 | `regime` | `text` | não |  |  |  |
| 5 | `opcao_simples` | `boolean` | sim |  |  | Opcao pelo Simples Nacional no ano-base (fonte: Receita/CNPJa). |
| 6 | `opcao_mei` | `boolean` | sim |  |  | Opcao pelo MEI no ano-base (fonte: Receita/CNPJa). |
| 7 | `fonte` | `text` | não | `'manual'::text` |  |  |
| 8 | `fonte_url` | `text` | sim |  |  |  |
| 9 | `coletado_em` | `timestamp with time zone` | não | `now()` |  |  |
| 10 | `observacoes` | `text` | sim |  |  |  |
| 11 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 12 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| company_regime_tributario_ano_base_check | CHECK | `CHECK (ano_base >= 2000 AND ano_base <= 2100)` |  |  | sim |
| company_regime_tributario_ano_unico | UNIQUE | `UNIQUE (company_id, ano_base)` |  |  | sim |
| company_regime_tributario_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| company_regime_tributario_fonte_check | CHECK | `CHECK (fonte = ANY (ARRAY['receita_simples'::text, 'receita_regime'::text, 'cnpja'::text, 'bigquery'::text, 'manual'::text, 'outro'::text]))` |  |  | sim |
| company_regime_tributario_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| company_regime_tributario_regime_check | CHECK | `CHECK (regime = ANY (ARRAY['mei'::text, 'simples_nacional'::text, 'lucro_presumido'::text, 'lucro_real'::text, 'lucro_arbitrado'::text, 'imune_isenta'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| company_regime_tributario_ano_unico | btree | company_id, ano_base | sim | sim |  | `CREATE UNIQUE INDEX company_regime_tributario_ano_unico ON public.company_regime_tributario USING btree (company_id, ano_base)` |
| company_regime_tributario_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX company_regime_tributario_pkey ON public.company_regime_tributario USING btree (id)` |
| idx_company_regime_tributario_company | btree | company_id, ano_base | não | sim |  | `CREATE INDEX idx_company_regime_tributario_company ON public.company_regime_tributario USING btree (company_id, ano_base DESC)` |
| idx_company_regime_tributario_regime | btree | regime, ano_base | não | sim |  | `CREATE INDEX idx_company_regime_tributario_regime ON public.company_regime_tributario USING btree (regime, ano_base DESC)` |


## Policies (RLS)

### `company_regime_tributario_admin_all`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))` |
| WITH CHECK | `(has_role(( SELECT auth.uid() AS uid), 'admin'::app_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))` |

### `company_regime_tributario_gestor_select`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `has_role(( SELECT auth.uid() AS uid), 'manager'::app_role)` |
| WITH CHECK |  |

### `company_regime_tributario_owner_all`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `((EXISTS ( SELECT 1    FROM companies co   WHERE ((co.id = company_regime_tributario.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT (EXISTS ( SELECT 1    FROM companies co2   WHERE ((co2.id = company_regime_tributario.company_id) AND fn_empresa_reprovada_ic(co2.id)))))))` |
| WITH CHECK | `((EXISTS ( SELECT 1    FROM companies co   WHERE ((co.id = company_regime_tributario.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))) AND (fn_pode_ver_reprovadas_ic() OR (NOT (EXISTS ( SELECT 1    FROM companies co2   WHERE ((co2.id = company_regime_tributario.company_id) AND fn_empresa_reprovada_ic(co2.id)))))))` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_company_regime_tributario_sync | AFTER | INSERT OR DELETE OR UPDATE | ROW | enabled | public.fn_company_regime_tributario_sync |
| trg_company_regime_tributario_updated_at | BEFORE | UPDATE | ROW | enabled | public.set_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
