# Linha de base do estado real — Singu_V2

> Documento de fundação da auditoria. Tudo que for medido a partir daqui
> compara contra ESTA linha. Fonte: `inventario/estado/` (gerado semanalmente
> pelo workflow `inventario-estado-semanal`). Medição de referência:
> **2026-11-13T11:20:33Z** (`banco.json`), dados de rotas/edges do mesmo ciclo.

## Banco (produção / preview do main)

| Métrica | Valor |
| --- | --- |
| Tabelas `public` | 406 |
| Policies de RLS | 1477 |
| Tabelas **sem** RLS | 0 |
| Triggers `public` | 435 |
| Views `public` | 139 |
| Funções `public` | 1382 |
| Crons ativos | 40 |
| Postgres | 17.6 |
| Tamanho | ~3,15 GB |
| Migrations no repo | ver `supabase/migrations/` (base restaurada pela #267) |

## Front

| Métrica | Valor |
| --- | --- |
| Rotas (urls) | 114 (12 públicas, 1 autenticada, 77 protegidas, 24 admin) |
| Itens menu sidebar | 33 |
| Itens menu mobile | 12 |
| Hooks distintos | 528 |
| Problemas de rota | 1 |

### Problema de rota conhecido

| tipo | arquivo | detalhe |
| --- | --- | --- |
| ~~pagina_sem_rota~~ | ~~`src/pages/admin/Observability.tsx`~~ | **RESOLVIDO (17/12/2026)** — rota `/admin/observabilidade` ativa em `src/app/AppRoutes.tsx:269` |

## Edge functions

| Métrica | Valor |
| --- | --- |
| Total | 109 |
| Sem chamador no repo | 14 |

### Classificação das 14 edges sem chamador no repo (auditoria 2026-11)

> Método: auditoria adversarial (`docs/estado/09_VERIFICACAO_ADVERSARIAL_ORFAOS.md`,
> 27 alvos, 10+1 testes/edge) cruzada com chamadores reais no front/hooks e datas de
> criação. Nenhuma é cron ativo (40 jobs auditados no mesmo ciclo).

**VIVAS — mantidas (chamador real ou único caminho):**

| Edge | Veredito | Evidência |
| --- | --- | --- |
| `audit-analytics` | VIVA | hook `useAuditAnalytics.ts` → `functions.invoke`; montado em `AdminAuditTrail.tsx` via `AuditAnalyticsPanel` (#255, 18/nov, pós-auditoria) |
| `attribution-calculator` | VIVA | único caminho funcional: `compute_attribution` com EXECUTE revogado de `authenticated` (só `service_role`) |
| `crm-automation-monitor` | VIVA | único escritor de `crm_automation_logs`; widget na home (`Index.tsx`) |
| `submit-signature` | VIVA | `PublicSignaturePage.tsx` |
| `mcp-server` | VIVA | `McpInstructionsCard.tsx` |

**Webhooks / crons externos — mantidas (consumo fora do repo):**

| Edge | Veredito | Evidência |
| --- | --- | --- |
| `bitrix24-webhook` | externa por design | assinatura/secret de integração |
| `evolution-bitrix-connector` | externa por design | 16 refs de secret; conector |
| `sequence-track` | possivelmente pixel público | endpoint público de tracking |
| `auto-rebatch-behavioral` | INCONCLUSIVO (cron externo) | valida `x-cron-key` |
| `health-aggregate` | INCONCLUSIVO (monitor/uptime) | índices nomeiam suas queries; endpoint público |

**Auxiliar — mantida (sem perda funcional):**

| Edge | Veredito | Evidência |
| --- | --- | --- |
| `win-loss-record-deal` | CONFIRMADO sem chamador, mas `win_loss_records` tem escritor alternativo (upsert `useWinLoss`) | não remover sem decisão de negócio |

**REVISÃO 17/12/2026 — as três "mortas" estão VIVAS e ligadas a tela:**

| Edge | Veredito anterior | Evidência que o refuta (estado atual da `main`) |
| --- | --- | --- |
| `enrich-contacts` | CONFIRMADO morta | `src/components/enrichment/ExternalSyncCard.tsx:24` invoca a edge; o card é renderizado em `src/pages/Enrichment.tsx:70`, e `/enrichment` é rota protegida em `src/app/AppRoutes.tsx:164` |
| `conversation-coaching-digest` | CONFIRMADO morta | `src/hooks/useConversationIntel.ts:346` invoca a edge em `useCoachingDigest`, consumido por `src/pages/ConversationIntelligence.tsx:18` |
| `detect-new-device` | CONFIRMADO sem chamador | `src/hooks/useAuth.tsx:309` invoca no fluxo de login (há teste de contrato em `src/hooks/__tests__/useAuth.test.tsx:216`) |

Nenhuma delas pode ser removida. O veredito anterior deu falso positivo porque a
auditoria buscou o nome da edge, e o consumo real acontece por
`supabase.functions.invoke(...)` dentro de hooks e componentes — caminho que não
aparece como string do nome da pasta da função em todos os casos, e cujo
componente hospedeiro pode ter sido montado depois da auditoria.

**Regra de remoção:** nada é apagado sem certeza absoluta (byte a byte) do destino
do chamador. Antes de declarar uma edge morta, é obrigatório rastrear o
`functions.invoke(<nome>)` até a rota ou o hook que o executa, e conferir `pg_cron`
em produção (`select command from cron.job`) — não basta procurar o nome solto.

## Regras de negócio — fonte

- `docs/contexto/regras/` (gerado automaticamente; não possui `manual/` —
  nenhuma regra humana registrada até 2026-11-13).

## Pendências registradas nesta rodada

1. **Persistência de insights de IA** — GAP FECHADO na #288 (edge
   `generate-insights` passou a gravar na tabela `insights`; antes só retornava
   o JSON ao front e perdia no refresh). Validar em produção. **Revisão
   17/12/2026 — validado, sem bug:** `public.insights` tem 0 linhas, mas isso é
   o comportamento correto, porque a edge só roda no clique do botão e não por
   cron (`src/pages/Insights.tsx:125`; há teste de contrato garantindo que a tela
   não dispara no pageview em `Insights.contract.test.tsx:62`). O insert está
   implementado em `supabase/functions/generate-insights/index.ts:205` com
   `service_role`, e as políticas de `public.insights` são as de dono (as 147
   policies `dormant_deny_all_*` ficam no schema `_dormant`, não em `public`).
2. **Baseline idempotente do preview** — #287 aberta (DDL, regra 8) para
   destravar o Supabase Preview pós-restauração das 607 migrations. **Revisão
   17/12/2026:** há migrations de baseline idempotente na `main`
   (`20260110000002_baseline_compat_idempotente.sql`), mas o PR #287 continua
   pendente de decisão.
3. **15 edges órfãs** — auditar chamadores externos (webhooks/crons) antes de
   remover ou documentar como mortas. **Revisão 17/12/2026:** ver a seção de
   revisão acima — as três classificadas como mortas têm chamador real e não
   podem ser removidas.
4. **Alerts dependabot (2 moderados, dev-deps)** — minimatch (via
   glob/eslint-plugin-sonarjs) e postcss-selector-parser (via
   @tailwindcss/typography). Fix exige major-bump de build-time; sem impacto
   em runtime. **Revisão 17/12/2026 — confirmado que não há fix seguro:**
   `npm audit --omit=dev` retorna **0 vulnerabilidades de produção** (todas as
   afetadas são `dev: true`). O advisory do `glob` pede `>= 14.0.6`, e a linha
   11.x não tem versão corrigida (vai de 11.1.0 direto para 12/15); quem puxa
   `glob@11` é o `workbox-build`, dev-dep do PWA. Subir `minimatch` por override
   resolveu só uma das ocorrências e manteve as demais apontando para 11.0.9.
   Conclusão: o risco real é **zero em runtime**; a correção exige aceitar o
   major do `workbox-build`/`dependency-cruiser`, o que é decisão de negócio,
   não de conveniência.
5. **`src/pages/admin/Observability.tsx`** — página sem rota (código morto ou
   rota faltante). **Revisão 17/12/2026 — RESOLVIDO:** a página está registrada
   em `src/app/lazyPages.tsx:3` (`AdminObservability`) e tem rota ativa em
   `src/app/AppRoutes.tsx:269` (`/admin/observabilidade`). O problema de rota
   conhecido da tabela do topo está desatualizado.