# public.fila_revisao

> Fila genérica de casos duvidosos para a equipe aprovar ou recusar (dono, 25/12/2026). Aprovar NÃO aplica a proposta: só registra a decisão. Ninguém apaga linha.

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
| 2 | `tipo` | `text` | não |  |  | Fluxo do caso, em snake_case (ex.: lead_bitrix_vinculo, empresa_conversa_whaticket, pa_nome_padrao). |
| 3 | `chave_origem` | `text` | não |  |  | Identificador estável do caso na origem; único por tipo (a carga é idempotente). |
| 4 | `origem` | `text` | não |  |  |  |
| 5 | `payload` | `jsonb` | não | `'{}'::jsonb` |  | Objeto: titulo, motivo_revisao (código), motivo_texto, proposta {rótulo: valor}, prova {rótulo: valor}, referencias {company_id, contact_id, ...}. |
| 6 | `status` | `text` | não | `'pendente'::text` |  |  |
| 7 | `decidido_por` | `uuid` | sim |  |  |  |
| 8 | `decidido_em` | `timestamp with time zone` | sim |  |  |  |
| 9 | `motivo` | `text` | sim |  |  | Motivo da decisão (obrigatório na recusa, opcional na aprovação). |
| 10 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| fila_revisao_chave_tamanho | CHECK | `CHECK (length(btrim(chave_origem)) >= 1 AND length(btrim(chave_origem)) <= 300)` |  |  | sim |
| fila_revisao_decisao_coerente | CHECK | `CHECK (status = 'pendente'::text AND decidido_por IS NULL AND decidido_em IS NULL OR status <> 'pendente'::text AND decidido_por IS NOT NULL AND decidido_em IS NOT NULL)` |  |  | sim |
| fila_revisao_motivo_tamanho | CHECK | `CHECK (motivo IS NULL OR length(motivo) <= 1000)` |  |  | sim |
| fila_revisao_origem_tamanho | CHECK | `CHECK (length(btrim(origem)) >= 1 AND length(btrim(origem)) <= 120)` |  |  | sim |
| fila_revisao_payload_objeto | CHECK | `CHECK (jsonb_typeof(payload) = 'object'::text)` |  |  | sim |
| fila_revisao_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |
| fila_revisao_recusa_com_motivo | CHECK | `CHECK (status <> 'recusada'::text OR length(btrim(COALESCE(motivo, ''::text))) >= 3)` |  |  | sim |
| fila_revisao_status_valido | CHECK | `CHECK (status = ANY (ARRAY['pendente'::text, 'aprovada'::text, 'recusada'::text]))` |  |  | sim |
| fila_revisao_tipo_chave_unica | UNIQUE | `UNIQUE (tipo, chave_origem)` |  |  | sim |
| fila_revisao_tipo_formato | CHECK | `CHECK (tipo ~ '^[a-z][a-z0-9_]{2,62}$'::text)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| fila_revisao_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX fila_revisao_pkey ON public.fila_revisao USING btree (id)` |
| fila_revisao_tipo_chave_unica | btree | tipo, chave_origem | sim | sim |  | `CREATE UNIQUE INDEX fila_revisao_tipo_chave_unica ON public.fila_revisao USING btree (tipo, chave_origem)` |
| idx_fila_revisao_pendentes | btree | tipo, created_at | não | sim | `(status = 'pendente'::text)` | `CREATE INDEX idx_fila_revisao_pendentes ON public.fila_revisao USING btree (tipo, created_at) WHERE (status = 'pendente'::text)` |
| idx_fila_revisao_status_tipo | btree | status, tipo | não | sim |  | `CREATE INDEX idx_fila_revisao_status_tipo ON public.fila_revisao USING btree (status, tipo)` |


## Policies (RLS)

### `fila_revisao_leitura_por_papel`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `fn_pode_ver_reprovadas_ic()` |
| WITH CHECK |  |


## Triggers

| nome | timing | eventos | nível | status | função |
|---|---|---|---|---|---|
| trg_fila_revisao_aplicar_juncao | AFTER | UPDATE | ROW | enabled | public.fn_fila_revisao_aplicar_juncao |
| trg_fila_revisao_guarda_linha | BEFORE | DELETE OR UPDATE | ROW | enabled | public.fila_revisao_guarda |
| trg_fila_revisao_ligar_lead | AFTER | UPDATE | ROW | enabled | public.fn_fila_revisao_ligar_lead |
| trg_fila_revisao_sem_truncate | BEFORE | TRUNCATE | STATEMENT | enabled | public.fila_revisao_guarda |


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | INSERT, SELECT |
