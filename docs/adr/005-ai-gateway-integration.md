# ADR 005: AI via Lovable Gateway (No User API Keys)

**Status:** Superseded (2026-12-21) — provedor de IA é DeepSeek  
**Date:** 2026-04-11  
**Context:** Multiple features need AI capabilities (DISC analysis, insight generation, writing assistant, social behavior analysis). Requiring users to provide their own API keys adds friction.

## Decision

Use the Lovable AI Gateway (`https://aigateway.lovable.dev`) for all AI features. This provides:

- Access to multiple models (Gemini, GPT) without user API keys
- Automatic key management and rotation
- Usage tracking and quota management

Edge functions call the gateway with the project's `LOVABLE_API_KEY` secret.

## Consequences

- **Positive:** Zero-config AI for users; consistent API interface; no key leakage risk.
- **Negative:** Depends on Lovable gateway availability; 402 errors when credits are exhausted.
- **Mitigation:** Graceful handling of 402 with user-friendly toasts and empty states; fallback messaging.

## Revisão 2026-12-22 (INFR-094)

Esta decisão foi **superada**. O provedor de IA passou a ser a DeepSeek (decisão do dono em 21/12/2026):
`supabase/functions/_shared/fetch-utils.ts:109` define `AI_CHAT_URL = 'https://api.deepseek.com/chat/completions'` e
`fetchAI` reescreve as chamadas antigas do gateway do Lovable para lá, com o modelo `deepseek-flash`
(`supabase/functions/_shared/fetch-utils.ts:102`) e a chave `DEEPSEEK_API_KEY`
(`supabase/functions/_shared/fetch-utils.ts:127`). As funções ainda chamam a URL do Lovable; o redirecionamento
acontece em `routeToAi` (`supabase/functions/_shared/fetch-utils.ts:157`).
