# public.rodizio_teto_historico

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
| 1 | `id` | `bigint` | não | `nextval('rodizio_teto_historico_id_seq'::regclass)` |  |  |
| 2 | `chave` | `text` | não |  |  |  |
| 3 | `valor_anterior` | `text` | sim |  |  |  |
| 4 | `valor_novo` | `text` | não |  |  |  |
| 5 | `alterado_por` | `uuid` | sim |  |  |  |
| 6 | `alterado_por_nome` | `text` | sim |  |  |  |
| 7 | `alterado_em` | `timestamp with time zone` | não | `now()` |  |  |


## Constraints

| nome | tipo | definição | on delete | on update | validada |
|---|---|---|---|---|---|
| rodizio_teto_historico_pkey | PRIMARY KEY | `PRIMARY KEY (id)` |  |  | sim |


## Índices

| nome | método | colunas | único | válido | predicado | definição |
|---|---|---|---|---|---|---|
| rodizio_teto_historico_pkey | btree | id | sim | sim |  | `CREATE UNIQUE INDEX rodizio_teto_historico_pkey ON public.rodizio_teto_historico USING btree (id)` |


## Policies (RLS)

### `rodizio_teto_historico_read_authenticated`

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
| trg_rodizio_teto_historico_append_only | BEFORE | DELETE OR UPDATE | ROW | enabled | public.rodizio_teto_historico_so_acrescimo |


## Grants

| role | privilégios |
|---|---|
| authenticated | DELETE, INSERT, SELECT, UPDATE |
| service_role | DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE |
