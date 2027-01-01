# public.lead_vinculo_revisao

> O que cada caso de lead da fila de revisão gravou: campo, valor de antes e de depois, quem e quando; ou "nenhum destes", com o motivo. Só o banco escreve.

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
| 2 | `caso_id` | `uuid` | não |  |  |  |
| 3 | `acao` | `text` | não |  |  |  |
| 4 | `lead_id` | `uuid` | sim |  |  |  |
| 5 | `campo` | `text` | sim |  |  |  |
| 6 | `valor_anterior` | `uuid` | sim |  |  |  |
| 7 | `valor_novo` | `uuid` | sim |  |  |  |
| 8 | `contato_criado` | `boolean` | não | `false` |  |  |
| 9 | `como_nasceu` | `jsonb` | sim |  |  |  |
| 10 | `motivo` | `text` | sim |  |  |  |
| 11 | `feito_por` | `uuid` | sim |  |  |  |
| 12 | `feito_em` | `timestamp with time zone` | não | `now()` |  |  |
| 13 | `desfeito_em` | `timestamp with time zone` | sim |  |  |  |
| 14 | `desfeito_por` | `uuid` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| lead_vinculo_revisao_acao | CHECK | `CHECK (acao = ANY (ARRAY['ligou'::text, 'nenhum'::text]))` |  |  | sim |
| lead_vinculo_revisao_campo | CHECK | `CHECK (campo = ANY (ARRAY['contact_id'::text, 'company_id'::text]))` |  |  | sim |
| lead_vinculo_revisao_coerente | CHECK | `CHECK (acao = 'ligou'::text AND lead_id IS NOT NULL AND campo IS NOT NULL AND valor_novo IS NOT NULL OR acao = 'nenhum'::text AND valor_novo IS NULL AND length(btrim(COALESCE(motivo, ''::text))) >= 3)` |  |  | sim |
| lead_vinculo_revisao_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_lead_vinculo_revisao_caso | btree | caso_id, feito_em | não | sim |  | `CREATE INDEX idx_lead_vinculo_revisao_caso ON public.lead_vinculo_revisao USING btree (caso_id, feito_em DESC)` |
| lead_vinculo_revisao_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX lead_vinculo_revisao_pkey ON public.lead_vinculo_revisao USING btree (id)` |
| uq_lead_vinculo_revisao_ativo | btree | caso_id | sim | sim | `((acao = 'ligou'::text) AND (desfeito_em IS NULL))` | `CREATE UNIQUE INDEX uq_lead_vinculo_revisao_ativo ON public.lead_vinculo_revisao USING btree (caso_id) WHERE ((acao = 'ligou'::text) AND (desfeito_em IS NULL))` |


## Policies (RLS)

### `lead_vinculo_revisao_leitura`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `( SELECT fn_pode_ver_reprovadas_ic() AS fn_pode_ver_reprovadas_ic)` |
| WITH CHECK |  |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | SELECT |
