# ADR-007: CORS Scoped por Origem

**Status:** Aceita (emendada 2026-12-22)  
**Data:** 2026-04-12  
**Decisores:** Equipe de Engenharia

## Contexto

Edge Functions precisam aceitar requisições cross-origin de múltiplos domínios (produção, preview). O uso de `Access-Control-Allow-Origin: *` é inseguro em endpoints autenticados.

## Decisão

Implementar CORS dinâmico que valida o header `Origin` contra uma allowlist de domínios `*.lovable.app`. Funções utilitárias (`scopedCorsHeaders`, `handleCorsAndMethod`, `jsonOk`, `jsonError`) resolvem automaticamente o origin correto.

## Consequências

- **Positivo:** Elimina wildcard CORS em produção; header `Vary: Origin` garante cache correto em CDNs
- **Positivo:** Backward-compatible — funções existentes continuam funcionando sem mudança
- **Negativo:** Requer manutenção da allowlist ao adicionar novos domínios

## Revisão 2026-12-22 (INFR-094)

A allowlist de domínios `*.lovable.app` descrita acima foi substituída. Hoje `scopedCorsHeaders` aceita o domínio
canônico de produção `https://singu-v2.vercel.app`, os previews Vercel do próprio projeto e localhost
(`supabase/functions/_shared/auth.ts:75` a `:84`); os sufixos `*.lovable.app` são rejeitados
(`supabase/functions/_shared/auth_test.ts:323`).
