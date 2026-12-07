# public.pix_accounts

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
| usada por views | public.vw_pix_accounts |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `id` | `uuid` | não | `gen_random_uuid()` |  |  |
| 2 | `company_id` | `uuid` | não |  |  |  |
| 3 | `pix_tipo` | `text` | não |  |  |  |
| 4 | `pix_chave` | `text` | não |  |  |  |
| 5 | `pix_favorecido` | `text` | sim |  |  |  |
| 6 | `is_active` | `boolean` | não | `true` |  |  |
| 7 | `created_by` | `uuid` | sim |  |  |  |
| 8 | `updated_by` | `uuid` | sim |  |  |  |
| 9 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |
| 10 | `updated_at` | `timestamp with time zone` | não | `now()` |  |  |
| 11 | `status` | `text` | não | `'cadastrada'::text` |  | cadastrada → em_validacao (gravação registrada pelo Compras) → validada (Financeiro, após 24 h); bloqueada é final. |
| 12 | `titular_documento` | `text` | sim |  |  |  |
| 13 | `liberada_em` | `timestamp with time zone` | sim |  |  | Cadastro + 24 h: antes disso a chave não pode ser validada (A10, C3). |
| 14 | `gravacao_url` | `text` | sim |  |  | Link da videochamada gravada (Google Meet ou vídeo do WhatsApp). Guardado para sempre. |
| 15 | `gravacao_arquivo` | `text` | sim |  |  | Caminho do arquivo no bucket privado fornecedor-gravacoes-pix (<company_id>/...). |
| 16 | `gravacao_plataforma` | `text` | sim |  |  |  |
| 17 | `gravacao_realizada_em` | `timestamp with time zone` | sim |  |  |  |
| 18 | `gravacao_registrada_por` | `uuid` | sim |  |  |  |
| 19 | `gravacao_registrada_em` | `timestamp with time zone` | sim |  |  |  |
| 20 | `validada_por` | `uuid` | sim |  |  |  |
| 21 | `validada_em` | `timestamp with time zone` | sim |  |  |  |
| 22 | `bloqueada_por` | `uuid` | sim |  |  |  |
| 23 | `bloqueada_em` | `timestamp with time zone` | sim |  |  |  |
| 24 | `motivo_bloqueio` | `text` | sim |  |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| chk_pix_chave_not_empty | CHECK | `CHECK (pix_chave <> ''::text)` |  |  | sim |
| chk_pix_favorecido_not_empty | CHECK | `CHECK (pix_favorecido IS NULL OR pix_favorecido <> ''::text)` |  |  | sim |
| pix_accounts_bloqueada_chk | CHECK | `CHECK (status <> 'bloqueada'::text OR NOT is_active AND bloqueada_em IS NOT NULL AND length(btrim(COALESCE(motivo_bloqueio, ''::text))) >= 5)` |  |  | sim |
| pix_accounts_company_id_fkey | FOREIGN KEY | `FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE` | CASCADE | NO ACTION | sim |
| pix_accounts_gravacao_chk | CHECK | `CHECK ((gravacao_url IS NULL OR gravacao_url ~ '^https://'::text) AND (gravacao_plataforma IS NULL OR (gravacao_plataforma = ANY (ARRAY['google_meet'::text, 'whatsapp_video'::text, 'outro'::text]))) AND ((status <> ALL (ARRAY['em_validacao'::text, 'validada'::text])) OR (gravacao_url IS NOT NULL OR gravacao_arquivo IS NOT NULL) AND gravacao_plataforma IS NOT NULL AND gravacao_realizada_em IS NOT NULL AND gravacao_registrada_por IS NOT NULL AND gravacao_registrada_em IS NOT NULL))` |  |  | sim |
| pix_accounts_pix_tipo_check | CHECK | `CHECK (pix_tipo = ANY (ARRAY['cnpj'::text, 'cpf'::text, 'email'::text, 'telefone'::text, 'aleatoria'::text]))` |  |  | sim |
| pix_accounts_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| pix_accounts_status_chk | CHECK | `CHECK (status = ANY (ARRAY['cadastrada'::text, 'em_validacao'::text, 'validada'::text, 'bloqueada'::text]))` |  |  | sim |
| pix_accounts_titular_cnpj_chk | CHECK | `CHECK (titular_documento IS NULL OR titular_documento ~ '^[0-9]{14}$'::text)` |  |  | sim |
| pix_accounts_validada_chk | CHECK | `CHECK (status <> 'validada'::text OR titular_documento IS NOT NULL AND liberada_em IS NOT NULL AND validada_por IS NOT NULL AND validada_em IS NOT NULL AND validada_em >= liberada_em AND validada_por IS DISTINCT FROM created_by AND validada_por IS DISTINCT FROM gravacao_registrada_por)` |  |  | sim |


## Referenciada por (FKs de outras tabelas)

| tabela | constraint | colunas | on delete |
|---|---|---|---|
| public.pix_accounts_historico | pix_accounts_historico_pix_account_id_fkey | pix_account_id | RESTRICT |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_pix_accounts_status | btree | company_id, status | não | sim |  | `CREATE INDEX idx_pix_accounts_status ON public.pix_accounts USING btree (company_id, status)` |
| idx_pix_company | btree | company_id | não | sim |  | `CREATE INDEX idx_pix_company ON public.pix_accounts USING btree (company_id)` |
| pix_accounts_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX pix_accounts_pkey ON public.pix_accounts USING btree (id)` |
| uq_pix_chave_ativa | btree | company_id, pix_chave | sim | sim | `(is_active = true)` | `CREATE UNIQUE INDEX uq_pix_chave_ativa ON public.pix_accounts USING btree (company_id, pix_chave) WHERE (is_active = true)` |


## Policies (RLS)

### `pix_accounts_leitura_papeis`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `( SELECT fn_chave_pix_tem_papel(ARRAY['admin'::text, 'compras'::text, 'financeiro'::text]) AS fn_chave_pix_tem_papel)` |
| WITH CHECK |  |

### `service_role_full_pix_accounts`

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
| pix_accounts_historico_e_eventos | AFTER | INSERT OR UPDATE | ROW | enabled | public.trg_pix_accounts_historico_e_eventos |
| pix_accounts_imutavel | BEFORE | DELETE OR UPDATE | ROW | enabled | public.trg_pix_accounts_imutavel |
| pix_accounts_set_updated_at | BEFORE | UPDATE | ROW | enabled | public.trg_pix_accounts_updated_at |


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
