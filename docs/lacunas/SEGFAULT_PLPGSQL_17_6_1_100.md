# Segfault do backend em funcao `RETURNS TABLE`/`SETOF` negada (imagem 17.6.1.100)

**Status:** causa raiz fechada em 2026-12-29. **Nao afetava producao.** O defeito esta apenas
na imagem usada pelo banco descartavel do CI, que ja foi alinhada a de producao.

## Sintoma

A matriz RLS (`tests/rls/run.sh`) abortava o run inteiro com:

```
LOG:  server process (PID ...) was terminated by signal 11: Segmentation fault
DETAIL:  Failed process was running: DO $denied$ ... PERFORM public.claim_validation_batch(1, 3);
LOG:  terminating any other active server processes
```

O teste `tests/rls/atomic_queue_claims_contract.sql` espera `insufficient_privilege` ao chamar
`claim_validation_batch`/`claim_regen_batch` como `authenticated`. Em vez do erro, o backend caia.

## Minimo reproduzivel

```sql
CREATE ROLE authenticated NOLOGIN;
CREATE FUNCTION public.z() RETURNS TABLE(id int) LANGUAGE plpgsql
  AS $b$ BEGIN RETURN QUERY SELECT 1; END $b$;
REVOKE EXECUTE ON FUNCTION public.z() FROM PUBLIC, authenticated;

BEGIN; SET LOCAL ROLE authenticated; SELECT count(*) FROM public.z(); ROLLBACK;
-- esperado: ERROR 42501 permission denied for function z
-- 17.6.1.100: server process was terminated by signal 11
```

## O que foi descartado por medicao

Nenhuma destas variaveis muda o resultado — o crash e da imagem, nao do schema:

| Variavel testada | Resultado |
| --- | --- |
| corpo da funcao (minimo x corpo real de `claim_validation_batch`) | cai igual |
| `LANGUAGE sql` x `plpgsql` | ambos caem |
| `SECURITY DEFINER` x `INVOKER` | cai igual |
| `SET search_path` vazio x normal | cai igual |
| dono da funcao (`supabase_admin`, superuser, role comum) | cai igual |
| `RETURNS SETOF <tabela>` x `RETURNS TABLE(...)` | ambos caem |
| argumento `public.companies` (composto de tabela) x primitivo | irrelevante |
| `search_path` do role, grants de schema/tabela, membresia de role | sem efeito |
| `SET LOCAL ROLE` x `set_config('role', ...)` | cai igual |
| `plpgsql_check` instalada x ausente | cai igual |
| funcao escalar negada (sem `SETOF`) | **erro limpo** |

## Medicao das tres imagens no caso de conjunto

Mesmo script, container limpo, --network none:

| imagem | funcao escalar negada | RETURNS TABLE negada |
| --- | --- | --- |
| 17.6.1.100 | erro limpo | **conexao cai (segfault)** |
| 17.6.1.159 | erro limpo | permission denied for function |
| 17.12.0.012 | erro limpo | permission denied for function |

A 17.6.1.159 e a mesma imagem que producao roda, por isso e a escolhida para o
banco descartavel: mantem o gate julgando o mesmo binario da producao.

## Prova de que producao nao tem o defeito

Mesma chamada pelo PostgREST de producao com a chave publica (role `anon`):

```
POST /rest/v1/rpc/claim_validation_batch  -> 401 {"code":"42501","message":"permission denied for function claim_validation_batch"}
POST /rest/v1/rpc/rate_limit_hit          -> 401 {"code":"42501","message":"permission denied for function rate_limit_hit"}
POST /rest/v1/rpc/search_by_phone         -> 401 {"code":"42501","message":"permission denied for function search_by_phone"}
```

`pg_postmaster_start_time()` de producao nao muda depois dessas chamadas, ou seja, nenhum
backend reiniciou.

Mesmo cenario na imagem `supabase/postgres:17.6.1.159` (a mesma da producao):

```
ERROR:  permission denied for function zzr
```

Mesmo cenario na imagem `supabase/postgres:17.6.1.100`:

```
server process (PID ...) was terminated by signal 11: Segmentation fault
```

## Correcao

`scripts/ci/banco-descartavel.sh` e `scripts/migration/dr/replay-from-empty.sh` passam a usar
`supabase/postgres:17.6.1.159`, a imagem do banco de producao. Mantem-se o override por
`IMAGEM_DESCARTAVEL` para rodar contra outra versao de proposito.

## Nota operacional

Funcoes com `EXECUTE` revogado de `authenticated` continuam sendo **esperadas** para RPCs de
infraestrutura (fila de validacao, DLQ, rate limit). Elas sao chamadas por `service_role` nas
edge functions e o teste de contrato exige que `authenticated` receba `permission denied`.
Nao conceda `EXECUTE` a `authenticated` nessas funcoes para "evitar o crash": o crash era da
imagem, nao da permissao.