# public.empresa_fusoes

> Junção de cadastros repetidos: quem ficou, quem foi arquivada, retrato das duas antes, o que mudou de lugar (tabela, coluna, chave, ids), os papéis que a junção abriu na que fica e o que não pôde mudar.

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
| 2 | `empresa_arquivada_id` | `uuid` | não |  |  |  |
| 3 | `empresa_fica_id` | `uuid` | não |  |  |  |
| 4 | `cnpj` | `text` | sim |  |  |  |
| 5 | `motivo` | `text` | não |  |  |  |
| 6 | `caso_revisao_id` | `uuid` | sim |  |  |  |
| 7 | `feita_por` | `uuid` | sim |  |  |  |
| 8 | `feita_em` | `timestamp with time zone` | não | `now()` |  |  |
| 9 | `retrato_arquivada` | `jsonb` | não |  |  |  |
| 10 | `retrato_fica` | `jsonb` | não |  |  |  |
| 11 | `campos_preenchidos` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 12 | `carteira` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 13 | `papeis_abertos` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 14 | `principais_desmarcados` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 15 | `movidos` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 16 | `nao_movidos` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 17 | `desfeita_em` | `timestamp with time zone` | sim |  |  |  |
| 18 | `desfeita_por` | `uuid` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| empresa_fusoes_diferentes | CHECK | `CHECK (empresa_arquivada_id <> empresa_fica_id)` |  |  | sim |
| empresa_fusoes_motivo | CHECK | `CHECK (length(btrim(motivo)) >= 3)` |  |  | sim |
| empresa_fusoes_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| empresa_fusoes_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX empresa_fusoes_pkey ON public.empresa_fusoes USING btree (id)` |
| idx_empresa_fusoes_caso | btree | caso_revisao_id | não | sim | `(caso_revisao_id IS NOT NULL)` | `CREATE INDEX idx_empresa_fusoes_caso ON public.empresa_fusoes USING btree (caso_revisao_id) WHERE (caso_revisao_id IS NOT NULL)` |
| idx_empresa_fusoes_fica | btree | empresa_fica_id | não | sim |  | `CREATE INDEX idx_empresa_fusoes_fica ON public.empresa_fusoes USING btree (empresa_fica_id)` |
| uq_empresa_fusoes_ativa | btree | empresa_arquivada_id | sim | sim | `(desfeita_em IS NULL)` | `CREATE UNIQUE INDEX uq_empresa_fusoes_ativa ON public.empresa_fusoes USING btree (empresa_arquivada_id) WHERE (desfeita_em IS NULL)` |


## Policies (RLS)

### `empresa_fusoes_leitura_por_papel`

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
