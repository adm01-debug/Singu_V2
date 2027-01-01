# public.contato_fusoes

> Junção de cadastro pendente: quem ficou, quem foi arquivado, o que mudou de lugar (tabela, coluna, chave, ids), o que não pôde mudar, como estavam os leads e o que se decidiu sobre o pedido de saída. Só o banco escreve.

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
| 2 | `contato_arquivado_id` | `uuid` | não |  |  |  |
| 3 | `contato_fica_id` | `uuid` | não |  |  |  |
| 4 | `nome_arquivado` | `text` | sim |  |  |  |
| 5 | `nome_fica` | `text` | sim |  |  |  |
| 6 | `motivo` | `text` | não |  |  |  |
| 7 | `feita_por` | `uuid` | sim |  |  |  |
| 8 | `feita_em` | `timestamp with time zone` | não | `now()` |  |  |
| 9 | `movidos` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 10 | `nao_movidos` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 11 | `principais_desmarcados` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 12 | `tarefas_fechadas` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 13 | `leads_antes` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 14 | `saida_vale` | `boolean` | sim |  |  |  |
| 15 | `saida_motivo` | `text` | sim |  |  |  |
| 16 | `saida_antes` | `jsonb` | não | `'[]'::jsonb` |  |  |
| 17 | `desfeita_em` | `timestamp with time zone` | sim |  |  |  |
| 18 | `desfeita_por` | `uuid` | sim |  |  |  |
| 19 | `empresa_do_certo` | `uuid` | sim |  |  | Empresa do cadastro certo na hora da junção. Preenchida pelo banco. |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| contato_fusoes_diferentes | CHECK | `CHECK (contato_arquivado_id <> contato_fica_id)` |  |  | sim |
| contato_fusoes_motivo | CHECK | `CHECK (length(btrim(motivo)) >= 3)` |  |  | sim |
| contato_fusoes_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| contato_fusoes_saida_negada_com_motivo | CHECK | `CHECK (saida_vale IS NOT FALSE OR length(btrim(COALESCE(saida_motivo, ''::text))) >= 3)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| contato_fusoes_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX contato_fusoes_pkey ON public.contato_fusoes USING btree (id)` |
| idx_contato_fusoes_recentes | btree | feita_em | não | sim |  | `CREATE INDEX idx_contato_fusoes_recentes ON public.contato_fusoes USING btree (feita_em DESC)` |
| uq_contato_fusoes_ativa | btree | contato_arquivado_id | sim | sim | `(desfeita_em IS NULL)` | `CREATE UNIQUE INDEX uq_contato_fusoes_ativa ON public.contato_fusoes USING btree (contato_arquivado_id) WHERE (desfeita_em IS NULL)` |


## Policies (RLS)

### `contato_fusoes_leitura`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `( SELECT fn_leads_cuida_da_fila() AS fn_leads_cuida_da_fila)` |
| WITH CHECK |  |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_contato_fusao_empresa | BEFORE | INSERT | ROW | enabled | public.fn_contato_fusao_empresa |
| trg_contato_fusao_empresa_volta | BEFORE | UPDATE | ROW | enabled | public.fn_contato_fusao_empresa |


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | SELECT |
