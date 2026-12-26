# Fase 0 — Inventário (medido em 25/12/2026)

Tudo aqui foi medido, não copiado de documento. A coluna "Fonte" diz de onde veio o número.

## 1. Repositório e branches

| Item | Valor | Fonte |
|---|---|---|
| Repositório | `adm01-debug/Singu_V2`, privado, branch padrão `main` | API do GitHub, 25/12 03h46 |
| Commit lido | `95ff461` (24/12 13h51); `main` em `a0d432e` (25/12 03h40) ao fechar | `git log` |
| Branches | 74 | API (GraphQL `refs`) |
| PRs abertas | 25 (eram 27 às 02h57) | API |
| Tags e releases | só tags de arquivo de branches (`arquivo/...`); 0 releases; versão `0.0.0` em `package.json:4` | API |
| Proteção da `main` | check obrigatório `build-and-test` (sem exigir branch atualizada); vale para administradores; 0 aprovações exigidas; sem commit assinado; sem histórico linear; force-push e exclusão bloqueados; 0 rulesets | API |
| Alertas | Dependabot: 4 abertos (3 médios, 1 baixo, todos em dependência de desenvolvimento ou transitiva). Secret scanning: desligado (a API responde 404). Code scanning: não habilitado (a API responde 403) | API |
| Secrets do Actions | 19 nomes: credenciais do banco (`PGHOST`, `PGUSER`, `PGPASSWORD`, `PGDATABASE`), usuários de teste (`E2E_PADRAO_*`, `TEST_USER_*`, `RLS_USER_A`, `RLS_USER_B`, `RLS_USER_ADMIN`), `SUPABASE_ACCESS_TOKEN`, `GH_AUTOMATION_TOKEN`, `RESEND_API_KEY`, chaves de mapa e as `VITE_SUPABASE_*` | API (só nomes) |
| Environments do GitHub | 3 (`copilot`, `Preview`, `Production`), nenhum com regra de proteção | API |

## 2. Tamanho do código

| Pasta | Arquivos | Linhas | Observação |
|---|---:|---:|---|
| `src` | 2.490 | 427.263 | components 1.246, hooks 698, pages 214, lib 161, data 77, types 34, domain 15 |
| `supabase/functions` | 277 | 44.542 | 122 funções mais a pasta `_shared` |
| `supabase/migrations` | 1.340 | 217.556 | 1.338 versões distintas (1 versão repetida em 3 arquivos) |
| `scripts` | 568 | 75.690 | CI, inventário, migração, documentação |
| `tests` | 124 | n/d | RLS, RBAC, integração, carga, DR |
| `e2e` | 9 | n/d | Playwright |
| `docs` | 216 | n/d | 306 arquivos `.md` no repositório inteiro |
| **Total rastreado** | **5.218** | | `git ls-files` |

Fonte: `git ls-files` e `wc -l` no commit lido.

## 3. Stack

| Camada | Tecnologia |
|---|---|
| Front | Vite 6.4.6, React 18.3, TypeScript 5.9 (`strict: true`), Tailwind 3, shadcn/ui, TanStack Query 5, Zod 4, Zustand 5, react-router 7, PWA |
| Back | Supabase: Postgres 17.6, Auth, Storage, Realtime, 122 Edge Functions em Deno |
| Hospedagem do front | Vercel (time "Promo Brindes 2027", plano Pro), Node 24.x, deploy automático a cada merge na `main` |
| IA | DeepSeek (via gateway interno com orçamento) |
| E-mail | Resend |
| CI | GitHub Actions (14 workflows), Dependabot |
| Testes | Vitest, Playwright, `deno test`, fixtures SQL de RLS |

## 4. Banco de produção

| Item | Valor |
|---|---|
| Tamanho | 4.053 MB em 17 schemas |
| Tabelas em `public` | 470 (469 comuns e 1 particionada); todas com chave primária |
| Outros schemas com dado | `_dormant` 186 tabelas; `zapp_history` 18 tabelas e 53 views; `ops_backup` 1 tabela |
| Views em `public` | 142 (140 com `security_invoker`; as 2 sem: `evento_fila_saude` e `vw_supplier_ranking`) |
| Funções em `public` | 1.541 (208 `SECURITY DEFINER`, nenhuma sem `search_path`) |
| Gatilhos em `public` | 492, mais 6 gatilhos de evento |
| Policies de RLS | 1.684 (SELECT 521, ALL 328, INSERT 319, UPDATE 265, DELETE 251) |
| Constraints | 470 PK, 459 FK (todas validadas), 567 CHECK, 148 UNIQUE |
| Índices | 1.410 (486 MB); 792 nunca usados desde o início das estatísticas (76 MB); 20 grupos duplicados |
| Jobs agendados (`pg_cron`) | 62, sendo 57 ativos |
| Extensões relevantes | `pg_cron`, `pg_net`, `pg_stat_statements`, `pgaudit`, `auto_explain`, `pg_trgm`, `pgcrypto`, `vector`, `supabase_vault`, `plpgsql_check` |
| Buckets de Storage | 10 (3 públicos: `contact-avatars`, `company-logos`, `logos`) |
| Ledger de migrations | 1.343 linhas (de `20260109144944` a `20261223184000`) contra 1.340 arquivos no repositório |

Fonte: catálogo do Postgres (`pg_class`, `pg_policies`, `pg_proc`, `pg_trigger`, `pg_constraint`,
`pg_stat_user_indexes`, `cron.job`, `supabase_migrations.schema_migrations`).

