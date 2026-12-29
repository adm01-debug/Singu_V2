# ADR 002: External Database Proxy via Edge Functions

**Status:** Accepted  
**Date:** 2026-04-11  
**Context:** The system needs to read/write data from an external Supabase database (legacy CRM data with 220+ tables). Direct browser-to-external-DB connections would expose service-role keys to the client.

## Decision

Create a single Edge Function (`external-data`) that acts as an authenticated proxy:

1. Client authenticates via JWT to the local Supabase
2. Edge function validates JWT, then uses service-role key to query external DB
3. Allowlist of tables prevents arbitrary table access
4. Pagination, search, and filters are handled server-side

## Consequences

- **Positive:** Service-role key never leaves the server; table allowlist enforces access control; centralized query logging.
- **Negative:** Adds latency (~50-100ms) per request; single point of failure for external data.
- **Mitigation:** Circuit breaker pattern (ADR 003), retry with backoff, 15s statement timeout.

## Emenda 2026-12-26 — exceções ao proxy

O `external-data` **não** é o único acesso ao banco externo. As funções abaixo criam cliente próprio com
`EXTERNAL_SUPABASE_SERVICE_ROLE_KEY`, **sem** a allowlist de tabelas, os filtros e a telemetria do proxy
(e sem RLS, por ser service_role). Esta emenda registra o que existe no código; não é uma revisão de segurança.

| Arquivo (em `supabase/functions/`) | O que lê no banco externo |
|---|---|
| `enrich-contacts/index.ts` | `contacts` por telefone, **sem filtro de `user_id`** na consulta externa |
| `evolution-webhook/helpers.ts` | `contacts` por telefone, filtrado por `user_id` |
| `territory-optimization/index.ts` | RPCs `get_territories` e `get_territory_performance` |
| `health/index.ts` | `companies` (teste de conexão) |
| `health-aggregate/index.ts` | `companies` (teste de conexão) e `email_logs` (data do último e-mail) |
| `system-health/index.ts` | `companies` (teste de conexão) e `email_logs` (data do último e-mail) |

`scripts/check-edge-imports.mjs` (roda no CI) falha se a chave aparecer, ou se o cliente de
`external-data/database.ts` for importado, em código de edge function fora de `external-data/` e desta lista. Arquivo novo na lista exige emendar este ADR na mesma PR.
