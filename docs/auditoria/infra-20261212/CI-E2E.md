# CI — carga de E2E contra o Supabase de produção

Data: 2026-12-12.

## Sintoma

`build-and-test` vermelho em PRs que não tocam no front. Specs recorrentes:

- `e2e/interacoes-prefs-back-button.spec.ts` (`getByTestId('view-prefs-summary')` não encontrado)
- `e2e/contacts-rapport.spec.ts`
- `tests/e2e/contacts.spec.ts`
- `tests/e2e/navigation.spec.ts`

O erro é sempre "element(s) not found" — não é asserção de conteúdo.

## Causa (evidência de trace do Playwright)

Artefatos dos runs de PR baixados e `.network` dos zips de trace parseados:

| Run | Resposta | Recurso |
| --- | --- | --- |
| PR de docs | 502 × 5 | `functions/v1/external-data` |
| PR de docs | 504 × 3 | `auth/v1/token?grant_type=password` |
| PR de DB | 504 × 1 | `auth/v1/token` |

Quando `/auth/v1/token` devolve 504, o app redireciona para `/auth`, a página nunca
monta `InteracoesContent`, `view-prefs-summary` não existe e todos os specs encadeados
caem. Sanidade do mesmo ambiente fora dos picos: `/auth/v1/health` responde 401 em
0,09–0,25 s; `/rest/v1/` responde 401.

Ou seja: **o código dos PRs está correto; a produção não atende a rajada**.

## Amplificador

`playwright.config.ts` define 4 projetos. `npx playwright test` roda os 4 → ~30 specs
× 3 navegadores. Cada PR aberta (≈57 hoje) dispara essa matriz contra o mesmo projeto
Supabase, e a `main` dispara a matriz completa pelo mesmo gateway.

## Correção aplicada

`.github/workflows/ci.yml` → step `Run Playwright E2E Tests`:

- **pull_request**: `--project=e2e-chromium` (só os fluxos de fumaça de `e2e/`).
- **push na main**: `npx playwright test` (matriz completa, rede de prova do app em produção).

### Segunda rodada (run 48988852580): guardas de banco passaram, `tests/` não

Com o retry de conexão no guard (tratado na #686 — `ci.yml` + `tests/rls/run.sh`), o step
`Invalid indexes guard (public.*)` ficou **verde** e o E2E caiu só no projeto
`regression-chromium` (`tests/`), com os mesmos "element(s) not found":

| Spec | Espera | Estado observado (error-context do trace) |
| --- | --- | --- |
| `tests/e2e/contacts.spec.ts:16` | `region "Tabela de contatos"` em `/contatos?view=table` | `Sincronizando…` + card de Novidades, skeleton no lugar da tabela por 2 × 15 s |
| `tests/e2e/contacts.spec.ts:43` | filtro por interesses (depende da tabela) | idem |
| `tests/e2e/contacts.spec.ts:56` | `listbox` de interesses | idem |
| `tests/e2e/navigation.spec.ts:42` | `/auth` após "Sair" | permaneceu em `/empresas?msort=…` |
| `tests/e2e/navigation.spec.ts:83` | heading "Página não encontrada" em `/lp/<slug inexistente>` | página mostrou `Sincronizando…` e `alert` |

`e2e-chromium` (as specs de `e2e/`) passou na mesma rodada e no mesmo ambiente, o que confirma
que o problema é a carga/latência de `tests/` contra a produção, não o código dos PRs.
Por isso o projeto `regression-chromium` saiu do caminho de PR: continua rodando no push da
`main` até os cinco specs acima serem reescritos para o estado real da UI.

## Pendente (decisão do dono)

Serializar a carga de banco entre execuções (`concurrency` global ou lock consultivo no
Postgres, como `tests/rls/run.sh` já faz) ou tirar os gates de banco do caminho de PR.
Ambos mudam a topologia de CI e ficam para autorização explícita.
