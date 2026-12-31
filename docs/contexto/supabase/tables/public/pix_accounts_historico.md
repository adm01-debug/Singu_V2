# public.pix_accounts_historico

> Histórico das chaves PIX de fornecedor (cadastro, gravação, validação, bloqueio). Só cresce: não se altera nem se apaga.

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
| 1 | `id` | `bigint` | não |  | a |  |
| 2 | `pix_account_id` | `uuid` | não |  |  |  |
| 3 | `company_id` | `uuid` | não |  |  |  |
| 4 | `acao` | `text` | não |  |  |  |
| 5 | `status_anterior` | `text` | sim |  |  |  |
| 6 | `status_novo` | `text` | não |  |  |  |
| 7 | `detalhes` | `jsonb` | não | `'{}'::jsonb` |  |  |
| 8 | `feito_por` | `uuid` | sim |  |  |  |
| 9 | `feito_em` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| pix_accounts_historico_acao_check | CHECK | `CHECK (acao = ANY (ARRAY['cadastrada'::text, 'gravacao_registrada'::text, 'validada'::text, 'bloqueada'::text]))` |  |  | sim |
| pix_accounts_historico_pix_account_id_fkey | FOREIGN KEY | `FOREIGN KEY (pix_account_id) REFERENCES pix_accounts(id) ON DELETE RESTRICT` | RESTRICT | NO ACTION | sim |
| pix_accounts_historico_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_pix_accounts_historico_company | btree | company_id, feito_em | não | sim |  | `CREATE INDEX idx_pix_accounts_historico_company ON public.pix_accounts_historico USING btree (company_id, feito_em DESC)` |
| pix_accounts_historico_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX pix_accounts_historico_pkey ON public.pix_accounts_historico USING btree (id)` |


## Policies (RLS)

### `pix_accounts_historico_leitura_papeis`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `( SELECT fn_chave_pix_tem_papel(ARRAY['admin'::text, 'compras'::text, 'financeiro'::text]) AS fn_chave_pix_tem_papel)` |
| WITH CHECK |  |

### `pix_accounts_historico_service_role`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | service_role |
| USING | `true` |
| WITH CHECK | `true` |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| pix_accounts_historico_somente_insere | BEFORE | DELETE OR UPDATE | ROW | enabled | public.trg_pix_accounts_historico_somente_insere |


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
