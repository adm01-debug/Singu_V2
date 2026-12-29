# SINGU CRM — Runbook Operacional

> **Documento único e autoritativo** para deploy, rollback, monitoramento e resposta a incidentes em produção.
>
> **Versão**: v2.3.0 — _Endereços e procedimentos alinhados à produção real: front na Vercel (`singu-v2.vercel.app`), banco e Edge Functions no Supabase canônico (`pgxfvjmuubtbowutlide`), IA via DeepSeek e post-mortems em `docs/incidents/`._

## 📜 Changelog

| Versão | Data | Autor | Mudanças |
|---|---|---|---|
| **v2.3.0** | 2026-12-22 | @copilot | Produção, rollback, status, CORS, secrets e provedor de IA atualizados para Vercel + Supabase + DeepSeek; post-mortem aponta `docs/incidents/`; on-call definido no plano de desastre |
| **v2.2.0** | 2026-04-20 | @lovable-sre | Painel `/admin/error-budget` ganha sparkline de uptime diário (30d) com linha de SLO; retenção automática de snapshots >60d via cron semanal `system-health-snapshots-cleanup`; alertas automáticos `error_budget_50/75/100` em `system_alerts` (idempotentes 24h, exibidos no painel) |
| v2.1.0 | 2026-04-20 | @lovable-sre | Painel `/admin/error-budget` operacional; placeholders datados; template de postmortem com guard-rails + exemplo preenchido (`postmortem-example.md`); snapshots persistidos em `system_health_snapshots` via cron 5min |
| v2.0.0 | 2026-04-20 | @lovable-sre | Quick Reference Card, Error Budget Policy, Matriz RACI, Capacity Planning, Game Days, Backup Verification, Dependency Map, On-Call Handoff, link para `postmortem-template.md` e `dr-drills/` |
| v1.0.0 | 2026-04-13 | @lovable-docs | Merge `RUNBOOK.md` + `runbook.md`; health check `system-health` v2; inventário de 90+ funções; 12 cenários de troubleshooting; kill switches |

## 🆘 Quick Reference Card (1 página)

> **Para uso sob pressão durante incidente.** Mais detalhes nas seções abaixo.

```
┌─ HEALTH ────────────────────────────────────────────────────┐
│ curl https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/ │
│   .../system-health                                          │
│ UI admin: header → SystemHealthWidget                        │
│ Pública:  /status                                            │
└──────────────────────────────────────────────────────────────┘

┌─ ROLLBACK ───────────────────────────────────────────────────┐
│ Frontend:      Vercel → Deployments → Promote/Rollback       │
│ Edge function: git revert + Actions → Deploy (dry_run=false) │
│ DB migration:  forward-only (criar migration que desfaz)     │
└──────────────────────────────────────────────────────────────┘

┌─ KILL SWITCHES (sem deploy) ─────────────────────────────────┐
│ Integrações: UPDATE feature_flags SET enabled = false        │
│   WHERE name IN ('integration.firecrawl',                    │
│                  'integration.enrichlayer');                 │
│ Lux:    UPDATE lux_webhook_config SET is_active = false;     │
│ Voice AI: invalidar ELEVENLABS_API_KEY em Supabase→Secrets   │
└──────────────────────────────────────────────────────────────┘

┌─ SEVERIDADE (resumo) ────────────────────────────────────────┐
│ P1: health unhealthy >5min OU >50% sem login OU dado perdido │
│ P2: módulo core >5% erro OU latência P95 >2× SLO por 15min   │
│ P3: módulo secundário degradado <20% usuários                │
│ P4: bug visual sem impacto                                   │
└──────────────────────────────────────────────────────────────┘

┌─ ESCALATION ─────────────────────────────────────────────────┐
│ 1) Plantonista (imediato P0/P1)                              │
│ 2) Tech Lead (após 15min)                                    │
│ 3) CTO (após 1h ou se PII exposta)                           │
│ 4) Suporte Vercel / Supabase (infra externa)                 │
│ Detalhes: DISASTER_RECOVERY.md §Cadeia de escalation         │
└──────────────────────────────────────────────────────────────┘
```

## 📚 Documentos relacionados

- [`DISASTER_RECOVERY.md`](./DISASTER_RECOVERY.md) — Plano de recuperação de desastre, on-call, RTO/RPO
- [`LOAD_TESTING.md`](./LOAD_TESTING.md) — Testes de carga k6, baselines de capacidade
- [`SECURITY.md`](./SECURITY.md) — Políticas, RLS, hardening
- [`EDGE_FUNCTIONS_API.md`](./EDGE_FUNCTIONS_API.md) — Contratos de cada função
- [`incidents/README.md`](./incidents/README.md) — Registro de incidentes reais e post-mortems (pasta oficial)
- [`postmortem-template.md`](./postmortem-template.md) — Template blameless de post-mortem
- [`dr-drills/README.md`](./dr-drills/README.md) — Calendário de game days e protocolo de restore mensal
- [`adr/`](./adr/) — Architecture Decision Records
- [`HOTFIX_PROCEDURE.md`](./HOTFIX_PROCEDURE.md) — Procedimento de hotfix

## 📋 Índice