### Volume de dado (calibra as notas)

| Tabela | Linhas | Observação |
|---|---:|---|
| `companies` | 59.842 | 51.698 com CNPJ; 433 CNPJs repetidos entre ativas (870 linhas), 505 contando excluídas (1.014 linhas) |
| `customers` | 48.623 | 13.501 sem vendedor |
| `contacts` | 25.180 | |
| `whatsapp_messages` | 82.182 | |
| `interactions` | 66.869 | |
| `audit_log` | cerca de 402.700 | 2.632 MB, 65% do banco |
| `deals` | 3 | o funil de negócios praticamente não é usado em produção |
| `customer_purchases`, `purchase_history` | 0 | |

Usuários: 18 contas, 7 com acesso nos últimos 30 dias, todas confirmadas, 1 com segundo fator
verificado. Papéis: 2 administradores e 11 vendedores.

## 5. Endpoints e rotas

| Tipo | Quantidade | Detalhe |
|---|---:|---|
| Rotas do front | 162 | 11 públicas, 109 que exigem login, 39 de administrador (contagem estática em `src/app/AppRoutes.tsx`) |
| Edge Functions | 122 | 46 com `verify_jwt = false` em `supabase/config.toml:1` (autenticação feita no código); 76 com JWT exigido na borda |
| Funções SQL expostas | 87 `SECURITY DEFINER` executáveis por usuário logado; 36 funções executáveis sem login (12 delas `SECURITY DEFINER`, todas de página pública por token) | `pg_proc` e privilégios |
| Tabelas com acesso sem login | 2 (`landing_pages` leitura, `landing_page_submissions` inserção) | `information_schema.role_table_grants` |

## 6. Workflows e automações

- **GitHub Actions (14):** `ci`, `contexto`, `deploy-edge-functions`, `restore-drill`,
  `rls-exposure-guard`, `dependency-review`, `docs-ci`, `estado-real`, `higiene-semanal`,
  `inventario-estado-semanal`, `monitoring-lint`, `smoke-edges-pendentes`,
  `fix-jwt-proxies-externas`, `automation-local`. Mais `dependabot.yml`.
- **`pg_cron` (62 jobs):** 25 ou mais chamam Edge Functions por `net.http_post`; os demais rodam SQL
  (métricas, filas, limpeza, snapshots de forecast e de RevOps).
- **Filas com DLQ:** webhooks de entrada, mensagens da Evolution, barramento de eventos.

## 7. Ambientes e último deploy

| Item | Valor | Fonte |
|---|---|---|
| Ambientes | **1: produção.** Não há homologação. Previews da Vercel existem por PR. O CI usa o banco de produção | Vercel, `supabase/config.toml:1`, workflows |
| Domínios do front | `singu.gift.app.br`, `singu-v2.vercel.app` e os aliases da Vercel | Vercel |
| Último deploy do front | 25/12/2026 03h40 (commit `a0d432e`), estado READY | Vercel e resposta HTTP |
| Frequência de deploy | vários por dia (5 commits na `main` em 24/12) | GitHub e Vercel |
| Último deploy de Edge Functions | 24/12 14h05, manual (`workflow_dispatch`) | Actions |
| Última migration registrada | versão `20261223184000` | ledger |
| Proteção de acesso da Vercel | senha, SSO e lista de IP desligados; firewall sem configuração própria; Web Analytics desligado | Vercel |

## 8. Integrações externas

| Integração | Uso | Onde aparece |
|---|---|---|
| DeepSeek | IA (resumos, sugestões, "Pergunte ao CRM") | `supabase/functions/_shared/fetch-utils.ts:56` |
| Resend | e-mail transacional | secret `RESEND_API_KEY` |
| Evolution API | WhatsApp | funções `evolution-api` e `evolution-webhook` |
| ElevenLabs | voz | liberado na CSP |
| Firecrawl, EnrichLayer | enriquecimento de cadastro | funções de mesmo nome |
| Lux | enriquecimento por webhook | `supabase/functions/lux-webhook/index.ts:19` |
| Zapp Web e Hello | sistemas vizinhos do ecossistema | `src/lib/zappWeb.ts:20`, `src/lib/helloWeb.ts:19` |
| Barramento de eventos (kit promo-tarefas) | troca de eventos entre sistemas | pasta `_shared/promo-tarefas` das funções |
| Have I Been Pwned, ipapi.co | senha vazada e geolocalização de IP | liberados na CSP |
| Bitrix24 | em desligamento | PRs abertas #1017, #1018, #1028, #1034, #1036 |

## 9. Estado do CI no momento da auditoria

- O workflow `CI` falhou em 5 envios seguidos à `main`: `f32fbc5`, `367c519`, `73f86a6`, `95ff461`
  (24/12) e `fd6c929` (25/12). O último com sucesso foi `2d5d712` (24/12, 05h40). O de `a0d432e`
  ainda rodava no fechamento. No envio de `95ff461` o job `build-and-test` levou cerca de 38 minutos e falhou no
  passo "Run RLS matrix tests"; antes disso passaram typecheck, ESLint, `npm audit`, build, E2E e
  testes unitários com cobertura. Com a falha, os passos seguintes (cobertura de RLS, tamanho do
  bundle, Lighthouse) não rodaram.
- O workflow "Contexto para agentes de IA" (agendado de hora em hora) falhou em cerca de 17 das
  últimas 18 execuções.
- "Automação local", "Documentação sem drift" e "Estado real do repositório" estavam verdes.

Fonte: API de execuções do Actions, 25/12.
