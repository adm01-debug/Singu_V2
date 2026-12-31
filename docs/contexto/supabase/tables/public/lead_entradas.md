# public.lead_entradas

> Lead que entrou pelo barramento (lead.captado): origem, fila do gestor, vendedor, prazo e triagem. Só o banco escreve.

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
| usada por views | public.vw_leads_full |


## Colunas

| # | coluna | tipo | nullable | default | identity/generated | comentário |
|---|---|---|---|---|---|---|
| 1 | `lead_id` | `uuid` | não |  |  |  |
| 2 | `origem_sistema` | `text` | não |  |  |  |
| 3 | `lead_captado_id` | `text` | não |  |  |  |
| 4 | `canal` | `text` | não |  |  |  |
| 5 | `captado_em` | `timestamp with time zone` | não |  |  |  |
| 6 | `evento_id` | `uuid` | sim |  |  |  |
| 7 | `cidade` | `text` | sim |  |  |  |
| 8 | `uf` | `text` | sim |  |  |  |
| 9 | `aceita_contato` | `boolean` | sim |  |  |  |
| 10 | `achado_por` | `text` | sim |  |  |  |
| 11 | `divergencias` | `text[]` | não | `'{}'::text[]` |  |  |
| 12 | `criterio` | `text` | sim |  |  |  |
| 13 | `vendedor_nome` | `text` | sim |  |  |  |
| 14 | `na_fila_desde` | `timestamp with time zone` | sim |  |  |  |
| 15 | `motivo_fila` | `text` | sim |  |  |  |
| 16 | `distribuido_em` | `timestamp with time zone` | sim |  |  |  |
| 17 | `distribuido_por` | `uuid` | sim |  |  |  |
| 18 | `prazo_em` | `timestamp with time zone` | sim |  |  |  |
| 19 | `prazo_estourado_em` | `timestamp with time zone` | sim |  |  |  |
| 20 | `ultima_acao_em` | `timestamp with time zone` | sim |  |  |  |
| 21 | `alerta_parado_em` | `timestamp with time zone` | sim |  |  |  |
| 22 | `triagem` | `text` | sim |  |  |  |
| 23 | `triado_em` | `timestamp with time zone` | sim |  |  |  |
| 24 | `triado_por` | `uuid` | sim |  |  |  |
| 25 | `publicado_em` | `timestamp with time zone` | sim |  |  |  |
| 26 | `created_at` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| lead_entradas_achado_valido | CHECK | `CHECK (achado_por = ANY (ARRAY['id'::text, 'email_e_telefone'::text, 'email'::text, 'telefone'::text]))` |  |  | sim |
| lead_entradas_canal_valido | CHECK | `CHECK (canal = ANY (ARRAY['whatsapp'::text, 'telefone'::text, 'email'::text, 'formulario'::text, 'rede_social'::text, 'indicacao'::text]))` |  |  | sim |
| lead_entradas_captado_unico | UNIQUE | `UNIQUE (origem_sistema, lead_captado_id)` |  |  | sim |
| lead_entradas_criterio_valido | CHECK | `CHECK (criterio = ANY (ARRAY['carteira'::text, 'contato'::text, 'gestor'::text]))` |  |  | sim |
| lead_entradas_fila_tem_motivo | CHECK | `CHECK ((na_fila_desde IS NULL) = (motivo_fila IS NULL))` |  |  | sim |
| lead_entradas_lead_id_fkey | FOREIGN KEY | `FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE RESTRICT` | RESTRICT | NO ACTION | sim |
| lead_entradas_motivo_valido | CHECK | `CHECK (motivo_fila = ANY (ARRAY['sem_vendedor'::text, 'vendedor_sem_acesso'::text, 'cadastro_repetido'::text, 'empresa_reprovada'::text, 'parado_15_dias'::text]))` |  |  | sim |
| lead_entradas_origem_valida | CHECK | `CHECK (origem_sistema = ANY (ARRAY['zapp'::text, 'hello'::text, 'site'::text, 'site_premium'::text, 'fuxico'::text, 'lux'::text]))` |  |  | sim |
| lead_entradas_pkey | PRIMARY KEY | `PRIMARY KEY (lead_id)` |  |  | sim |
| lead_entradas_triagem_valida | CHECK | `CHECK (triagem = ANY (ARRAY['cliente'::text, 'fornecedor'::text, 'sem_qualidade'::text]))` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| idx_lead_entradas_fila | btree | na_fila_desde | não | sim | `(na_fila_desde IS NOT NULL)` | `CREATE INDEX idx_lead_entradas_fila ON public.lead_entradas USING btree (na_fila_desde) WHERE (na_fila_desde IS NOT NULL)` |
| idx_lead_entradas_prazo | btree | prazo_em | não | sim | `((prazo_em IS NOT NULL) AND (prazo_estourado_em IS NULL))` | `CREATE INDEX idx_lead_entradas_prazo ON public.lead_entradas USING btree (prazo_em) WHERE ((prazo_em IS NOT NULL) AND (prazo_estourado_em IS NULL))` |
| lead_entradas_captado_unico | btree | origem_sistema, lead_captado_id | sim | sim |  | `CREATE UNIQUE INDEX lead_entradas_captado_unico ON public.lead_entradas USING btree (origem_sistema, lead_captado_id)` |
| lead_entradas_pkey | btree | lead_id | sim | sim |  | `CREATE UNIQUE INDEX lead_entradas_pkey ON public.lead_entradas USING btree (lead_id)` |


## Policies (RLS)

### `lead_entradas_leitura`

| campo | valor |
|---|---|
| comando | SELECT |
| tipo | PERMISSIVE |
| roles | authenticated |
| USING | `(EXISTS ( SELECT 1    FROM leads l   WHERE (l.id = lead_entradas.lead_id)))` |
| WITH CHECK |  |

### `lead_entradas_servico`

| campo | valor |
|---|---|
| comando | ALL |
| tipo | PERMISSIVE |
| roles | service_role |
| USING | `true` |
| WITH CHECK | `true` |


## Triggers

_nenhum_


## Grants

| role | privilégios |
|---|---|
| authenticated | SELECT |
| service_role | INSERT, SELECT, UPDATE |
