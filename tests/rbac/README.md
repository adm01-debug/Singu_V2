# Testes de RBAC (`bash tests/rbac/run.sh`)

Casos que precisam montar um banco do zero para provar um invariante de privilégio. Não entram no
`tests/rls/run.sh` porque aquele runner aplica tudo no banco do gate (produção) dentro de uma
transação revertida, e estes testes precisam de roles e de DDL que não cabem ali.

## Como cada caso é provado

O mesmo teste roda duas vezes: **sem** a correção (tem de reprovar) e **com** a correção (tem de
passar). Sem isso, um teste que só passa não prova nada.

Cada caso é um conjunto de arquivos com o mesmo prefixo:

| Arquivo | Papel |
|---|---|
| `<caso>.setup.sql` | fixture: roles `anon`/`authenticated`/`service_role` idempotentes, schema `auth` com `auth.uid()`, a role `persona` (NOLOGIN, membro de `authenticated`, usada pelo controle da RLS) e as linhas de teste |
| `<caso>.antes.sql` | a definição **antiga** (a que tem o defeito) — usada para provar que o teste reprova |
| `<caso>.policies.sql` | policies que dependem da função; aplicadas **depois** dela |
| `steps/*.sql` | as rodadas em si, uma por persona, cada uma num processo psql proprio |
| `<caso>.controle.sql` | confirma que a RLS esta valendo antes das rodadas |
| `<caso>.invariantes.sql` | privilegios e policies que a correcao tem de deixar |

`supabase/migrations/` entra no lugar de `<caso>.antes.sql` no modo "com a correção".

## Como a persona entra na leitura

As rodadas rodam como `authenticated`, que e o papel do PostgREST: e a role que a RLS valida em
producao. O uuid do usuario entra por `SET request.jwt.claim.sub` (o mesmo GUC do Supabase Auth) e a
role so e assumida com `SET LOCAL ROLE authenticated` **dentro** da transacao.

Dois detalhes aprendidos na marra e que o runner depende:

* `SET ROLE` **fora** da transacao faz o backend planejar a consulta como superusuario; o plano fica
  cacheado por (role, tabela) e a leitura seguinte ignora a RLS (falso verde reproduzido).
* role criada por `CREATE ROLE` depois de o backend ja ter assumido outra role le a tabela sem RLS.
  Por isso `authenticated`/`persona` vem do `setup.sql`, e nao de um `CREATE ROLE` solto.

Cada passo (`steps/[A-D]*.sql`) e um processo psql proprio: e o que garante backend novo, GUC zerado e
nenhum plano cacheado de outro passo.

## Passos

| Passo | Persona | Prova |
|---|---|---|
| `A_admin.sql` | admin (1111) | ve o proprio papel e `has_role(<uuid alheio>, ...)` devolve false |
| `B_simples.sql` | salesperson (2222) | ve so o proprio papel |
| `C_sem_papel.sql` | sem papel (4444) | nao ve nenhuma linha |
| `D_has_role_exposta.sql` | admin (1111) | `has_role` responde sobre o proprio chamador e nao sobre o alheio |

Sem a correcao, A e D reprovam (`alheio=t`: a versao DEFINER respondia sobre qualquer conta). Com a
correcao os quatro passam. A visao total do admin em `user_roles` continua valendo antes e depois -
ela e funcionalidade, e nao o que o teste mede.

## Casos

| Caso | Prova |
|---|---|
| `rbac_has_role_nao_expoe_papeis` | `has_role(uuid, app_role)` nao responde sobre outra conta (a versao DEFINER anterior respondia), `has_role_interno` e SECURITY DEFINER e executavel por `authenticated` (a condicao da policy roda com o privilegio de quem consulta) mas nao por `anon`, e `authenticated` mantem o EXECUTE da RPC. |

## Execucao

O runner usa um container `postgres:15` descartavel, ou `POSTGRESQL_URL` apontando para um banco
**vazio e descartavel**. Sem docker e sem a variavel, o caso e pulado com aviso.

```bash
bash tests/rbac/run.sh
```

Saida esperada: `ok  reprova sem a correcao: ...`, `ok  passa com a correcao (4 rodadas)` e
`RESUMO: todos os testes de RBAC passaram`, com codigo de saida 0.
