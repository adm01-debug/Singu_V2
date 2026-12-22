# SINGU CRM — Política de Segurança

> Documento de referência (revisado em 22/12/2026). Onde a seção indica "verificar", o número/estado pode mudar com o tempo — a fonte é o código/banco indicado, não este texto.

## 🔒 Visão Geral

O SINGU CRM aplica segurança em camadas: frontend na Vercel (`https://singu-v2.vercel.app`), Edge Functions e banco no Supabase canônico (`pgxfvjmuubtbowutlide`).

---

## 🛡️ Camadas de Proteção

### 1. Autenticação & Autorização
- **JWT não é universal.** As funções chamadas pelo app usam `withAuth()` (`supabase/functions/_shared/auth.ts`), que valida o token pelo `supabase.auth.getUser()`. Mas o gateway do Supabase não exige JWT para funções marcadas `verify_jwt = false` em `supabase/config.toml` (42 das 44 funções declaradas — webhooks, crons, MCP, links públicos). A autorização dessas funções é feita **dentro da própria função**:
  - **Cron** → `requireCronSecret()` / `requireCronSecretOrAuth()` (header `x-cron-secret` contra `CRON_SECRET`; o `OrAuth` ainda exige role de admin — `_shared/admin-guard.ts`).
  - **Webhooks** → `requireWebhookSecret()` (header próprio contra o secret da integração) ou validação de assinatura/idempotência própria.
  - **S2S / service role** → `withAuthOrServiceRole()`, aceitando o service role apenas em chamadas servidor-a-servidor.
  - **Links públicos** (`get-signature`, `deal-room-buyer-view`, `form-submit-handler` e afins) → validação própria dentro da função (token/assinatura do link ou payload assinado); cada função documenta seu contrato.
- **RBAC** com tabela `user_roles` e `has_role()` (SECURITY DEFINER — `supabase/migrations/20261204120000_rbac_has_role_nao_expoe_papeis.sql`).
- **CORS**: ver item 3.

### 2. Row Level Security (RLS)
- RLS habilitada nas tabelas de `public`; as políticas nascem nas migrations (`supabase/migrations/`) junto com a tabela/coluna.
- O padrão é escopo pelo dono do dado (`auth.uid() = user_id` / `created_by`); tabelas compartilhadas da equipe usam `has_role(...)` ou critérios equivalentes definidos na própria migration.
- Cobertura e aderência são medidas contra o banco real pelo job de CI (`scripts/migration/verify/rls-coverage.sql`, `.github/workflows/ci.yml`) — **não** por um número fixo. Para a contagem atual:
  ```sql
  SELECT count(*) FROM pg_policies WHERE schemaname = 'public';
  ```
  Exceção conhecida: RPCs `SECURITY DEFINER` não passam por RLS — valem a checagem de autorização interna (ex.: `has_role`) e o `SET search_path`.

### 3. CORS
- **Scoped CORS** — sem wildcard `*` (`_shared/auth.ts`, `scopedCorsHeaders`/`getOrigin`).
- Origens aceitas: `https://singu-v2.vercel.app`, `http://localhost:8080`, `http://localhost:3000` e previews do próprio projeto (`https://singu-v2-<slug>-promo-brindes-2027.vercel.app`). Os sufixos `*.lovable.app` / `*.lovableproject.com` foram removidos por liberarem apps de terceiros.
- Origem fora da lista recebe o domínio canônico no header e o navegador bloqueia a leitura.
- Header `Vary: Origin` para compatibilidade com CDN.

### 4. Cabeçalhos HTTP
Aplicados pela Vercel a partir de `vercel.json` (e a CSP também repetida em `index.html`):
- `Content-Security-Policy` (script-src, style-src, img-src, connect-src só Supabase canônico + ElevenLabs, `frame-ancestors 'none'`)
- `X-Frame-Options: DENY` em toda a aplicação; `/embed/*` é a única exceção (CSP própria com `frame-ancestors *`, para widgets incorporáveis)
- `X-Content-Type-Options: nosniff`
- `Referrer-Policy: strict-origin-when-cross-origin`
- `Permissions-Policy` (restringe câmera, microfone, geolocalização, pagamentos)

### 5. Proteção contra Ataques
- **Rate Limiting** — sliding window em Edge Functions críticas (`_shared/rate-limit.ts`)
- **Sanitização XSS** — DOMPurify (`src/lib/sanitize.ts`) para HTML de usuário
- **Validação de payload** — `zod` disponível no projeto; validações de entrada nas Edge Functions
- **Circuit Breaker** — proteção contra cascata de falhas externas
- **Guard de SQL no Ask CRM** — a IA só pode ler tabelas de uma allowlist (`supabase/functions/ask-crm/sql-guard.ts`); tabela fora do escopo é recusada (403)

### 6. Dados Sensíveis
- Secrets gerenciados exclusivamente em Supabase → Edge Functions → Secrets (nunca no repositório)
- `VITE_*` vai para o bundle do navegador e é **público** por definição — nunca colocar segredo ali
- Chaves de IA (DeepSeek) só no servidor: as edges chamam o provedor via `fetchAI` (`_shared/fetch-utils.ts`), que injeta a chave; o front nunca a vê

---

## 🔍 Auditoria e controles

| Controle | Como é garantido | Onde verificar |
|----------|------------------|----------------|
| RLS nas tabelas | Migrations + job de cobertura no CI | `scripts/migration/verify/rls-coverage.sql`; `pg_policies` |
| Autorização das Edge Functions | `withAuth`/guards por função; `verify_jwt` de `supabase/config.toml` | `supabase/functions/_shared/auth.ts`; conferência pós-deploy no workflow de deploy |
| CORS scoped | Allowlist fixa em `_shared/auth.ts` | `_shared/auth.ts` + `_shared/auth_test.ts` |
| Security headers | `vercel.json` (+ meta CSP em `index.html`) | `curl -I https://singu-v2.vercel.app` |
| Sanitização XSS | DOMPurify | `src/lib/sanitize.ts` |
| Rate limiting | `_shared/rate-limit.ts` | testes em `_shared/rate-limit_test.ts` |
| Audit log | Triggers nas migrations | `audit_log` |
| Dependências | `npm audit` | CI / execução local |
| Typecheck | `tsc --noEmit` | CI |

> "Status verde" nesta tabela significa que o controle existe no código/CI; a conferência em runtime é feita pelo job de CI correspondente e pelo `curl -I` acima — este documento não atesta um estado de execução.

---

## 📋 Responsible Disclosure

Se você encontrar uma vulnerabilidade de segurança, por favor:

1. **NÃO** abra uma issue pública
2. Envie a descrição pelo canal privado do dono do projeto (chat direto / e-mail da equipe), com:
   - Descrição detalhada da vulnerabilidade
   - Passos para reprodução
   - Impacto potencial
3. Aguarde confirmação antes de divulgar publicamente

---

## 🔄 Processo de Review

- Todo código passa por TypeScript strict check (`noEmit`)
- Testes automatizados de guardas e de Edge Functions no CI (`deno test` em `supabase/functions/**`)
- Scan de dependências via `npm audit`
- Revisão de RLS policies em cada migração
