# Architecture Decision Records (ADRs)

This directory contains Architecture Decision Records for the SINGU CRM system.

> **Revisão de conteúdo — 2026-12-22 (INFR-094):** cada decisão foi conferida contra o estado atual do repositório.
> Resultado: a **005** está **superada** (o provedor de IA agora é a DeepSeek) e as **006** e **007** foram **emendadas**
> (policy de Realtime com prefixo exato; allowlist de CORS no domínio Vercel). As demais seguem válidas. Detalhes
> na seção "Revisão 2026-12-22" no fim deste arquivo e dentro de cada ADR alterado.

## Index

| ADR | Title | Status | Date |
|-----|-------|--------|------|
| [001](001-feature-sliced-design.md) | Feature-Sliced Design Architecture | Accepted | 2026-04-11 |
| [002](002-external-database-proxy.md) | External Database Proxy via Edge Functions | Accepted | 2026-04-11 |
| [003](003-circuit-breaker-pattern.md) | Circuit Breaker for External Services | Accepted | 2026-04-11 |
| [004](004-auth-strategy.md) | Authentication & Authorization Strategy | Accepted | 2026-04-11 |
| [005](005-ai-gateway-integration.md) | AI via Lovable Gateway (no user API keys) | **Superseded** (2026-12-21 — provedor é DeepSeek) | 2026-04-11 |
| [006](006-realtime-scoped-policies.md) | Scoped Realtime Channel Policies | Accepted (emendada 2026-12-22) | 2026-04-11 |
| [007](007-scoped-cors.md) | CORS Scoped por Origem | Aceita (emendada 2026-12-22) | 2026-04-12 |
| [008](008-structured-logger.md) | Logger Estruturado com Supressão em Produção | Aceita | 2026-04-12 |
| [009](009-rate-limiting-strategy.md) | Rate Limiting em Múltiplas Camadas | Aceita | 2026-04-12 |
| [010](010-excellence-sustained-rodada-g.md) | Excelência Sustentada — 35/35 Melhorias (Rodadas A–G) | Aceita | 2026-04-12 |
| [010](010-zod-validation-strategy.md) | Validação com Zod em Dupla Camada | Aceita | 2026-04-12 |
| [011](011-rodada-h-accessibility-dx.md) | Rodada H: Acessibilidade WCAG AA, DX e Polimento Final | Aceito | — |
| [012](012-rodada-i-polimento-final.md) | Rodada I: Polimento Final & Hardening Profundo | Accepted | — |
| [013](013-connections-module-hardening.md) | Hardening do Módulo de Conexões (Rodada J) | Aceita | — |
| [014](014-connections-observability.md) | Connections Observability & Resilience | Accepted (v2.3.0) | 2026-04-20 |
| [015](015-connections-governance.md) | Connections Governance, HMAC e Quotas | Aceito (v2.4.0) | 2026-04-20 |
| [016](016-connections-federation-dx.md) | Federação, Schema Discovery & Developer Experience (Rodada M) | Aceito | — |
| [017](017-connections-ai-self-healing.md) | IA nas Conexões, Self-Healing & Detecção de Anomalias | Accepted | 2026-04-20 |
| [018](018-hardening-strict-mode-feature-flags-optimistic-locking.md) | Hardening — Strict Mode, Feature Flags e Optimistic Locking | Aceita | 2026-04-20 |
| [019](019-external-observability-alerting.md) | Observabilidade Externa e Alerting (Rodada 26/10) | Aceito | 2026-10-26 |
| [020](020-cors-publico-do-pixel-de-intencao.md) | CORS público no endpoint do pixel de intenção | Aceita | 2026-12-13 |
| [023](023-serializacao-de-relacoes-de-contato.md) | Serialização de relações e transferência de contato | Proposta (implementação não aplicada em produção) | — |
| [024](024-logo-de-cadastro-publico.md) | Logo de cadastro continua público; arte de produção vai para o Design | Aceita | 2026-12-27 |
| [ADR-020](ADR-020-zero-warning-ratchet.md) | Zero-Warning Ratchet em src | Aceito | 2026-07-22 |
| [ADR-021](ADR-021-onda-e-external-ratchet.md) | Ratchet Global Zero-Warning (fora de `src/`) | Aceito | 2026-07-22 |
| [ADR-022](ADR-022-backend-linter-baseline-ratchet.md) | Backend Linter Baseline Ratchet | Aceito | 2026-07-23 |

## Revisão 2026-12-22 (INFR-094)

- **001 — válida, diagrama incompleto.** O `src/` atual mantém a organização por domínio e tem também `app/`,
  `config/`, `contexts/`, `data/`, `domain/`, `store/` e `stores/` além das pastas listadas no ADR.
- **003 — válida.** `src/lib/circuitBreaker.ts` continua com `failureThreshold` e `resetTimeoutMs` (padrão de 30 s).
  A menção a Bitrix24 como serviço externo é histórica: o Bitrix24 está em descomissionamento.
- **005 — superada.** O provedor de IA passou a ser a DeepSeek (decisão do dono em 21/12/2026):
  `supabase/functions/_shared/fetch-utils.ts:109` define `AI_CHAT_URL = 'https://api.deepseek.com/chat/completions'`,
  o modelo padrão `deepseek-flash` está em `supabase/functions/_shared/fetch-utils.ts:102`, a chave é
  `DEEPSEEK_API_KEY` (`supabase/functions/_shared/fetch-utils.ts:127`) e `fetchAI` redireciona as chamadas antigas
  do gateway do Lovable para a DeepSeek (`supabase/functions/_shared/fetch-utils.ts:157`).
- **006 — emendada.** A policy de `realtime.messages` usa o prefixo exato `realtime.topic() LIKE ((auth.uid())::text || ':%')`
  em vez de `LIKE '%' || auth.uid()::text || '%'`
  (`supabase/migrations/20260412231633_d477ce73-5ec8-4e88-93b8-c79303f55956.sql`).
- **007 — emendada.** A allowlist `*.lovable.app` foi substituída pelo domínio canônico `https://singu-v2.vercel.app`,
  pelos previews Vercel do próprio projeto e por localhost (`supabase/functions/_shared/auth.ts:75` a `:84`);
  `*.lovable.app` é rejeitado pelos testes (`supabase/functions/_shared/auth_test.ts:323`).
- **Numeração:** existem dois arquivos `010-*` e dois registros `020` (`020-cors-publico-do-pixel-de-intencao.md` e
  `ADR-020-zero-warning-ratchet.md`). Os dois primeiros são anteriores à convenção `ADR-NNN` e foram mantidos como
  estão para não quebrar links externos.