1. [Deploy](#-deploy)
2. [Rollback](#-rollback)
3. [Health Check](#-health-check)
4. [Edge Functions — Inventário](#-edge-functions--inventário)
5. [Banco de Dados](#-banco-de-dados)
6. [Monitoramento, Tracing & SLOs](#-monitoramento-tracing--slos)
7. [Error Budget Policy](#-error-budget-policy)
8. [Severidades de Incidente](#-severidades-de-incidente)
9. [Matriz RACI de Incidentes](#-matriz-raci-de-incidentes)
10. [Resposta a Incidentes](#-resposta-a-incidentes)
11. [Playbook de Comunicação](#-playbook-de-comunicação)
12. [Troubleshooting (12 cenários)](#-troubleshooting)
13. [Feature Flags & Kill Switches](#-feature-flags--kill-switches)
14. [Segurança & Rotação de Secrets](#-segurança--rotação-de-secrets)
15. [Capacity Planning](#-capacity-planning)
16. [Dependency Map & Blast Radius](#-dependency-map--blast-radius)
17. [Chaos Engineering & Game Days](#-chaos-engineering--game-days)
18. [Backup Verification](#-backup-verification)
19. [On-Call Handoff Checklist](#-on-call-handoff-checklist)

---

## 🚀 Deploy

### Frontend (Vercel)
- Projeto Vercel `singu-v2` (team `promo-brindes-2027`), integração Git: merge/push na `main` gera o deploy de produção automaticamente.
- Produção: `https://singu-v2.vercel.app` — único domínio oficial. O antigo `dialogue-diamond.lovable.app` não é mais o canônico.
- Previews por branch/PR: `https://singu-v2-git-<branch>-promo-brindes-2027.vercel.app` e `https://singu-v2-<hash>-promo-brindes-2027.vercel.app`.
- Cabeçalhos de segurança (X-Frame-Options, CSP, HSTS, etc.) vêm de `vercel.json`, aplicados pela Vercel — não de `index.html`.
- Pós-deploy: conferir o deployment verde em Vercel → Deployments e abrir `https://singu-v2.vercel.app`.

### Edge Functions
- A publicação é **manual**: Actions → **Deploy edge functions** (`workflow_dispatch` em `.github/workflows/deploy-edge-functions.yml`), informando `all` ou a lista de funções e `dry_run`.
- `verify_jwt` não vai por flag no deploy: é lido de `supabase/config.toml` (fonte única). Hoje 42 das 44 funções declaradas são chamadas por webhook/cron/integração e estão com `verify_jwt=false`; a proteção fica dentro de cada função (`requireCronSecret*`, `requireWebhookSecret*` ou validação própria — ver `SECURITY.md`).
- Projeto Supabase canônico: `pgxfvjmuubtbowutlide`. Secrets em Supabase → Edge Functions → Secrets (nunca no repositório).
- Verificação pós-deploy: o próprio workflow confere `voice-ai-health` publicado (conteúdo com `DEEPSEEK_API_KEY`) e a lista de funções públicas; complementar chamando `/functions/v1/system-health`.

### Migrations
1. Criar o arquivo em `supabase/migrations/` (arquivo `AAAA..._assunto.sql`) (nunca editar migration já aplicada).
2. Aplicar no projeto canônico `pgxfvjmuubtbowutlide` e registrar a versão em `supabase_migrations.schema_migrations`.
3. Atualizar `src/integrations/supabase/types.ts`.
4. DDL é regra 8: a migration entra por PR e só é aplicada com o "ok" do dono.

### Checklist anti-regressão de Edge Functions

1. **Imports** — usar `npm:pacote@versao`. **Proibido** `https://esm.sh/...` (esm.sh ocasionalmente retorna 502 e quebra boot).
2. **Lock file** — se deploy falhar com `Module not found`, apagar `supabase/functions/deno.lock` e redeployar.
3. **Tracing** — usar `tracedLogger(req, "<fn-name>")` e emitir `log.info("request_received", {...})` no início do handler.
4. **Smoke test** — `supabase--curl_edge_functions` com payload mínimo: HTTP 200, header `x-trace-id`, log `request_received`.
5. **Rollback** — `git revert` do commit problemático e rodar o workflow **Deploy edge functions** (stateless).
6. **Lint guard** — `node scripts/check-edge-imports.mjs` (exit 1 se importar `esm.sh`).

---

## ⏪ Rollback

| Camada | Procedimento | Tempo |
|---|---|---|
| Frontend | Vercel → Deployments → no deployment anterior, **Promote to Production** (ou Rollback do deployment atual) | < 2 min |
| Edge Functions | `git revert` do commit + Actions → **Deploy edge functions** → `dry_run=false` | < 5 min |
| Banco de Dados | **Forward-only** — criar nova migration que desfaz | Variável |

> Frontend (Vercel) e Edge Functions (deploy manual) são camadas independentes: voltar uma não volta a outra. Identifique a camada que causou o incidente antes de reverter.

> ⚠️ Migrations destrutivas exigem backup lógico prévio (`pg_dump`).

---

## 🏥 Health Check

### Endpoint
```
GET/POST /functions/v1/system-health
```
Público (sem JWT). Retorna `200 OK` se `healthy`/`degraded`, `503` se `unhealthy`.

### Componentes verificados (5)

| Componente | Origem | Significado |
|---|---|---|
| `database_local` | Supabase local (`profiles`) | DB principal do app |
| `database_external` | Supabase externo (`companies`) | Banco corporativo |
| `whatsapp` | Evolution API `/instance/fetchInstances` | Sync WhatsApp |
| `email_pipeline` | `email_logs` (último registro) | Pipeline Gmail/Pub/Sub |
| `voice_ai` | ElevenLabs `/v1/models` | STT/TTS |

### Status semântico

- `up` — funcionando normalmente
- `degraded` — responde mas com latência alta ou último evento >1h
- `down` — falha de conectividade
- `not_configured` — secrets ausentes (não é incidente)

### Overall

- `healthy` — todos `up` ou `not_configured`
- `degraded` — algum `degraded`
- `unhealthy` — algum `down` (HTTP 503)

UI: widget `SystemHealthWidget` (admin header) + página pública `/status`.

---

## ⚡ Edge Functions — Inventário

**Total: 90+ funções.** Agrupadas por categoria com auth guard.

### A — Autenticadas via JWT (`withAuth`)
Funções chamadas pelo frontend autenticado.

| Grupo | Exemplos | Rate limit |
|---|---|---|
| **Dados externos** | `external-data` | 100/min/IP |
| **AI consultiva** | `ask-crm`, `ai-writing-assistant`, `ai-email-refine`, `conversational-search`, `semantic-search` | 20/min/IP |
| **AI análise** | `disc-analyzer`, `rfm-analyzer`, `lead-scorer`, `forecast-analyzer`, `win-loss-analyzer`, `detect-churn-risk`, `meeting-summary`, `email-thread-summary`, `playbook-generator`, `next-best-action`, `suggest-next-action`, `generate-insights`, `generate-offer-suggestions` | 10/min/IP |
| **Enriquecimento** | `enrich-contacts`, `email-verifier`, `email-finder`, `phone-validator`, `firecrawl-scrape`, `enrichlayer-linkedin`, `social-profile-scraper` | 30/min/IP |
| **ABM/Intent** | `abm-account-scorer`, `abm-whitespace-analyzer`, `intent-aggregator`, `intent-tracker`, `mql-evaluator` | 30/min/IP |
| **Connections** | `connection-tester`, `connection-introspect`, `connection-anomaly-detector`, `ai-suggest-mapping` | 30/min/IP |
| **Voice** | `voice-agent`, `voice-to-text`, `elevenlabs-tts`, `elevenlabs-scribe-token`, `voice-ai-health` | 30/min/IP |
| **Deal Rooms** | `deal-room-share`, `deal-room-health`, `deal-room-buyer-view` | 30/min/IP |
| **Forecast/RevOps** | `forecast-narrative`, `attribution-calculator`, `demand-forecast`, `revops-snapshot-builder` | 20/min/IP |
| **Outros** | `audit-analytics`, `territory-optimization`, `lead-routing`, `visual-search`, `conversation-analyzer`, `social-behavior-analyzer`, `social-events-detector`, `bulk-revalidate` | 20-30/min/IP |

### B — Crons (`requireCronSecret`)
Disparados via cron interno; exigem header `x-cron-secret`.

`client-notifications`, `check-notifications`, `weekly-digest`, `check-health-alerts`, `template-success-notifications`, `forecast-snapshot-cron`, `lead-score-cron`, `lead-score-threshold-runner`, `nurturing-runner`, `sequence-processor`, `cs-health-recalc`, `validation-queue-worker`, `process-webhook-dlq`, `automation-runner`, `intent-aggregator`, `abm-account-scorer`.

> IA_I-065: `conversation-coaching-digest` **não** está agendado — não existe job em `cron.job` nem migration que o agende. A lista acima reflete apenas o que roda de fato.

### C — Públicas (sem JWT)
`system-health`, `health`, `health-aggregate`, `intent-pixel-snippet`, `form-submit-handler`, `sequence-track`, `submit-signature`, `get-signature`, `validate-access`, `detect-new-device`.

### D — Service-to-Service (`withAuthOrServiceRole`)
`smart-reminders`, `send-push-notification`, `send-sms-campaign`, `smart-notify`.

### E — Webhooks (segredo de integração)
`evolution-webhook`, `lux-webhook`, `lux-trigger`, `incoming-webhook`, `evolution-api`.

### F — Especiais
`mcp-server` (Model Context Protocol), `win-loss-record-deal`.

### Limites operacionais
- Timeout padrão: 60s (150s para AI).
- Payload máx: 6 MB.
- Rate limit: in-memory por IP (`_shared/rate-limit.ts`), reseta em cold start.

---

## 🗄️ Banco de Dados

| Banco | Uso | Tabelas |
|---|---|---|
| **Supabase Local** | App data (contatos, deals, AI) | ~200 |
| **Supabase Externo** | Legado/corporativo (companies, cooperativas) | ~220 |

- Pooling: PgBouncer automático (60 diretas / 200 pooler).
- Queries lentas: `query_telemetry` + badge global frontend (>3s).
- Optimistic locking: coluna `version` em `contacts`/`companies`; conflito → HTTP 409 `CONCURRENT_EDIT`.

---

## 📊 Monitoramento, Tracing & SLOs

### Web Vitals (frontend)
`useWebVitals.ts` em produção. Metas: LCP < 2.0s, INP < 200ms, CLS < 0.1.

### Circuit Breaker
`src/lib/circuitBreaker.ts` — CLOSED → OPEN → HALF_OPEN. Protege banco externo e APIs terceiras.

### Tracing distribuído

Toda resposta das funções críticas (`external-data`, `ask-crm`, `ai-suggest-mapping`, `connection-anomaly-detector`, `incoming-webhook`) inclui header `x-trace-id` (UUID v4).

```bash
# Capturar traceId
curl -i -X POST "$SUPABASE_URL/functions/v1/external-data" \
  -H "apikey: $ANON_KEY" -H "Authorization: Bearer $JWT" \
  -d '{"action":"select","table":"contacts","limit":1}' | grep -i x-trace-id

# Buscar logs correlacionados
supabase functions logs external-data --search "traceId=<uuid>"
```

Mensagens-chave: `request_received`, `concurrent_edit_detected`, `upstream_gateway_error`, `uncaught error`.

### SLOs

| Métrica | Alvo | Fonte |
|---|---|---|
| Disponibilidade `external-data` | ≥ 99.5% (200, inclui `fallback:true`) | Supabase logs |
| Latência `select` P95 | < 2.0s | `query_telemetry` (`severity` `slow` ≥ 2s, `very_slow` ≥ 5s) |
| Latência `update_with_version` P95 | < 3.0s | `query_telemetry` |
| Taxa de conflito 409 | < 5%/min | `query_telemetry` (`error_message = '409 concurrent_edit'`) |
| Taxa de erro 5xx | < 1%/min | logs `level=error` |
| `system-health` overall | `healthy` ≥ 99% do tempo | endpoint público |

A edge `external-data` grava uma linha em `query_telemetry` por requisição de sessão de usuário
(`select`, `rpc`, `insert`, `update`, `update_with_version`, `delete`). A linha **não** tem `user_id`
(telemetria agregada não identifica quem usou o quê) e é escrita best-effort: se a gravação falhar, a
resposta da API segue normalmente. Chamadas com service role não são gravadas. O painel `/admin/telemetria`
lê a frota inteira porque a policy "Admins can view any telemetry" (20261215030000) é aditiva à policy
de cada usuário.

### Comandos SQL de diagnóstico

```sql
-- Top 10 queries mais lentas (24h)
-- query_telemetry nao tem occurred_at nem error_code: as colunas reais sao created_at,
-- error_message, severity, operation, table_name, rpc_name, duration_ms (ver migration
-- 20260323120657). As consultas abaixo usavam as colunas inexistentes e falhavam.
SELECT operation, coalesce(rpc_name, table_name) AS alvo, duration_ms, severity, created_at
FROM query_telemetry
WHERE created_at > now() - interval '24 hours'
ORDER BY duration_ms DESC LIMIT 10;

-- P95 por operação/tabela (24h) — comparar com a tabela de SLOs acima
SELECT operation, coalesce(rpc_name, table_name) AS alvo, count(*) AS amostras,
       round(percentile_cont(0.95) WITHIN GROUP (ORDER BY duration_ms)) AS p95_ms
FROM query_telemetry
WHERE created_at > now() - interval '24 hours'
GROUP BY 1, 2 HAVING count(*) >= 20
ORDER BY p95_ms DESC LIMIT 20;

-- Conflitos 409 por hora (a edge marca a linha de conflito com error_message)
SELECT date_trunc('hour', created_at) AS hora, count(*) AS conflitos
FROM query_telemetry
WHERE error_message LIKE '%409%' AND created_at > now() - interval '24 hours'
GROUP BY 1 ORDER BY 1 DESC;

-- Amostragem: só 10% dos selects bem-sucedidos entram (QUERY_TELEMETRY_SAMPLE_RATE);
-- erro e lentidão (> 5s) são gravados sempre. Para contar volume real, multiplique por 10.

-- Alertas ativos
SELECT type, priority, COUNT(*) FROM alerts
WHERE dismissed = false GROUP BY 1,2;
```

---

## 🚨 Severidades de Incidente

| Nível | Gatilho objetivo | SLA Resposta | SLA Resolução |
|---|---|---|---|
| **P1 — Crítico** | `system-health` `unhealthy` por >5 min **OU** >50% usuários sem login **OU** perda de dados confirmada | 15 min | 4 h |
| **P2 — Alto** | Módulo core (Contatos/Empresas/Pipeline) com >5% taxa de erro **OU** latência P95 >2× SLO por 15 min | 1 h | 24 h |
| **P3 — Médio** | Módulo secundário degradado afetando <20% usuários **OU** componente `degraded` no health por >1 h | 4 h | 5 dias úteis |
| **P4 — Baixo** | Bug visual/copy sem impacto funcional | Próximo sprint | Backlog |

---

## 🚨 Resposta a Incidentes

1. **Identificar** — `system-health`, console browser, `supabase functions logs`, `traceId`.
2. **Comunicar** — usar templates do [Playbook de Comunicação](#-playbook-de-comunicação).
3. **Isolar** — circuit breaker / kill switch (ver [Feature Flags](#-feature-flags--kill-switches)).
4. **Corrigir** — hotfix ou rollback.
5. **Validar** — `system-health` verde por 30 min + teste manual.
6. **Post-mortem** — em até 48 h: causa raiz, impacto (usuários, duração), ações preventivas. Registrar em `docs/incidents/` (arquivo `AAAA-MM-DD-titulo-curto.md`) (pasta oficial; modelo em [`docs/incidents/README.md`](./incidents/README.md), template detalhado em [`postmortem-template.md`](./postmortem-template.md)).

On-call e escalation: ver [`DISASTER_RECOVERY.md`](./DISASTER_RECOVERY.md#-on-call-e-canais-de-acionamento).

---

## 📣 Playbook de Comunicação

### Canais oficiais
- Status page pública: `https://singu-v2.vercel.app/status` (rota `/status` → `StatusPage`, em `src/app/AppRoutes.tsx`)
- Email transacional para usuários ativos (via pipeline Gmail)
- Notificações in-app via `smart-notify`

### Templates (PT-BR)

**Incidente em curso (≤15 min após detecção)**
```
[SINGU] Estamos investigando uma degradação em {módulo}.
Início: {HH:MM BRT}. Impacto: {descrição em 1 frase}.
Próxima atualização em 30 min. Status: singu-v2.vercel.app/status
```

**Resolução**
```
[SINGU] Incidente resolvido às {HH:MM BRT}.
Duração total: {Xh Ymin}. Causa: {1 frase}.
Post-mortem público em até 48h.
```

**Post-mortem (48 h)**
```
Resumo público: o que aconteceu, por quê, impacto medido,
ações preventivas com owners e prazos.
Link: docs/incidents/{AAAA-MM-DD}.md
```

---

## 🔧 Troubleshooting

### 1. Edição concorrente — HTTP 409 `CONCURRENT_EDIT`
Optimistic locking detectou versão obsoleta. Frontend mostra toast destrutivo com **Recarregar** que invalida a query. Pico anormal (>5%/min) → checar `automation_logs` para job paralelo. Logs: `concurrent_edit_detected`.

### 2. Upstream gateway 502/503/504 (Cloudflare no banco externo)
`external-data` detecta HTML de erro e retorna `{fallback:true, data:[], count:0}` com HTTP 200. UI permanece interativa. Logs: `upstream_gateway_error`. Se 100% das responses ficarem `fallback:true` → comunicar usuários.

### 3. Rate limit — HTTP 429
Limites em `_shared/rate-limit.ts` por IP. Ajustar `max`/`windowMs` na função e redeployar se usuário legítimo for afetado.

### 4. Empresa demora para carregar
Verificar `LISTING_SELECT` (não `SELECT *`), `INITIAL_FAST_LOAD = 100`, latência via `system-health`.
A 1ª página usa `countMethod: 'exact'` de propósito (`src/hooks/useCompanies.ts`): o `count` alimenta o total da lista e as páginas seguintes, e `'planned'` é estimativa do planner. Só use `'planned'` em telas onde o total pode ser aproximado.

### 5. Edge Function 401
Token JWT expirado → `refreshAuthToken()`. Função usa `withAuth` (não auth manual).

### 6. Edge Function CORS error
A origem precisa estar na allowlist de `supabase/functions/_shared/auth.ts`: `https://singu-v2.vercel.app`, `http://localhost:8080`, `http://localhost:3000` ou um preview do próprio projeto (`https://singu-v2-<slug>-promo-brindes-2027.vercel.app`). Origem fora da lista recebe no header o domínio canônico (`https://singu-v2.vercel.app`) e o navegador bloqueia a leitura — não é wildcard. Confirmar `scopedCorsHeaders(req)` (envia `Vary: Origin`); OPTIONS deve responder com os headers CORS. Domínio novo (ex.: domínio próprio) exige incluir na allowlist e republicar as funções pelo workflow de deploy.

### 7. Dados duplicados no banco externo
Constraints UNIQUE, `onConflict` correto em upserts, idempotência de webhooks (`evolution`, `bitrix24`).

### 8. Slow query >3s
Badge global aparece (`useSlowQueryIndicator`). Confirmar índices e checar `query_telemetry`.

### 9. Schema drift
O cron `singu-schema-drift` (hora em hora) roda `detectar_schema_drift()` no banco do Singu e grava em `schema_drift_alerts` o que mudou em tabela, coluna, tipo ou RLS (tela `/admin/schema-drift`). Mudança esperada: clicar em Resolver.

### 10. Drift de mapping de campos
Conferir `FIELD_MAPPING.md` e UI `/admin/field-mapping`. `ai-suggest-mapping` pode propor correções.

### 11. ElevenLabs 401 (Voice AI down)
`ELEVENLABS_API_KEY` revogada/expirada. Health: `voice_ai: down`. Rotacionar o secret em Supabase → Edge Functions → Secrets.

### 12. Evolution API instance offline
Health: `whatsapp: degraded/down`. Reconectar instância em `/admin/conexoes/whatsapp`. Fallback: usuários veem aviso no módulo de Conversas.

---

## 🎚️ Feature Flags & Kill Switches

O interruptor real é a tabela `feature_flags` (`name` TEXT PK, `enabled` BOOLEAN), operável
pela UI [`/admin/feature-flags`](/admin/feature-flags) ou por SQL. As edges de integração leem
`integration.<nome>` via `supabase/functions/_shared/integration-flags.ts` e recusam a chamada
com **503** quando a flag existe e está `false`. **Flag ausente = integração ligada**
(fail-open): desligar é ato deliberado, não efeito colateral de uma tabela vazia.

```sql
-- Desabilitar enriquecimento Firecrawl
INSERT INTO feature_flags (name, enabled, description)
VALUES ('integration.firecrawl', false, 'Kill switch do scraping')
ON CONFLICT (name) DO UPDATE SET enabled = false, updated_at = now();

-- Desabilitar enriquecimento EnrichLayer (LinkedIn)
INSERT INTO feature_flags (name, enabled, description)
VALUES ('integration.enrichlayer', false, 'Kill switch do enriquecimento LinkedIn')
ON CONFLICT (name) DO UPDATE SET enabled = false, updated_at = now();

-- Religar
UPDATE feature_flags SET enabled = true, updated_at = now()
WHERE name IN ('integration.firecrawl','integration.enrichlayer');

-- Desabilitar Lux Intelligence (interruptor próprio, lido por lux-trigger)
UPDATE lux_webhook_config SET is_active = false;

-- Desabilitar Voice AI (UI esconde módulo se ELEVENLABS_API_KEY ausente)
-- Remover/invalidar secret em Supabase → Edge Functions → Secrets
```

> `connection_configs` **não** serve para isso: a tabela descreve conexões do produto
> (`connection_type` limitado a `supabase_external`, `bitrix24`, `n8n`, `mcp_claude`, `custom`)
> e nunca teve a coluna `provider` que o runbook antigo mandava filtrar — aquele `UPDATE`
> falhava com `column "provider" does not exist`, ou seja, o kill switch nunca funcionou.
> O mesmo vale para o hook `useConnectionConfigs()`, que não existe em `src/`.
>
> WhatsApp/Evolution ainda não tem flag: desligar a ingestão em silêncio descartaria mensagens.
> Para parar o sync, desconecte a instância em `/admin/conexoes/whatsapp`.

---

## 🔐 Segurança & Rotação de Secrets

### Web Push (VAPID)
- Secrets das edge functions (Supabase → Edge Functions → Secrets): `VAPID_PUBLIC_KEY` (87 chars, base64url), `VAPID_PRIVATE_KEY` (43 chars) e, opcional, `VAPID_SUBJECT` (`mailto:` ou `https://`; padrão = `SUPABASE_URL`).
- O front usa a MESMA chave pública (`VITE_VAPID_PUBLIC_KEY` no build ou o valor padrão em `src/lib/pushNotifications.ts`). Par diferente entre front e secrets = o serviço de push responde 401/403 e nada chega.
- Sem os secrets, `send-push-notification` responde **503** e não apaga nenhuma assinatura.
- Rotação: gerar par novo (`node -e` com `crypto.createECDH('prime256v1')`), trocar secrets e a chave pública do front no mesmo deploy. O app migra sozinho as assinaturas da chave antiga (cancela e reassina sem novo prompt) ao abrir.


### Inventário de secrets

| Secret | Owner | Frequência | Procedimento |
|---|---|---|---|
| `DEEPSEEK_API_KEY` | DeepSeek (lida por `fetchAI` em `_shared/fetch-utils.ts`) | Quando comprometido | Dashboard DeepSeek → regenerar |
| `DEEPSEEK_MODEL` | Edge Function (opcional) | — | Só trocar se o modelo padrão (`deepseek-flash`) for descontinuado |
| `GEMINI_API_KEY` (legado) | Google AI Studio | Anual | Console Google → regenerar |
| `CRON_SECRET` | Plataforma | Trimestral | Atualizar em Supabase → Edge Functions → Secrets + cron jobs |
| `EVOLUTION_API_URL` / `EVOLUTION_API_KEY` | Evolution API | Quando comprometido | Regenerar na Evolution |
| `ELEVENLABS_API_KEY` | ElevenLabs | Anual | Dashboard ElevenLabs |
| `EXTERNAL_SUPABASE_URL` / `EXTERNAL_SUPABASE_SERVICE_ROLE_KEY` | DBA externo | Quando comprometido | Regenerar projeto externo |
| `FIRECRAWL_API_KEY` | Firecrawl | Anual | Dashboard Firecrawl |
| `ENRICHLAYER_API_KEY` | EnrichLayer | Anual | Dashboard EnrichLayer |
| `BITRIX24_WEBHOOK_SECRET` | Bitrix24 | Quando comprometido | Bitrix Inbound Webhooks |
| `LUX_WEBHOOK_SECRET` | n8n Lux | Quando comprometido | n8n credentials |
| `VAPID_PRIVATE_KEY` / `VAPID_PUBLIC_KEY` | Plataforma | A cada 2 anos | Regenerar par e atualizar service worker |

UI de auditoria: `/admin/secrets-management` (hashes SHA-256, sem expor valor).

### Checklist trimestral de segurança

| Item | Owner | Última execução |
|---|---|---|
| `npm audit` zero high/critical | Eng Lead | _registrar data_ |
| RLS em todas as tabelas novas | DBA | _registrar data_ |
| Auth guards em edge functions | Eng Lead | _registrar data_ |
| Remoção de secrets não usados | Plataforma | _registrar data_ |
| Headers de segurança em `index.html` (CSP) | Eng Frontend | _registrar data_ |
| Linter Supabase sem CRITICAL/HIGH | DBA | _registrar data_ |

Registrar evidências em `docs/security-audits/AAAA-Q{1-4}.md`.

---

## 💰 Error Budget Policy

### Cálculo

SLO de disponibilidade = **99.5%** → **3.6h de downtime permitido por mês** (43.2 min/semana).

| Período | Budget total | 50% consumido | 100% consumido |
|---|---|---|---|
| Mensal | 3h 36min | 1h 48min | 3h 36min |
| Semanal | 50min | 25min | 50min |
| Diário | 7min 12s | 3min 36s | 7min 12s |

### Política de Freeze

| Consumo do budget mensal | Política |
|---|---|
| < 50% | Operação normal — deploys diários liberados |
| 50% – 80% | **Alerta amarelo** — apenas deploys de baixo risco (UI, copy, hotfixes); revisão obrigatória por 2 engenheiros |
| 80% – 100% | **Freeze de feature** — somente correções P1/P2 e hotfixes de segurança |
| > 100% (estourado) | **Freeze total** — postmortem obrigatório; bloqueio até reset mensal; revisão de SLO se padrão se repetir 2 meses seguidos |

### Tracking

- Fonte primária: histórico de `system-health` (cron `check-health-alerts` agrega minutos `unhealthy`/`degraded`).
- Dashboard: [`/admin/error-budget`](/admin/error-budget) — 4 cards (SLO target, uptime 30d, budget consumido, status freeze). Atualizado a cada 5 min via snapshot de `system-health`. Cores: 🟢 <50% consumido • 🟡 50–100% (atenção) • 🔴 ≥100% (freeze ativo, deploys bloqueados).
- Query semanal:

```sql
-- Minutos não-healthy nos últimos 30 dias.
-- `health_check_history` não existe: os snapshots ficam em `system_health_snapshots`
-- (colunas timestamp, status, components). Cada snapshots vale até o próximo, então a
-- duração sai de lead() sobre o timestamp — sem isso a soma contaria snapshots, não minutos.
WITH s AS (
  SELECT status,
         "timestamp",
         EXTRACT(EPOCH FROM (
           lead("timestamp") OVER (ORDER BY "timestamp") - "timestamp"
         )) / 60 AS minutos
  FROM system_health_snapshots
  WHERE "timestamp" > now() - interval '30 days'
)
SELECT date_trunc('day', "timestamp") AS dia,
       COALESCE(SUM(CASE WHEN status = 'unhealthy' THEN minutos ELSE 0 END), 0) AS unhealthy_min,
       COALESCE(SUM(CASE WHEN status = 'degraded'  THEN minutos ELSE 0 END), 0) AS degraded_min
FROM s
GROUP BY 1 ORDER BY 1 DESC;
```

> Conta apenas `unhealthy` para o budget; `degraded` é warning track.

### Alertas automáticos de Error Budget

A edge function `error-budget` insere registros idempotentes em `public.system_alerts` (RLS admin-only) sempre que o consumo cruza um threshold. Janela de deduplicação: **24h por nível**.

| Threshold | Severidade | `alert_type` | Ação esperada |
|---|---|---|---|
| ≥ 50% | `warning` | `error_budget_50` | Reduzir mudanças não-críticas; revisar incidentes do mês |
| ≥ 75% | `high` | `error_budget_75` | Revisão por 2 engenheiros em todo deploy; preparar freeze |
| ≥ 100% | `critical` | `error_budget_100` | **Freeze ativo**; postmortem obrigatório por incidente |

Os alertas ativos (não-reconhecidos) aparecem no topo de `/admin/error-budget`. Reconhecimento: `UPDATE system_alerts SET acknowledged_at=now(), acknowledged_by=auth.uid() WHERE id=...` (apenas admin).

### Retenção e cleanup

- Snapshots: cron `system-health-snapshot-5min` (a cada 5min) → tabela `system_health_snapshots`
- Cleanup: cron `system-health-snapshots-cleanup` (domingos 03:00 UTC) chama `public.cleanup_old_health_snapshots()` que apaga snapshots >60 dias e alertas reconhecidos >90 dias.
- Sparkline 30d: visualização contínua no painel mesmo em dias sem amostra (preenchidos como 100%).

---

## 👥 Matriz RACI de Incidentes

Papéis e responsabilidades durante incidentes P1/P2. Uma pessoa pode acumular papéis em incidentes pequenos, mas IC é sempre uma única pessoa.

| Atividade | Incident Commander | Comms Lead | Scribe | SME (Subject Matter Expert) |
|---|---|---|---|---|
| Declarar severidade e abrir war room | **R/A** | I | I | C |
| Investigar causa raiz | A | I | I | **R** |
| Decidir mitigação (rollback, kill switch, hotfix) | **R/A** | I | I | C |
| Comunicar status interno e externo | A | **R** | C | I |
| Manter timeline minuto-a-minuto | A | I | **R** | C |
| Validar resolução (health verde 30min) | **R/A** | I | I | C |
| Escrever post-mortem em ≤48h | A | C | C | **R** |

**Legenda**: R=Responsible (executa), A=Accountable (responde), C=Consulted, I=Informed.

### Definição dos papéis

- **Incident Commander (IC)** — coordena tudo, toma decisões finais; foco em "o que fazer agora", não "como consertar".
- **Comms Lead** — escreve mensagens para status page, e-mail e canais internos; protege IC de interrupções de stakeholders.
- **Scribe** — registra timeline em tempo real (hora, evento, decisão); fonte primária para o post-mortem.
- **SME** — engenheiro com expertise no módulo afetado; executa investigação técnica e mitigação.

> Em horário comercial, o plantonista assume IC por padrão. Em P1 noturno, o primeiro a responder vira IC até passar o bastão.

---

## 📈 Capacity Planning

Sinais para escalar antes que vire incidente.

| Sinal | Threshold | Ação |
|---|---|---|
| `interactions` rows | > 5M | Particionar por mês (`PARTITION BY RANGE (created_at)`) |
| `audit_log` rows | > 10M | Arquivar registros >1 ano em cold storage (parquet) |
| Edge function invocações sustentadas | > 100/min por 1h | Revisar rate limit, considerar cache no cliente |
| Tokens DeepSeek consumidos | > R$ 200/dia | Ativar cache em `ask-crm`/`ai-writing-assistant` (TTL 1h) |
| Pool de conexões DB | > 80% sustentado por 15min | Investigar long-running queries, aumentar `pool_size` ou refatorar |
| Latência P95 `external-data` | > 1.5s por 30min | Verificar índices no banco externo, ajustar `LISTING_SELECT` |
| Storage usage | > 80% da quota | Limpar avatares órfãos, comprimir mídias antigas |
| Cold start rate | > 15% das invocações | Considerar warm-up cron a cada 5min nas funções críticas |
| Taxa de 409 `CONCURRENT_EDIT` | > 5%/min sustentado | Investigar job que escreve em paralelo; revisar UX de edição |
| Realtime subscriptions ativas | > 500 simultâneas | Avaliar throttling/sharding por canal |

Revisão mensal pelo Tech Lead; thresholds reavaliados a cada 6 meses.

---

## 🌐 Dependency Map & Blast Radius

### Diagrama de cascata

```
DeepSeek (DEEPSEEK_API_KEY) DOWN — `fetchAI` em _shared/fetch-utils.ts
  ├─ ai-writing-assistant      ❌ (sem fallback)
  ├─ ai-email-refine           ❌ (sem fallback)
  ├─ ask-crm                   ❌ (sem fallback)
  ├─ conversational-search     ❌ (sem fallback)
  ├─ semantic-search           ⚠️  degradado → fallback trigram local
  ├─ meeting-summary           ❌ (sem fallback)
  ├─ disc-analyzer             ❌ (sem fallback)
  ├─ lead-scorer               ⚠️  degradado → fallback heurístico client-side
  ├─ next-best-action          ❌ (sem fallback)
  └─ ai-suggest-mapping        ❌ (sem fallback; UI mostra erro)

Banco Externo (EXTERNAL_SUPABASE_*) DOWN
  ├─ external-data             ⚠️  retorna {fallback:true, data:[]} HTTP 200
  ├─ Empresas (UI)             ⚠️  lista vazia + banner informativo
  ├─ Contatos (UI)             ⚠️  lista vazia + banner informativo
  ├─ Pipeline (deals)          ⚠️  cards vazios
  ├─ system-health             ⚠️  database_external: down
  └─ email_pipeline (depende)  ⚠️  email_pipeline: degraded

Evolution API (WhatsApp) DOWN
  ├─ evolution-webhook         ❌ (sem mensagens entrantes)
  ├─ Conversas (UI)            ⚠️  banner "WhatsApp indisponível"
  ├─ sequence-processor        ⚠️  steps WhatsApp pulados, retry 1h
  └─ system-health             ⚠️  whatsapp: down

ElevenLabs DOWN
  ├─ voice-agent               ❌
  ├─ voice-to-text             ❌
  ├─ elevenlabs-tts            ❌
  └─ Voice AI (UI)             ⚠️  módulo escondido se health=down

Pipeline Email (Pub/Sub Gmail) DOWN
  ├─ incoming-webhook          ❌ (sem novos emails sincronizados)
  ├─ email_logs                ⚠️  sem novos registros → email_pipeline: degraded após 1h
  ├─ Interações (email)        ⚠️  histórico estagnado
  └─ email-thread-summary      ✅ (opera sobre dados já sincronizados)
```

### Tabela de impacto cruzado

| Falha | Módulos OK | Módulos degradados | Módulos OFF |
|---|---|---|---|
| DeepSeek (provedor de IA) | Contatos, Empresas, Pipeline, Tarefas | Semantic search, Lead scoring | Ask CRM, todas funções IA |
| Banco externo | Auth, Tarefas locais, Notificações | — | Empresas, Contatos, Pipeline (cards vazios) |
| Evolution API | Email, Voice, IA | Sequências (steps WhatsApp pulam) | WhatsApp inbox |
| ElevenLabs | Tudo exceto voz | — | Voice AI module (escondido) |
| Pipeline Email | Tudo exceto sincronização nova | Histórico de email estagnado | Captura de novos emails |

> **Regra de design**: nenhuma falha isolada de integração externa deve derrubar Auth, Contatos locais, Tarefas ou Notificações. Se isso acontecer = bug arquitetural.

---

## 🎲 Chaos Engineering & Game Days

Ver índice completo e calendário em [`dr-drills/README.md`](./dr-drills/README.md).

### Resumo do calendário

| Trimestre | Cenário | Duração |
|---|---|---|
| Q1 | Matar `external-data` em horário comercial | 1h |
| Q2 | Revogar `EVOLUTION_API_KEY` | 45min |
| Q3 | Simular schema drift externo | 1h |
| Q4 | Load test 2× pico via k6 | 2h |

### Princípios

1. **Anunciar com 48h de antecedência** — todos os engenheiros + comms team.
2. **Janela definida** — abortar se incidente real concorrente.
3. **Hipótese antes** — escrever o que esperamos que aconteça (predição vs. realidade revela gaps).
4. **Action items obrigatórios** — todo drill gera ≥1 melhoria; resolver em ≤30 dias.
5. **Drill não é teste de pessoas** — blameless igual incidente real.

---

## 💾 Backup Verification

Ver protocolo completo em [`dr-drills/README.md`](./dr-drills/README.md#-protocolo-de-verificação-de-backup-mensal).

**Resumo**:
- **Frequência**: mensal (1ª terça, 10h-12h BRT).
- **Owner**: @dba.
- **Procedimento**: restaurar PITR de 24h em projeto staging, rodar `system-health`, validar contagem de 5 tabelas críticas, validar RLS, destruir staging.
- **Evidência**: `docs/dr-drills/AAAA-MM-restore.md`.
- **Critério de sucesso**: restore em <30min, contagens com diff <5% vs. mês anterior, RLS intacta.

> Backup que não é testado **não é backup** — é wishful thinking.

---

## 🤝 On-Call Handoff Checklist

Plantonista que sai preenche e envia ao plantonista que entra (canal `#oncall-handoff` ou e-mail).

### Template

```
# Handoff — De @saída para @entrada
Período coberto: AAAA-MM-DD HH:MM → AAAA-MM-DD HH:MM BRT
Próximo handoff: AAAA-MM-DD HH:MM BRT

## 1. Incidentes em aberto
- [ ] Nenhum   /   [ ] Listar: ID, severidade, status, próximo passo

## 2. Deploys agendados nas próximas 24h
- [ ] Nenhum   /   [ ] Listar: módulo, hora, owner

## 3. Alertas em snooze / suprimidos
- [ ] Nenhum   /   [ ] Listar: alerta, motivo, expira em

## 4. Secrets em rotação esta semana
- [ ] Nenhum   /   [ ] Listar: secret, owner, deadline

## 5. Drills agendados (game day / restore)
- [ ] Nenhum   /   [ ] Data, cenário, owner

## 6. Mudanças de schema pendentes (banco externo)
- [ ] Nenhuma   /   [ ] Listar: tabela, mudança, ETA, impacto previsto

## 7. Rate limits ajustados recentemente
- [ ] Nenhum   /   [ ] Função, valor antigo → novo, motivo

## 8. Feature flags / kill switches ativados
- [ ] Nenhum   /   [ ] Provider, desde quando, motivo, plano de reativação

## 9. Links rápidos
- system-health: https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/system-health
- Status page:   https://singu-v2.vercel.app/status
- Logs:          Supabase → Edge Functions → Logs
- Error logs UI: /admin/error-logs
- Schema drift:  /admin/schema-drift

## 10. Cadeia de escalation (validar telefones atualizados)
- Tech Lead: @nome — tel
- CTO:       @nome — tel
- Suporte Vercel: www.vercel-status.com
- Suporte Supabase: status.supabase.com
```

> **Regra**: handoff não enviado = plantonista que sai ainda é responsável até confirmação explícita do entrante.
