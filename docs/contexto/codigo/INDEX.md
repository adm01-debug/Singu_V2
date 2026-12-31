# Contexto do projeto para agentes de IA

GERADO AUTOMATICAMENTE por scripts/ai-context/gerar.mjs — não editar à mão; será sobrescrito.
Publicado em `docs/contexto/codigo/` na branch `contexto` (gerada, nunca abra PR dela) a cada push em `main` e a cada 10 minutos pelo workflow `contexto.yml`; índice único das três fontes em `docs/contexto/00-INDEX.md`. Gere local com `node scripts/ai-context/gerar.mjs`. Commit-base: `e9fc955f4478ac50fd1223b24fbfb38788d3519c` (2026-12-31T11:23:36-03:00).

## Como usar (leia antes de planejar ou executar qualquer tarefa)
1. **Tela/rota/menu** → `rotas.json` (url/vista/menu → arquivo → hooks → tabelas → edges; `rotas_http_backend` para APIs) e `modulos.json` (módulo inteiro + dependências entre módulos).
2. **Hook/serviço/lógica** → `hooks.json`, `logica.json` (quem usa, o que toca, se tem teste).
3. **Edge function / serverless** → `edge-functions.json` (verify_jwt, tabelas, env, quem chama, órfãs).
4. **Banco** → `banco.json` (colunas, RLS, policies, índices, FKs, triggers, cron jobs, buckets, drift migration×types, uso no código) — visão do código; para o banco vivo use o MCP.
5. **Antes de criar arquivo** → `convencoes.json` (onde ficam as coisas, nomenclatura, alias), `componentes.json` (nomes duplicados, órfãos), `grafo.json` (hubs, ciclos de import) e `grafo-graphify.json` (grafo por AST: comunidades, símbolos mais chamados, comunidade de cada arquivo).
6. **CI/scripts/deploy/env/integrações/permissões/flags** → `ferramentas.json` e `scripts.json`.
7. **Antes de abrir PR** → `testes.json` (o que tem e não tem teste, onde os testes ficam), `baseline.json` (alertas, TODOs, hotspots, últimos commits).
Os JSONs são grandes: filtre com `grep`/`jq` pelo caminho/arquivo/tabela da sua tarefa; não carregue tudo.

## Stack
- linguagens: TypeScript (2954), SQL (1591), Markdown (213), Shell (157), JavaScript (151), Python (83), JSON (27), YAML (20)
- linguagem_principal: TypeScript
- framework: React
- backend_http: n/d
- bundler: Vite
- roteador: react-router
- banco: Supabase
- testes: vitest, playwright
- ui: tailwind, radix/shadcn
- estado: react-query, zustand
- gerenciador_pacotes: npm
- node: n/d
- python: n/d
- deploy: vercel
- monorepo: n/d
- pastas_fonte: src

## Números
| item | qtd |
|---|---|
| arquivos_total | 5221 |
| arquivos_codigo | 3187 |
| linhas_codigo | 550029 |
| rotas | 162 |
| rotas_http_backend | 10 |
| vistas_por_id | 0 |
| itens_menu | 127 |
| modulos | 180 |
| componentes | 1312 |
| hooks | 530 |
| edge_functions | 122 |
| tabelas | 605 |
| migrations | 1351 |
| cron_jobs | 69 |
| testes | 583 |
| workflows | 14 |
| scripts | 357 |
| docs_md | 213 |

## Onde ficam as coisas
- telas: src/pages (158)
- componentes: src/components (1115), src/pages (188), src/app (4)
- hooks: src/hooks (502), src/components (17), src/stores (4)
- servicos_logica: src/lib (113), src/data (47), scripts/bitrix (17)
- testes: co-localizado (__tests__) (307), co-localizado (*.test) (197), outro (39)
- edge_functions: supabase/functions
- migrations: supabase/migrations
- scripts: scripts/migration (182), scripts/bitrix (17), scripts/conversas (16)
- docs: docs (45), (raiz) (17)
- nomenclatura: {"componentes":"PascalCase (95%)","hooks":"use + PascalCase","servicos":"camelCase (74%)","edge_functions":"kebab-case (99%)","tabelas":"snake_case (91%)"}
- instruções para agentes no repo: AGENTS.md, CLAUDE.md

## Módulos (menu → domínio)
| módulo | itens de menu | telas/rotas | arquivos | hooks locais | edges | tabelas |
|---|---|---|---|---|---|---|
| app | 0 | 0 | 5 | 1049 | 75 | 301 |
| components/abm | 0 | 0 | 9 | 19 | 3 | 6 |
| components/admin | 0 | 0 | 60 | 55 | 15 | 21 |
| components/agenda-documentos | 0 | 0 | 7 | 32 | 1 | 13 |
| components/analytics | 0 | 0 | 45 | 93 | 4 | 28 |
| components/auth | 0 | 0 | 5 | 5 | 1 | 3 |
| components/bi | 0 | 0 | 6 | 21 | 3 | 7 |
| components/cadencias-automacoes | 0 | 0 | 7 | 16 | 2 | 8 |
| components/carnegie | 0 | 0 | 14 | 1 | 0 | 0 |
| components/carteira | 0 | 0 | 7 | 15 | 1 | 1 |
| components/carteira-lote | 0 | 0 | 11 | 36 | 2 | 11 |
| components/companies | 0 | 0 | 8 | 18 | 2 | 2 |
| components/company-detail | 0 | 0 | 44 | 126 | 6 | 32 |
| components/contact-detail | 0 | 0 | 145 | 214 | 19 | 88 |
| components/contacts | 0 | 0 | 10 | 15 | 3 | 10 |
| components/conversation-intel | 0 | 0 | 11 | 13 | 3 | 5 |
| components/crm | 0 | 0 | 29 | 18 | 2 | 37 |
| components/customer-success | 0 | 0 | 14 | 19 | 1 | 6 |
| components/dashboard | 0 | 0 | 48 | 128 | 8 | 41 |
| components/deal-rooms | 0 | 0 | 9 | 22 | 4 | 8 |
| components/disc | 0 | 0 | 9 | 5 | 1 | 6 |
| components/enrichment | 0 | 0 | 12 | 26 | 5 | 16 |
| components/feedback | 0 | 0 | 11 | 8 | 1 | 1 |
| components/ficha-360 | 0 | 0 | 36 | 56 | 5 | 17 |
| components/forecasting | 0 | 0 | 9 | 15 | 2 | 6 |
| components/forms | 0 | 0 | 18 | 23 | 5 | 11 |
| components/gamification | 0 | 0 | 5 | 12 | 2 | 2 |
| components/intel | 0 | 0 | 34 | 13 | 2 | 4 |
| components/intelligence | 0 | 0 | 5 | 15 | 3 | 7 |
| components/intent | 0 | 0 | 5 | 11 | 3 | 4 |
| components/interactions | 0 | 0 | 44 | 47 | 6 | 17 |
| components/layout | 0 | 0 | 11 | 406 | 32 | 112 |
| components/lead-routing | 0 | 0 | 6 | 27 | 2 | 10 |
| components/lead-scoring | 0 | 0 | 14 | 19 | 2 | 7 |
| components/lux | 0 | 0 | 6 | 3 | 2 | 3 |
| components/marketing | 0 | 0 | 5 | 16 | 1 | 9 |
| components/modelos-webhooks | 0 | 0 | 5 | 10 | 1 | 5 |
| components/navigation | 0 | 0 | 12 | 406 | 32 | 112 |
| components/neuromarketing | 0 | 0 | 17 | 1 | 0 | 0 |
| components/nlp | 0 | 0 | 34 | 12 | 3 | 10 |
| components/notificacoes-eventos | 0 | 0 | 8 | 12 | 1 | 5 |
| components/onboarding | 0 | 0 | 8 | 5 | 1 | 3 |
| components/oportunidades | 0 | 0 | 8 | 13 | 1 | 6 |
| components/pipeline | 0 | 0 | 11 | 43 | 4 | 14 |
| components/playbooks | 0 | 0 | 6 | 14 | 1 | 4 |
| components/qualidade-cadastro | 0 | 0 | 11 | 20 | 2 | 9 |
| components/recalculos | 0 | 0 | 5 | 17 | 1 | 5 |
| components/relatorios-agendados | 0 | 0 | 6 | 13 | 1 | 5 |
| components/reports | 0 | 0 | 5 | 16 | 2 | 9 |
| components/revops | 0 | 0 | 6 | 12 | 2 | 4 |
| components/search | 0 | 0 | 12 | 13 | 6 | 7 |
| components/security | 0 | 0 | 14 | 12 | 1 | 8 |
| components/sequences | 0 | 0 | 7 | 8 | 2 | 8 |
| components/skeletons | 0 | 0 | 5 | 0 | 0 | 0 |
| components/stakeholders | 0 | 0 | 10 | 6 | 1 | 3 |
| components/triggers | 0 | 0 | 34 | 12 | 2 | 10 |
| components/ui | 0 | 0 | 71 | 13 | 1 | 2 |
| components/win-loss | 0 | 0 | 8 | 17 | 3 | 5 |
| data | 0 | 0 | 47 | 5 | 1 | 6 |
| domain | 0 | 0 | 9 | 1 | 1 | 1 |
| hooks | 0 | 0 | 521 | 1020 | 58 | 277 |
| hooks/voice | 0 | 0 | 9 | 2 | 0 | 0 |
| lib | 0 | 0 | 108 | 24 | 4 | 16 |
| pages | 113 | 151 | 149 | 1030 | 73 | 297 |
| pages/admin | 7 | 8 | 8 | 20 | 3 | 11 |
| pages/cadastro | 0 | 0 | 6 | 11 | 2 | 3 |
| pages/crm | 1 | 1 | 1 | 0 | 0 | 0 |
| pages/mapa | 0 | 0 | 5 | 5 | 2 | 4 |
| types | 0 | 0 | 28 | 0 | 0 | 0 |

## Rotas (url → arquivo)
- `/` [tela] → src/pages/Index.tsx (protegida)
- `/*` [tela] → src/pages/NotFound.tsx
- `/abm` [tela] → src/pages/ABM.tsx (protegida)
- `/abm/:id` [tela] → src/pages/ABMAccountDetail.tsx (protegida)
- `/abm/campanhas` [tela] → src/pages/ABMCampaigns.tsx (protegida)
- `/admin` [tela] → src/pages/AdminDashboard.tsx (protegida)
- `/admin/audit-trail` [tela] → src/pages/AdminAuditTrail.tsx (protegida)
- `/admin/automacoes` [tela] → src/pages/AdminAutomacoes.tsx (protegida)
- `/admin/barramento` [tela] → src/pages/AdminBarramento.tsx (protegida)
- `/admin/behavioral-regen-audit` [tela] → src/pages/admin/BehavioralRegenAudit.tsx (protegida)
- `/admin/carteira` [tela] → src/pages/AdminCarteira.tsx (protegida)
- `/admin/catalogo-rpc` [tela] → src/pages/AdminCatalogoRpc.tsx (protegida)
- `/admin/component-gallery` [tela] → src/pages/admin/ComponentGallery.tsx (protegida)
- `/admin/conexoes` [tela] → src/pages/AdminConexoes.tsx (protegida)
- `/admin/conexoes/logs` [tela] → src/pages/AdminConexoesLogs.tsx (protegida)
- `/admin/console-dados` [tela] → src/pages/AdminConsoleDados.tsx (protegida)
- `/admin/docs` [tela] → src/pages/DocsPage.tsx (protegida)
- `/admin/email-diagnostics` [tela] → src/pages/AdminEmailDiagnostics.tsx (protegida)
- `/admin/error-budget` [tela] → src/pages/admin/ErrorBudget.tsx (protegida)
- `/admin/error-logs` [tela] → src/pages/admin/ErrorLogs.tsx (protegida)
- `/admin/feature-flags` [tela] → src/pages/admin/FeatureFlagsPage.tsx (protegida)
- `/admin/field-mapping` [tela] → src/pages/AdminFieldMapping.tsx (protegida)
- `/admin/ia` [tela] → src/pages/GovernancaIA.tsx (protegida)
- `/admin/insight-feedback` [tela] → src/pages/admin/InsightFeedbackAnalytics.tsx (protegida)
- `/admin/knowledge-export` [tela] → src/pages/AdminKnowledgeExport.tsx (protegida)
- `/admin/lux-config` [tela] → src/pages/AdminLuxConfig.tsx (protegida)
- `/admin/observabilidade` [tela] → src/pages/admin/Observability.tsx (protegida)
- `/admin/permissions` [tela] → src/pages/PermissionsPage.tsx (protegida)
- `/admin/qualidade-cadastral` [tela] → src/pages/QualidadeCadastral.tsx (protegida)
- `/admin/readiness` [tela] → src/pages/AdminReadiness.tsx (protegida)
- `/admin/role-permissions` [tela] → src/pages/RolePermissionsPage.tsx (protegida)
- `/admin/roles` [tela] → src/pages/RolesPage.tsx (protegida)
- `/admin/schema-drift` [tela] → src/pages/AdminSchemaDrift.tsx (protegida)
- `/admin/secrets-management` [tela] → src/pages/AdminSecretsManagement.tsx (protegida)
- `/admin/seguranca` [tela] → src/pages/admin/AdminSegurancaPage.tsx (protegida)
- `/admin/sistema` [tela] → src/pages/AdminSistema.tsx (protegida)
- `/admin/telemetria` [tela] → src/pages/AdminTelemetria.tsx (protegida)
- `/admin/voice-diagnostics` [tela] → src/pages/AdminVoiceDiagnostics.tsx (protegida)
- `/admin/workspaces` [tela] → src/pages/Workspaces.tsx (protegida)
- `/agenda-documentos` [tela] → src/pages/AgendaDocumentos.tsx (protegida)
- `/analytics` [tela] → src/pages/Analytics.tsx (protegida)
- `/aprovacoes-follow-up` [tela] → src/pages/AprovacoesFollowUp.tsx (protegida)
- `/assistente` [tela] → src/pages/Assistente.tsx (protegida)
- `/auth` [tela] → src/pages/Auth.tsx
- `/automacoes` [tela] → src/pages/Automacoes.tsx (protegida)
- `/avaliacao-parceiros` [tela] → src/pages/AvaliacaoParceiros.tsx (protegida)
- `/bi` [tela] → src/pages/BIAvancado.tsx (protegida)
- `/biblioteca-relatorios` [tela] → src/pages/BibliotecaRelatorios.tsx (protegida)
- `/cadastro` [tela] → src/pages/Cadastro.tsx (protegida)
- `/cadencias-automacoes` [tela] → src/pages/CadenciasAutomacoes.tsx (protegida)
- `/calendario` [tela] → src/pages/Calendario.tsx (protegida)
- `/campanhas` [tela] → src/pages/Campanhas.tsx (protegida)
- `/carteira` [tela] → src/pages/Carteira.tsx (protegida)
- `/carteira-lote` [tela] → src/pages/CarteiraLote.tsx (protegida)
- `/central-notificacoes` [tela] → src/pages/CentralNotificacoes.tsx (protegida)
- `/clientes` [tela] → src/pages/Clientes.tsx (protegida)
- `/comissoes` [tela] → src/pages/Comissoes.tsx (protegida)
- `/configuracoes` [tela] → src/pages/Configuracoes.tsx (protegida)
- `/contatos` [tela] → src/pages/Contatos.tsx (protegida)
- `/contatos/:id` [tela] → src/pages/ContatoDetalhe.tsx (protegida)
- `/contatos/:id/ficha-360` [tela] → src/pages/Ficha360.tsx (protegida)
- `/conversation-intelligence` [tela] → src/pages/ConversationIntelligence.tsx (protegida)
- `/conversation-intelligence/setup` [tela] → src/pages/ConversationIntelligenceSetup.tsx (protegida)
- `/crm/copywriting` [tela] → src/pages/crm/CopywritingEnterprise.tsx (protegida)
- `/customer-success` [tela] → src/pages/CustomerSuccess.tsx (protegida)
- `/customer-success/account/:id` [tela] → src/pages/CustomerSuccessAccount.tsx (protegida)
- `/deal-rooms` [tela] → src/pages/DealRooms.tsx (protegida)
- `/deal-rooms/:id` [tela] → src/pages/DealRoomDetail.tsx (protegida)
- `/deduplicacao` [tela] → src/pages/Deduplicacao.tsx (protegida)
- `/design-system` [tela] → src/pages/DesignSystem.tsx
- `/documentos` [tela] → src/pages/Documentos.tsx (protegida)
- `/dr/:token` [tela] → src/pages/PublicDealRoom.tsx
- `/embed/dashboard/:id` [tela] → src/pages/EmbedDashboard.tsx (protegida)
- `/empresas` [tela] → src/pages/Empresas.tsx (protegida)
- `/empresas/:companyId/analytics` [tela] → src/pages/CompanyProfileAnalytics.tsx (protegida)
- `/empresas/:id` [tela] → src/pages/EmpresaDetalhe.tsx (protegida)
- `/empresas/lixeira` [tela] → src/pages/EmpresasLixeira.tsx (protegida)
- `/enrichment` [tela] → src/pages/Enrichment.tsx (protegida)
- `/erp` [tela] → src/pages/ErpViewer.tsx (protegida)
- `/eventos` [tela] → src/pages/EventosCliente.tsx (protegida)
- `/exportacoes` [tela] → src/pages/Exportacoes.tsx (protegida)
- `/f/:slug` [tela] → src/pages/PublicForm.tsx
- `/ficha-360/:id` [tela] → **ARQUIVO NÃO RESOLVIDO** (protegida)
- `/fila-ic` [tela] → src/pages/FilaInteligenciaComercial.tsx (protegida)
- `/fila-revisao` [tela] → src/pages/FilaRevisao.tsx (protegida)
- `/forecasting` [tela] → src/pages/Forecasting.tsx (protegida)
- `/forecasting/setup` [tela] → src/pages/ForecastingSetup.tsx (protegida)
- `/funil-vendas` [tela] → src/pages/FunilVendas.tsx (protegida)
- `/grupos-economicos` [tela] → src/pages/GruposEconomicos.tsx (protegida)
- `/historico` [tela] → src/pages/Historico.tsx (protegida)
- `/inbox` [tela] → src/pages/Inbox.tsx (protegida)
- `/insights` [tela] → src/pages/Insights.tsx (protegida)
- `/inteligencia-ramos` [tela] → src/pages/InteligenciaRamos.tsx (protegida)
- `/intelligence` [tela] → src/pages/Intelligence.tsx (protegida)
- `/intelligence/auditoria` [tela] → src/pages/RecommendationAudit.tsx (protegida)
- `/intelligence/relacionamento/auditoria` [tela] → src/pages/CRMRelationshipAuditPage.tsx (protegida)
- `/intent` [tela] → src/pages/Intent.tsx (protegida)
- `/intent/setup` [tela] → src/pages/IntentSetup.tsx (protegida)
- `/interacoes` [tela] → src/pages/Interacoes.tsx (protegida)
- `/knowledge-base` [tela] → src/pages/KnowledgeBase.tsx (protegida)
- `/landing-pages` [tela] → src/pages/LandingPages.tsx (protegida)
- `/lead-scoring` [tela] → src/pages/LeadScoring.tsx (protegida)
- `/lead-scoring/automations` [tela] → src/pages/LeadScoringAutomations.tsx (protegida)
- `/lead-scoring/config` [tela] → src/pages/LeadScoringConfig.tsx (protegida)
- `/leads` [tela] → src/pages/Leads.tsx (protegida)
- `/lm/:slug` [tela] → src/pages/PublicLeadMagnet.tsx
- `/lp/:slug` [tela] → src/pages/PublicLandingPage.tsx
- `/mapa-empresas` [tela] → src/pages/MapaEmpresas.tsx (protegida)
- `/marketing` [tela] → src/pages/MarketingHub.tsx (protegida)
- `/marketing/forms/:id` [tela] → src/pages/MarketingFormDetail.tsx (protegida)
- `/marketing/lead-magnets/:id` [tela] → src/pages/MarketingMagnetDetail.tsx (protegida)
- `/metas` [tela] → src/pages/Metas.tsx (protegida)
- `/meu-dia` [tela] → src/pages/MeuDia.tsx (protegida)
- `/minha-carteira` [tela] → src/pages/MinhaCarteira.tsx (protegida)
- `/modelos-webhooks` [tela] → src/pages/ModelosWebhooks.tsx (protegida)
- `/network` [tela] → src/pages/Network.tsx (protegida)
- `/nlp-analytics` [tela] → src/pages/NLPAnalytics.tsx (protegida)
- `/notificacoes` [tela] → src/pages/Notificacoes.tsx (protegida)
- `/notificacoes/configuracoes` [tela] → src/pages/NotificacoesConfig.tsx (protegida)
- `/novidades-produtos` [tela] → src/pages/NovidadesProdutos.tsx (protegida)
- `/nps` [tela] → src/pages/NPS.tsx (protegida)
- `/nurturing` [tela] → src/pages/Nurturing.tsx (protegida)
- `/onboarding` [tela] → src/pages/Onboarding.tsx (protegida)
- `/oportunidades` [tela] → src/pages/Oportunidades.tsx (protegida)
- `/parceiros` [tela] → src/pages/Parceiros.tsx (protegida)
- `/parceiros-rotinas` [tela] → src/pages/ParceirosRotinas.tsx (protegida)
- `/perfis-comportamentais` [tela] → src/pages/PerfisComportamentais.tsx (protegida)
- `/performance` [tela] → src/pages/Performance.tsx (protegida)
- `/pipeline` [tela] → src/pages/Pipeline.tsx (protegida)
- `/playbooks` [tela] → src/pages/Playbooks.tsx (protegida)
- `/playbooks/:id` [tela] → src/pages/PlaybookDetail.tsx (protegida)
- `/playbooks/:id/edit` [tela] → src/pages/PlaybookForm.tsx (protegida)
- `/playbooks/battle-cards/:id` [tela] → src/pages/BattleCardDetail.tsx (protegida)
- `/playbooks/battle-cards/:id/edit` [tela] → src/pages/BattleCardForm.tsx (protegida)
- `/playbooks/battle-cards/new` [tela] → src/pages/BattleCardForm.tsx (protegida)
- `/playbooks/new` [tela] → src/pages/PlaybookForm.tsx (protegida)
- `/qualidade-cadastro` [tela] → src/pages/QualidadeCadastro.tsx (protegida)
- `/recalculos` [tela] → src/pages/Recalculos.tsx (protegida)
- `/relatorio/:id` [tela] → src/pages/RelatorioContato.tsx (protegida)
- `/relatorios-agendados` [tela] → src/pages/RelatoriosAgendados.tsx (protegida)
- `/relatorios-customizaveis` [tela] → src/pages/CustomReports.tsx (protegida)
- `/report-builder` [tela] → src/pages/ReportBuilder.tsx (protegida)
- `/reset-password` [tela] → src/pages/ResetPassword.tsx
- `/revops` [tela] → src/pages/RevOps.tsx (protegida)
- `/rodizio` [tela] → src/pages/Rodizio.tsx (protegida)
- `/rodizio-acoes` [tela] → src/pages/RodizioAcoes.tsx (protegida)
- `/seguranca` [tela] → src/pages/Security.tsx (protegida)
- `/sequencias` [tela] → src/pages/Sequencias.tsx (protegida)
- `/signature/:token` [tela] → src/pages/PublicSignaturePage.tsx
- `/sms-marketing` [tela] → src/pages/SmsMarketing.tsx (protegida)
- `/sso/callback` [tela] → src/pages/SSOCallbackPage.tsx
- `/status` [tela] → src/pages/StatusPage.tsx
- `/suporte` [tela] → src/pages/Suporte.tsx (protegida)
- `/survey/:token` [tela] → src/pages/PublicSurvey.tsx
- `/tarefas` [tela] → src/pages/Tarefas.tsx (protegida)
- `/tarefas-vendas` [tela] → src/pages/TarefasVendas.tsx (protegida)
- `/territorios` [tela] → src/pages/Territorios.tsx (protegida)
- `/territory-optimization` [tela] → src/pages/TerritoryOptimization.tsx (protegida)
- `/whatsapp` [redirect] → **ARQUIVO NÃO RESOLVIDO** (protegida)
- `/whatsapp/importar` [tela] → src/pages/WhatsAppImport.tsx (protegida)
- `/win-loss` [tela] → src/pages/WinLoss.tsx (protegida)
- `/win-loss/setup` [tela] → src/pages/WinLossSetup.tsx (protegida)

## Rotas HTTP de backend
- `GET /{t}` → scripts/ai-context/cenarios.mjs
- `GET /a` → scripts/ai-context/cenarios.mjs
- `GET /a` → scripts/ai-context/cenarios.mjs
- `POST /b` → scripts/ai-context/cenarios.mjs
- `POST /b` → scripts/ai-context/cenarios.mjs
- `DELETE /c` → scripts/ai-context/cenarios.mjs
- `PUT /d` → scripts/ai-context/cenarios.mjs
- `GET /u` → scripts/ai-context/cenarios.mjs
- `GET /users` → scripts/ai-context/cenarios.mjs
- `POST /users/:id` → scripts/ai-context/cenarios.mjs

## Vistas por id (menu/ViewRouter → arquivo)
- (nenhum)

## Edge functions
- `abm-account-scorer` — tabelas: abm_accounts, abm_buying_committee, deals, interactions; chamada por 1 arquivo(s) do front, por SQL/cron
- `abm-whitespace-analyzer` — tabelas: abm_accounts, abm_buying_committee, abm_whitespace_opportunities; chamada por 1 arquivo(s) do front
- `ai-assistant` — tabelas: ai_chat_messages, ai_chat_threads, companies, contacts; chamada por 1 arquivo(s) do front
- `ai-email-refine` — tabelas: -; chamada por 1 arquivo(s) do front
- `ai-suggest-mapping` — tabelas: -; chamada por 1 arquivo(s) do front
- `ai-writing-assistant` — tabelas: -; chamada por 2 arquivo(s) do front
- `ask-crm` — tabelas: user_roles; chamada por 1 arquivo(s) do front
- `attribution-calculator` — tabelas: -; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `audit-analytics` — tabelas: audit_log; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `auto-rebatch-behavioral` (verify_jwt=false) — tabelas: behavioral_insight_feedback, contact_analytical_profiles; chamada por 0 arquivo(s) do front
- `auto-regen-behavioral-profiles` (verify_jwt=false) — tabelas: behavioral_profile_regen_queue, system_alerts; chamada por 0 arquivo(s) do front
- `automation-runner` (verify_jwt=false) — tabelas: automation_rules, contacts, tasks; chamada por 1 arquivo(s) do front, por SQL/cron
- `bulk-revalidate` — tabelas: contacts, validation_queue; chamada por 1 arquivo(s) do front
- `carteira-admin` — tabelas: -; chamada por 2 arquivo(s) do front
- `check-health-alerts` (verify_jwt=false) — tabelas: contacts, health_alert_settings, health_alerts, interactions, notifications, profiles; chamada por 1 arquivo(s) do front, por SQL/cron
- `check-notifications` (verify_jwt=false) — tabelas: contact_relatives, contacts, insights, interactions, life_events; chamada por 0 arquivo(s) do front, por SQL/cron
- `clear-must-reset-flag` — tabelas: migration_password_reset_log; chamada por 1 arquivo(s) do front
- `client-notifications` (verify_jwt=false) — tabelas: alerts, contacts, interactions, life_events, purchase_history; chamada por 0 arquivo(s) do front, por SQL/cron
- `comissoes-gestao` — tabelas: commissions, deals, profiles, user_roles; chamada por 1 arquivo(s) do front
- `connection-anomaly-detector` — tabelas: connection_anomalies, incoming_webhook_logs, incoming_webhooks; chamada por 1 arquivo(s) do front, por SQL/cron
- `connection-introspect` — tabelas: connection_configs, information_schema.columns, information_schema.tables; chamada por 1 arquivo(s) do front
- `connection-tester` — tabelas: connection_configs, connection_test_logs; chamada por 1 arquivo(s) do front
- `conversation-analyzer` — tabelas: conversation_analyses, conversation_topics_catalog, interactions, reframing_analysis, suggested_life_events; chamada por 2 arquivo(s) do front
- `conversation-coaching-digest` — tabelas: conversation_analyses; chamada por 1 arquivo(s) do front
- `conversational-search` — tabelas: conversational_search_cache; chamada por 1 arquivo(s) do front
- `coop003-executor` (verify_jwt=false) — tabelas: -; chamada por 0 arquivo(s) do front
- `coop004-pacs-report` (verify_jwt=false) — tabelas: companies; chamada por 0 arquivo(s) do front
- `crm-automation-monitor` — tabelas: contacts, crm_automation_logs; chamada por 0 arquivo(s) do front
- `cs-health-recalc` (verify_jwt=false) — tabelas: alerts, cs_accounts, cs_health_signals; chamada por 0 arquivo(s) do front, por SQL/cron
- `deal-room-buyer-view` (verify_jwt=false) — tabelas: -; chamada por 1 arquivo(s) do front
- `deal-room-health` — tabelas: deal_room_milestones, deal_room_stakeholders, deal_rooms; chamada por 1 arquivo(s) do front
- `deal-room-share` — tabelas: deal_rooms; chamada por 1 arquivo(s) do front
- `demand-forecast` — tabelas: interactions; chamada por 1 arquivo(s) do front
- `detect-churn-risk` — tabelas: churn_risk_scores, contacts, interactions; chamada por 1 arquivo(s) do front
- `detect-new-device` — tabelas: access_security_settings, device_login_notifications, notifications, user_known_devices; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `disc-analyzer` — tabelas: contacts, disc_analysis_history, disc_communication_logs; chamada por 3 arquivo(s) do front
- `dual-write-proxy` (verify_jwt=false) — tabelas: feature_flags; chamada por 0 arquivo(s) do front
- `elevenlabs-scribe-token` — tabelas: -; chamada por 1 arquivo(s) do front
- `elevenlabs-tts` — tabelas: -; chamada por 1 arquivo(s) do front
- `email-finder` — tabelas: email_finder_results; chamada por 1 arquivo(s) do front
- `email-pipeline-health` — tabelas: -; chamada por 1 arquivo(s) do front
- `email-thread-summary` — tabelas: email_thread_summaries, interactions; chamada por 1 arquivo(s) do front
- `email-verifier` — tabelas: email_verifications; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `enrich-contacts` — tabelas: contacts; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `enrichlayer-linkedin` — tabelas: social_profiles; chamada por 1 arquivo(s) do front
- `error-budget` — tabelas: system_alerts, system_health_snapshots; chamada por 1 arquivo(s) do front
- `eventos-despachante` (verify_jwt=false) — tabelas: -; chamada por 0 arquivo(s) do front, por SQL/cron
- `eventos-inbox` (verify_jwt=false) — tabelas: -; chamada por 1 arquivo(s) do front, por SQL/cron
- `evolution-api` — tabelas: -; chamada por 0 arquivo(s) do front
- `evolution-webhook` (verify_jwt=false) — tabelas: call_logs, companies, contacts, evolution_webhook_dlq, interactions, whatsapp_ingestion_logs, whatsapp_instances, whatsapp_messages; chamada por 0 arquivo(s) do front
- `external-data` — tabelas: external_data_audit_log, query_telemetry; chamada por 3 arquivo(s) do front
- `ficha360-conversation-summary` — tabelas: ficha360_conversation_summaries; chamada por 1 arquivo(s) do front
- `firecrawl-scrape` — tabelas: -; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `forecast-analyzer` — tabelas: deal_forecasts, forecast_quota_settings; chamada por 1 arquivo(s) do front
- `forecast-narrative` — tabelas: deal_forecasts, forecast_periods; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `forecast-snapshot-cron` (verify_jwt=false) — tabelas: deal_forecasts, forecast_periods, forecast_snapshots; chamada por 0 arquivo(s) do front, por SQL/cron
- `form-submit-handler` (verify_jwt=false) — tabelas: -; chamada por 1 arquivo(s) do front
- `generate-behavioral-profile` (verify_jwt=false) — tabelas: behavioral_insight_feedback, call_logs, contacts, interactions, whatsapp_messages; chamada por 1 arquivo(s) do front
- `generate-insights` — tabelas: insights; chamada por 1 arquivo(s) do front
- `generate-offer-suggestions` — tabelas: contact_analytical_profiles, contacts, interactions, offer_suggestions, products, purchase_history, social_behavior_analysis, social_insights; chamada por 1 arquivo(s) do front
- `get-signature` (verify_jwt=false) — tabelas: document_signatures, document_views; chamada por 0 arquivo(s) do front
- `health` — tabelas: companies, profiles; chamada por 1 arquivo(s) do front
- `health-aggregate` — tabelas: alerts, companies, connection_configs, connection_test_logs, email_logs, incoming_webhook_logs, profiles; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `incoming-webhook` (verify_jwt=false) — tabelas: incoming_webhook_dlq, incoming_webhook_logs, incoming_webhook_nonces, incoming_webhooks; chamada por 1 arquivo(s) do front
- `intent-aggregator` — tabelas: intent_scores, intent_signals; chamada por 1 arquivo(s) do front, por SQL/cron
- `intent-pixel-snippet` (verify_jwt=false) — tabelas: -; chamada por 1 arquivo(s) do front
- `intent-tracker` (verify_jwt=false) — tabelas: contacts, intent_signals, intent_tracking_pixels; chamada por 0 arquivo(s) do front
- `lead-score-cron` (verify_jwt=false) — tabelas: interactions, lead_score_recompute_queue; chamada por 0 arquivo(s) do front, por SQL/cron
- `lead-score-threshold-runner` — tabelas: alerts, contacts, lead_score_threshold_automations, lead_score_threshold_log, tasks; chamada por 0 arquivo(s) do front
- `lead-scorer` — tabelas: contacts, intent_signals, interactions, lead_score_config, lead_score_recompute_queue, lead_score_rules, lead_score_thresholds, lead_scores; chamada por 1 arquivo(s) do front
- `lux-trigger` — tabelas: lux_intelligence, lux_webhook_config; chamada por 1 arquivo(s) do front
- `lux-webhook` (verify_jwt=false) — tabelas: contacts, lux_intelligence; chamada por 0 arquivo(s) do front
- `mcp-server` (verify_jwt=false) — tabelas: companies, connection_configs, contacts, deals, intent_scores, interactions, mcp_tool_calls; chamada por 0 arquivo(s) do front
- `meeting-summary` — tabelas: interactions, meeting_summaries; chamada por 1 arquivo(s) do front
- `mql-evaluator` (verify_jwt=false) — tabelas: lead_scores, mql_classifications, mql_criteria; chamada por 0 arquivo(s) do front, por SQL/cron
- `next-best-action` — tabelas: contact_analytical_profiles, contact_next_actions, contacts, interactions, neuro_behavioral_history, whatsapp_messages; chamada por 1 arquivo(s) do front
- `nlp-analyzer` — tabelas: companies, contacts, emotional_states_history, interactions, metaprogram_analysis, vak_analysis_history; chamada por 2 arquivo(s) do front
- `nurturing-runner` (verify_jwt=false) — tabelas: contact_phones, contacts, interactions, nurturing_executions, nurturing_workflows, tasks; chamada por 1 arquivo(s) do front, por SQL/cron
- `objection-context-summary` — tabelas: interactions; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `objection-handler` — tabelas: contact_behavior, contact_objection_scripts, contact_personality, contacts, crm_objection_intelligence; chamada por 1 arquivo(s) do front
- `phone-validator` — tabelas: phone_validations; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `playbook-generator` — tabelas: sales_playbooks; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `playbook-recommender` — tabelas: battle_cards, sales_playbooks; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `process-behavioral-regen-queue` (verify_jwt=false) — tabelas: behavioral_profile_regen_queue; chamada por 0 arquivo(s) do front, por SQL/cron
- `process-evolution-dlq` (verify_jwt=false) — tabelas: evolution_webhook_dlq; chamada por 0 arquivo(s) do front, por SQL/cron
- `process-webhook-dlq` (verify_jwt=false) — tabelas: incoming_webhook_dlq, incoming_webhooks; chamada por 1 arquivo(s) do front, por SQL/cron
- `relatorios-agendados` (verify_jwt=false) — tabelas: custom_reports; chamada por 0 arquivo(s) do front, por SQL/cron
- `retry-behavioral-profile` (verify_jwt=false) — tabelas: behavioral_profile_regen_queue; chamada por 1 arquivo(s) do front
- `revops-snapshot-builder` (verify_jwt=false) — tabelas: contacts, deal_forecasts, mql_classifications, revops_alerts, revops_snapshots; chamada por 1 arquivo(s) do front, por SQL/cron
- `rfm-analyzer` — tabelas: contacts, interactions, purchase_history; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `semantic-search` — tabelas: semantic_search_cache; chamada por 1 arquivo(s) do front
- `send-push-notification` — tabelas: notification_preferences, notifications, push_subscriptions; chamada por 0 arquivo(s) do front
- `send-signature-email` — tabelas: document_signatures; chamada por 1 arquivo(s) do front
- `send-sms-campaign` (verify_jwt=false) — tabelas: contacts, sms_campaign_recipients, sms_campaigns, sms_opt_outs; chamada por 1 arquivo(s) do front
- `send-survey` (verify_jwt=false) — tabelas: contacts, csat_surveys, whatsapp_instances; chamada por 0 arquivo(s) do front
- `send-transactional-email` — tabelas: -; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `sequence-processor` (verify_jwt=false) — tabelas: attribution_touchpoints, contacts, sequence_email_reservations, sequence_enrollments, sequence_events, sequence_send_log, sequence_steps, sequences; chamada por 1 arquivo(s) do front, por SQL/cron
- `sequence-track` (verify_jwt=false) — tabelas: sequence_events, sequence_send_log; chamada por 0 arquivo(s) do front
- `sistema-admin` — tabelas: -; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `smart-notify` (verify_jwt=false) — tabelas: contact_automation_settings, contact_next_actions, notification_logs, profiles, smart_notifications, user_roles; chamada por 1 arquivo(s) do front, por SQL/cron
- `smart-reminders` — tabelas: contact_automation_settings, contact_next_actions, contacts, interactions, life_events; chamada por 1 arquivo(s) do front
- `social-behavior-analyzer` — tabelas: contact_analytical_profiles, contacts, interactions, social_behavior_analysis, social_profiles; chamada por 0 arquivo(s) do front
- `social-events-detector` (verify_jwt=false) — tabelas: contacts, notifications, social_life_events, social_profiles, social_scraping_schedule; chamada por 1 arquivo(s) do front
- `social-profile-scraper` — tabelas: social_life_events, social_profiles, social_scraping_schedule, suggested_rapport_intel; chamada por 2 arquivo(s) do front
- `submit-signature` (verify_jwt=false) — tabelas: document_signatures; chamada por 0 arquivo(s) do front
- `suggest-next-action` — tabelas: contact_predictive_roadmap, contacts, interactions; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `sync-product-catalog` (verify_jwt=false) — tabelas: products; chamada por 0 arquivo(s) do front, por SQL/cron
- `sync-social-interests` (verify_jwt=false) — tabelas: contacts, interactions, psychographic_audit_log, social_behavior_analysis, social_sync_queue; chamada por 1 arquivo(s) do front, por SQL/cron
- `system-health` (verify_jwt=false) — tabelas: alerts, companies, connection_configs, connection_test_logs, email_logs, incoming_webhook_logs, profiles, system_health_snapshots; chamada por 2 arquivo(s) do front
- `template-success-notifications` (verify_jwt=false) — tabelas: alerts, contacts, favorite_templates, profiles, push_subscriptions, trigger_usage_history; chamada por 1 arquivo(s) do front, por SQL/cron
- `territory-optimization` — tabelas: sales_team_members; chamada por 1 arquivo(s) do front
- `validate-access` — tabelas: access_blocked_log, access_security_settings, geo_allowed_countries, ip_whitelist; chamada por 1 arquivo(s) do front
- `validation-queue-worker` (verify_jwt=false) — tabelas: validation_queue; chamada por 1 arquivo(s) do front, por SQL/cron
- `visual-search` — tabelas: -; chamada por 1 arquivo(s) do front
- `voice-agent` — tabelas: -; chamada por 1 arquivo(s) do front
- `voice-ai-health` — tabelas: -; chamada por 1 arquivo(s) do front
- `voice-to-text` — tabelas: interactions, whatsapp_messages; chamada por 2 arquivo(s) do front
- `weekly-digest` (verify_jwt=false) — tabelas: contacts, interactions, profiles, weekly_report_settings, weekly_reports; chamada por 1 arquivo(s) do front, por SQL/cron
- `whatsapp-import` — tabelas: companies, contacts, whatsapp_ingestion_logs, whatsapp_messages, whatsapp_transcriptions; chamada por 0 arquivo(s) do front — **ÓRFÃ**
- `win-loss-analyzer` — tabelas: win_loss_insights, win_loss_records; chamada por 1 arquivo(s) do front
- `win-loss-record-deal` — tabelas: win_loss_records; chamada por 1 arquivo(s) do front
- `zapp-messages-sync` (verify_jwt=false) — tabelas: contacts, messages, whatsapp_sync_cursor; chamada por 0 arquivo(s) do front, por SQL/cron

## Cron jobs (pg_cron / vercel)
- `ai-gateway-alerts-eval` */5 * * * * (20260723152932_9ebcb761-6420-4de9-8bed-a2faa40d9998.sql)
- `ai-gateway-metrics-drop-old` 0 4 * * 0 (20260723154109_ad0a12c4-62a1-4a6a-928e-686b828d2fe1.sql)
- `ai-gateway-metrics-ensure-partition` 15 3 * * * (20260723154109_ad0a12c4-62a1-4a6a-928e-686b828d2fe1.sql)
- `apply-data-retention-daily` 15 3 * * * (20260723112943_04c3b77d-d9d6-4d99-bbf5-3840c2f21707.sql)
- `auto_resolve_ai_gateway_alerts` 2-59/5 * * * * (20260723153336_b3712da2-293a-4171-a31a-fc96c83b4051.sql)
- `capture-degraded-rpc-plans` */15 * * * * (20260726144422_a6bd4ac3-10b1-4e7d-a630-5e05b9b2da19.sql)
- `check-contact-health-daily` 0 0 * * * (20261111233000_reagenda_rotinas_sql_e_rpc_nurturing.sql)
- `cleanup_cron_job_run_details_daily` 37 4 * * * (20261108190000_cron_job_run_details_retention.sql)
- `cleanup_rpc_perf_samples_daily` 15 3 * * * (20260723154748_e54bdf5c-194f-4d5a-b5af-46c786cfc8ac.sql)
- `cleanup-simulated-alerts-weekly` 0 3 * * 0 (20261111233000_reagenda_rotinas_sql_e_rpc_nurturing.sql)
- `mtta-auto-ack-heartbeat-watchdog` */30 * * * * (20261111233000_reagenda_rotinas_sql_e_rpc_nurturing.sql)
- `mtta-sla-breach-auto-ack-hourly` 7 * * * * (20261111233000_reagenda_rotinas_sql_e_rpc_nurturing.sql)
- `rate-limit-windows-gc` */15 * * * * (20261205190000_rate_limit_persistente.sql)
- `revalidate-stale-emails` 0 4 * * * (20261111233000_reagenda_rotinas_sql_e_rpc_nurturing.sql)
- `revalidate-stale-phones` 30 4 * * * (20260417120721_823eaa43-3b8a-4ea7-a046-ad763d7c5f03.sql)
- `singu-carrier-daily-check` 45 4 * * * (20261213223000_agenda_crons_homologacao_parceiros.sql)
- `singu-carteira-alertas` 40 7 * * * (20261206220200_carteira_alertas_saida_e_primeiro_contato.sql)
- `singu-carteira-protecoes` 20 7 * * * (20261206210300_carteira_20_protegidas.sql)
- `singu-carteira-validacao-ic` 30 7 * * * (20261206210500_empresa_nova_vendedor_validacao_ic.sql)
- `singu-edge-abm-account-scorer` 42 * * * * → edge abm-account-scorer (20261214010000_cron_intent_abm.sql)
- `singu-edge-automation-runner` 7-59/30 * * * * → edge automation-runner (20261205181000_cron_automation_runner.sql)
- `singu-edge-check-health-alerts` 17 * * * * → edge check-health-alerts (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-check-notifications` 7 * * * * → edge check-notifications (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-client-notifications` 3 11 * * * → edge client-notifications (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-connection-anomaly-detector` 27 */6 * * * → edge connection-anomaly-detector (20261214010000_cron_intent_abm.sql)
- `singu-edge-cs-health-recalc` 40 5 * * * → edge cs-health-recalc (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-forecast-snapshot-cron` 10 6 * * * → edge forecast-snapshot-cron (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-intent-aggregator` 12 * * * * → edge intent-aggregator (20261214010000_cron_intent_abm.sql)
- `singu-edge-lead-score-cron` 20 5 * * * → edge lead-score-cron (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-mql-evaluator` 27 * * * * → edge mql-evaluator (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-nurturing-runner` 4-59/15 * * * * → edge nurturing-runner (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-process-behavioral-regen-queue` */5 * * * * → edge process-behavioral-regen-queue (20261207090000_historico_whatsapp_zapp_web.sql)
- `singu-edge-process-evolution-dlq` 3-59/5 * * * * → edge process-evolution-dlq (20261222120200_fila_ingestao_evolution_dlq.sql)
- `singu-edge-process-webhook-dlq` 1-59/5 * * * * → edge process-webhook-dlq (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-revops-snapshot-builder` 0 4 * * * → edge revops-snapshot-builder (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-sequence-processor` 2-59/5 * * * * → edge sequence-processor (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-smart-notify` 0 */4 * * * → edge smart-notify (20261204004500_cron_smart_notify_canonico.sql)
- `singu-edge-sync-product-catalog` 17 5 * * * → edge sync-product-catalog (20261217210000_cron_sync_product_catalog.sql)
- `singu-edge-template-success-notifications` 13 12 * * * → edge template-success-notifications (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-validation-queue-worker` */5 * * * * → edge validation-queue-worker (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-weekly-digest` 23 11 * * 1 → edge weekly-digest (20261111210500_agenda_edge_functions_cron.sql)
- `singu-edge-zapp-messages-sync` */3 * * * * → edge zapp-messages-sync (20261207090000_historico_whatsapp_zapp_web.sql)
- `singu-eventos-despachante-1min` * * * * * → edge eventos-despachante (20261213231500_barramento_kit_0155_despachante.sql)
- `singu-generate-auto-alerts-daily` 20 7 * * * (20261214000006_cron_geracao_alertas_crm.sql)
- `singu-generate-daily-alerts-crm` 30 7 * * * → edge intent-aggregator (20261214000007_dedupe_e_cron_generate_daily_alerts.sql)
- `singu-generate-smart-alerts-daily` 10 7 * * * (20261214000006_cron_geracao_alertas_crm.sql)
- `singu-leads-prazos` */15 11-21 * * 1-5 (20261231220000_entrada_de_leads.sql)
- `singu-relatorios-agendados-diario` 17 6 * * * → edge relatorios-agendados (20261213185500_cron_relatorios_agendados.sql)
- `singu-reporting-kpis-diario` 50 3 * * * (20261216200000_lote2_auditoria_alertas_acesso_kpis.sql)
- `singu-rodizio-bloqueios` 10 7 * * * (20260924213115_t213_rodizio_pg_cron_jobs.sql)
- `singu-rodizio-closer` 0 6 * * 1 (20260924213115_t213_rodizio_pg_cron_jobs.sql)
- `singu-rodizio-sdr` 10 6 * * 1 (20260924213115_t213_rodizio_pg_cron_jobs.sql)
- `singu-rodizio-segmentar` 0 1 * * * (20260924213115_t213_rodizio_pg_cron_jobs.sql)
- `singu-social-dispatch` */5 * * * * (20261125190000_social_sync_automatico_enqueue_dispatch.sql)
- `singu-social-enqueue-daily` 0 5 * * * (20261125190000_social_sync_automatico_enqueue_dispatch.sql)
- `singu-social-requeue-stuck` 25 * * * * (20261125190000_social_sync_automatico_enqueue_dispatch.sql)
- `singu-supplier-daily-check` 50 4 * * * (20261213223000_agenda_crons_homologacao_parceiros.sql)
- `smart-notify-automation` 0 */4 * * * → edge smart-notify (20260512105729_9e0ffd45-400f-45c7-b371-7437029a5de3.sql)
- `vendas-metricas-categoria-diario` 22 3 * * * (20261209174600_vendas_desempenho_e_historico_do_negocio.sql)
- `zapp-cleanup-expired-media` 0 5 * * * (20260408200316_zapp_history_10_pg_cron_jobs.sql)
- `zapp-curate-training-dataset` 0 4 * * 0 (20260408200316_zapp_history_10_pg_cron_jobs.sql)
- `zapp-embed-pending-messages` */30 * * * * (20260408200316_zapp_history_10_pg_cron_jobs.sql)
- `zapp-gc-zombie-messages` */15 * * * * (20260409232926_zapp_history_audit_fix_17_gc_zombies.sql)
- `zapp-generate-daily-summaries` 0 2 * * * (20260408200316_zapp_history_10_pg_cron_jobs.sql)
- `zapp-process-pending-media` */15 * * * * (20260408200316_zapp_history_10_pg_cron_jobs.sql)
- `zapp-reconcile-nlp` * * * * * (20260409135739_zapp_history_56_faster_reconcile.sql)
- `zapp-reconcile-nlp-30s` * * * * * (20260409135739_zapp_history_56_faster_reconcile.sql)
- `zapp-refresh-contact-stats` 0 3 * * * (20260408200918_zapp_history_14_contact_stats_mat_view.sql)
- `zapp-sync-pending-summaries` 30 * * * * (20260408200316_zapp_history_10_pg_cron_jobs.sql)

## Integrações externas
- SDKs: ElevenLabs, Supabase, react-query, zod
- hosts mais citados: ai.gateway.lovable.dev, singu-v2.vercel.app, x.supabase.co, api.elevenlabs.io, canonical.supabase.co, x.com, example.test, api-inference.huggingface.co, exemplo.com, example.invalid, exemplo.invalid, test.supabase.co, api.exemplo.com, api.firecrawl.dev, api.lovable.dev
- webhooks recebidos: auto-rebatch-behavioral, auto-regen-behavioral-profiles, automation-runner, check-health-alerts, check-notifications, client-notifications, coop003-executor, coop004-pacs-report, cs-health-recalc, deal-room-buyer-view, dual-write-proxy, eventos-despachante, eventos-inbox, evolution-webhook, forecast-snapshot-cron, form-submit-handler, generate-behavioral-profile, get-signature, incoming-webhook, intent-pixel-snippet, intent-tracker, lead-score-cron, lux-webhook, mcp-server, mql-evaluator, nurturing-runner, process-behavioral-regen-queue, process-evolution-dlq, process-webhook-dlq, relatorios-agendados, retry-behavioral-profile, revops-snapshot-builder, send-sms-campaign, send-survey, sequence-processor, sequence-track, smart-notify, social-events-detector, submit-signature, sync-product-catalog, sync-social-interests, system-health, template-success-notifications, validation-queue-worker, weekly-digest, zapp-messages-sync
- env de integração (só nomes): CRON_SECRET, DEEPSEEK_API_KEY, ELEVENLABS_API_KEY, ENRICHLAYER_API_KEY, EVOLUTION_API_KEY, EVOLUTION_API_URL, EVOLUTION_INSTANCE_NAME, FIRECRAWL_API_KEY, LOVABLE_API_KEY, LUX_WEBHOOK_SECRET, N8N_LUX_WEBHOOK_URL, PROMO_EVENTOS_CRON_SECRET, PROMO_EVENTOS_WEBHOOK_SECRETS, RESEND_API_KEY, RESEND_FROM, TWILIO_API_KEY

## Permissões / papéis
- papéis no código: alert (75), user (44), system (37), status (34), group (19), button (12), img (7), admin (6), contact (6), manager (6), authenticated (5), dialog (5), region (5), assistant (4), decision_maker (4), service_role (4), anon (3), employee_of (3), fornecedor (3), inteligencia_comercial (3), main (3), meter (3), navigation (3), radio (3), radiogroup (3), buyer (2), cliente (2), closer (2), combobox (2), menuitem (2), menuitemcheckbox (2), note (2), owner (2), salesperson (2), sdr (2), a (1), alertdialog (1), b (1), banner (1), branch (1), champion (1), chefe (1), figure (1), legado (1), link (1), list (1), menu (1), outro (1), presentation (1), prestador (1), progressbar (1), search (1), transportadora (1)
- enums de papel: salesperson_role: sdr|closer|hybrid; app_role: admin|manager|salesperson|moderator|user|inteligencia_comercial|compras|financeiro; entity_relationship_role: buyer|manager|owner|decision_maker|influencer|user|sponsor|partner|supplier|subsidiary|parent|employee_of|other; contact_role: decisor|comprador|financeiro|operacional|marketing|ti|juridico|recepcao|outros
- guards: src/app/lazyPages.tsx, src/components/auth/MFAGuard.tsx, src/hooks/useAuth.tsx · rotas protegidas: 150 · públicas: /*, /auth, /design-system, /dr/:token, /f/:slug, /lm/:slug, /lp/:slug, /reset-password, /signature/:token, /sso/callback, /status, /survey/:token
- feature flags: deal_rooms

## Alertas (baseline.json → alertas)
- rotas_sem_arquivo: 1 — ex.: /ficha-360/:id
- componentes_ambiguos: 0
- menu_sem_destino: 6 — ex.: 1º Contato -> primeiro_contato, Fechamento -> fechamento, Negociação -> negociacao
- edges_orfas: 17 — ex.: attribution-calculator, audit-analytics, detect-new-device
- edges_chamadas_sem_pasta: 2 — ex.: external-send-message, qualquer
- tabelas_sem_rls: 8 — ex.: audit_log_default, calendar_events, campaign_members
- tabelas_usadas_sem_definicao: 4 — ex.: information_schema.columns, information_schema.tables, logs
- tabelas_com_drift_migration_vs_types: 52 — ex.: abm_whitespace_opportunities, alert_rules, behavioral_profile_regen_queue
- rpcs_sem_definicao: 3 — ex.: tarefas_api_atualizar, tarefas_api_listar, tarefas_processar_evento
- componentes_orfaos: 1 — ex.: supabase/functions/_shared/email-templates/password-migration-reset.tsx
- componentes_com_nome_duplicado: 146 — ex.: ABM, ABMAccountDetail, ABMCampaigns
- scripts_orfaos: 8 — ex.: scripts/hardening/check-client-tls.sql, scripts/hardening/check-extensions-hardening.sql, scripts/hardening/check-indexes-duplicated.sql
- env_usadas_nao_declaradas: 5 — ex.: DEV, PROD, VITE_APP_VERSION
- ciclos_de_import: 5
- possiveis_segredos_no_codigo: 13 — ex.: scripts/ai-context/gerar.unit.mjs:40, scripts/ai-context/gerar.unit.mjs:41, scripts/ai-context/gerar.unit.mjs:42

## Grafo de código (graphify)
- 38587 nós · 62508 arestas · 3848 comunidades · grafo do commit `e9fc955f`
- comunidades maiores: Implementado OK (729) (730), 20261207261000_recupera_funcoes_somente_producao.sql (543), ref_components (405), @tanstack/react-query (394), functions/_shared/auth.ts (390), Iniciado e parado no meio (360) (360), vitest (346), react (334), framer-motion (300), react-router-dom (299), ref_hooks (299), date-fns (280)
- símbolos mais chamados: useAuth() (src/hooks/useAuth.tsx), q() (scripts/supabase_snapshot/snapshot.py), jsonError() (supabase/functions/_shared/auth.ts), mig_die() (scripts/migration/_lib.sh), .collect() (scripts/supabase_snapshot/test_snapshot.py), excluded_sql() (scripts/supabase_snapshot/snapshot.py), fail() (scripts/automation/common.mjs), ErroDeRegra (src/hooks/carteiraLoteRegras.ts), MaintenanceError (scripts/maintenance/common.mjs), fail() (scripts/graphify-local/common.mjs), mig_help() (scripts/migration/_lib.sh), mig_load_env() (scripts/migration/_lib.sh)
- consulta local: `graphify query "<pergunta>"`, `graphify path "<A>" "<B>"`, `graphify explain "<X>"`

## Hotspots (arquivos mais alterados, 90 dias)
- docs/auditoria/atualizacao-2026-12-14/itens.csv (32)
- .github/workflows/ci.yml (23)
- docs/auditoria/docs-x-realidade-20261205/RELATORIO.md (16)
- docs/qa/security-definer-audit.md (13)
- tests/rls/security_definer_hardening.sql (13)
- tests/rls/functions_authenticated_allowlist.sql (11)
- docs/RUNBOOK.md (10)
- e2e/support/contacts.ts (8)
- supabase/functions/_shared/fetch-utils_test.ts (8)
- deno.lock (7)
- docs/qa/functions-authenticated-allowlist.md (7)
- package-lock.json (7)
- src/integrations/supabase/types.ts (7)
- src/pages/AdminAuditTrail.tsx (7)
- supabase/functions/automation-runner/index.ts (7)

## Workflows
- `automation-local.yml` — Automação local (pull_request, push, workflow_dispatch)
- `ci.yml` — CI (pull_request, push)
- `contexto.yml` — Contexto para agentes de IA (10 min) (push, schedule, workflow_dispatch; cron 3 * * * *)
- `dependency-review.yml` — Dependency Review (pull_request)
- `deploy-edge-functions.yml` — Deploy edge functions (workflow_dispatch)
- `docs-ci.yml` — Documentação sem drift (pull_request, push)
- `estado-real.yml` — Estado real do repositório (pull_request, push, workflow_dispatch)
- `fix-jwt-proxies-externas.yml` — Fix JWT proxies externas (workflow_dispatch)
- `higiene-semanal.yml` — Higiene semanal do repositório (schedule, workflow_dispatch; cron 41 8 * * 1)
- `inventario-estado-semanal.yml` — Inventário do estado real (semanal) (schedule, workflow_dispatch; cron 23 10 * * 1)
- `monitoring-lint.yml` — monitoring-lint (pull_request, push)
- `restore-drill.yml` — Teste de restauração lógica (pull_request, workflow_dispatch)
- `rls-exposure-guard.yml` — RLS exposure guard (pull_request, push, schedule, workflow_dispatch; cron 0 6 * * 1)
- `smoke-edges-pendentes.yml` — Smoke das edges pendentes (workflow_dispatch)

## Scripts npm
- `maintenance:doctor`: `sh scripts/maintenance/run.sh doctor --root .`
- `maintenance:check`: `sh scripts/maintenance/run.sh check --root . --ref origin/main`
- `maintenance:heal`: `sh scripts/maintenance/run.sh heal --root . --ref origin/main`
- `test:maintenance`: `node --test scripts/maintenance/maintenance.unit.mjs`
- `dev`: `vite`
- `build`: `vite build`
- `build:dev`: `vite build --mode development`
- `graphify:build`: `graphify extract . --code-only && graphify cluster-only . --no-label`
- `graphify:query`: `graphify query`
- `graphify:update`: `graphify update .`
- `lint`: `eslint .`
- `typecheck`: `tsc --noEmit -p tsconfig.app.json && tsc --noEmit -p tsconfig.node.json`
- `preview`: `vite preview`
- `check:edge-imports`: `node scripts/check-edge-imports.mjs`
- `check:jwt-parity`: `node scripts/check-jwt-parity.mjs && node --test scripts/check-jwt-parity.test.mjs`
- `check:providers`: `node scripts/lint-providers.cjs && node --test scripts/lint-providers.test.mjs`
- `test`: `vitest run`
- `test:unit`: `vitest run`
- `test:coverage`: `vitest run --coverage --reporter=default`
- `pretest:e2e`: `npm run build`
- `test:e2e`: `playwright test`
- `test:e2e:ui`: `playwright test --ui`
- `contexto:ia`: `node scripts/ai-context/gerar.mjs --out docs/contexto/codigo`
- `contexto:ia:test`: `node --test scripts/ai-context/gerar.unit.mjs`
- `contexto:regras`: `python3 scripts/regras_negocio/generate.py --repo . --out docs/contexto/regras --profile regras --schema-snapshot docs/contexto/supabase --index-path docs/contexto/00-INDEX.md --no-pointer`
- `contexto:banco`: `python3 scripts/supabase_snapshot/snapshot.py`
- `estado:testes`: `node scripts/ci/check-test-inventory.mjs`
- `estado:workflows`: `node scripts/ci/workflow-invariants.mjs`
- `estado:instrucoes`: `node scripts/ci/check-claude-md-integrity.mjs`
- `contexto:indice`: `python3 scripts/regras_negocio/indice.py --repo . --out docs/contexto/00-INDEX.md --remote adm01-debug/Singu_V2 --fonte "banco real=docs/contexto/supabase" --fonte "código=docs/contexto/codigo" --fonte "regras de negócio=docs/contexto/regras"`
- `automation:doctor`: `node scripts/automation.mjs doctor`
- `automation:test`: `node scripts/automation.mjs test`
- `automation:check`: `node scripts/automation.mjs check --ref HEAD`
- `automation:heal`: `node scripts/automation.mjs heal --ref origin/main`
- `automation:nightly`: `node scripts/automation.mjs nightly --ref origin/main`
- `automation:graph`: `node scripts/automation.mjs graph`
- `automation:status`: `node scripts/automation.mjs graph status`
- `automation:install-hooks`: `node scripts/automation.mjs install-hooks`
- `automation:uninstall-hooks`: `node scripts/automation.mjs uninstall-hooks`

## Documentos (raiz e docs/)
- `AGENTS.md` — AGENTS.md — Singu_V2 (89 linhas)
- `ARCHITECTURE.md` — Arquitetura do SINGU CRM (150 linhas)
- `AUDITORIA.md` — Auditoria técnica total — SINGU CRM (209 linhas)
- `AUDITORIA_COMPLETA_SISTEMA.md` — AUDITORIA COMPLETA DO SISTEMA SINGU CRM v2 (425 linhas)
- `AUDITORIA_SISTEMA.md` — 🔍 AUDITORIA EXAUSTIVA — SINGU CRM (307 linhas)
- `CHANGELOG.md` (420 linhas)
- `CLAUDE.md` (2 linhas)
- `CONTRIBUTING.md` — Guia de Contribuição — SINGU CRM (179 linhas)
- `ESTADO_ATUAL.md` — ESTADO ATUAL DO SISTEMA — SINGU CRM v2 (372 linhas)
- `FIELD_MAPPING.md` — Mapeamento Campo-a-Campo: Banco Local ↔ Banco Externo (288 linhas)
- `FUNCIONALIDADES_SISTEMA.md` — 📋 SINGU CRM — Levantamento Completo de Funcionalidades (434 linhas)
- `HANDOFF.md` — SINGU CRM — Handoff Document (193 linhas)
- `PENDENCIAS.md` — PENDENCIAS.md — Bloqueios e itens fora do escopo (Singu_V2) (114 linhas)
- `PLANEJADO_NAO_EXECUTADO.md` — PLANEJADO × EXECUTADO — SINGU CRM v2 (639 linhas)
- `README.md` — SINGU CRM (192 linhas)
- `RELATORIO_CI.md` — RELATORIO_CI.md — Correção dos workflows com falha (Singu_V2) (123 linhas)
- `audit_report.md` — 🔍 RELATÓRIO DE AUDITORIA ENTERPRISE — SINGU CRM (88 linhas)
- `docs/ARCHITECTURE.md` — SINGU CRM — Arquitetura Consolidada (123 linhas)
- `docs/AUDIT_VALIDATION_23_10.md` — Rodada 23/10 — Validação Exaustiva dos Guards (11–22) (188 linhas)
- `docs/AUTOMACAO_LOCAL.md` — Automação local — Singu_V2 (357 linhas)
- `docs/CHANGELOG_1.0_1.5.md` — Histórico de versões 1.0.0 a 1.5.0 (73 linhas)
- `docs/CHAOS_DRILL.md` — Chaos Drill Runbook (41 linhas)
- `docs/COMPLETE_SYSTEM_ANALYSIS.md` — 📊 ANÁLISE COMPLETA DO SISTEMA RelateIQ CRM (922 linhas)
- `docs/DATABASE_ANALYSIS.md` — 📊 Análise Exaustiva do Banco de Dados - RelateIQ (1291 linhas)
- `docs/DATA_DICTIONARY.md` — SINGU CRM — Dicionário de Dados (112 linhas)
- `docs/DISASTER_RECOVERY.md` — SINGU CRM — Disaster Recovery Plan (130 linhas)
- `docs/EDGE_FUNCTIONS_API.md` — SINGU CRM — Edge Functions API Reference (388 linhas)
- `docs/FONTE-DE-DADOS-PRODUTOS-E-CADASTROS.md` — Fonte única de dados: Produtos (Promo Gifts V4), Empresas/Contatos (Singu V2) e Colaboradores (Depar (182 linhas)
- `docs/GET_CONTACT_SIDEBAR_BY_PHONE.md` — RPC `get_contact_sidebar_by_phone(p_phone text)` (94 linhas)
- `docs/GRAPHIFY.md` — Graphify (37 linhas)
- `docs/HARDENING_FINAL_10_10.md` — 🏆 SINGU SECURITY HARDENING - SCORE 10/10 (112 linhas)
- `docs/HARDENING_PHASE2_20260410.md` — 🛡️ Hardening Phase 2 — BD Físico pgxfvjmuubtbowutlide (52 linhas)
- `docs/HARDENING_PHASE3_FINAL.md` — 🛡️ Security Hardening Phase 3 — Final Report (115 linhas)
- `docs/HOTFIX_PROCEDURE.md` — 🚨 Procedimento de Hotfix (16 linhas)
- `docs/KPIs_GESTAO.md` — KPIs de Gestão (Singu V2) (97 linhas)
- `docs/LOAD_TESTING.md` — Load Testing — k6 (67 linhas)
- `docs/MIGRATION_DATA.md` — Migração de Dados — Runbook (psql + \COPY) (138 linhas)
- `docs/MIGRATION_DDL.md` — Migração DDL — Runbook (128 linhas)
- `docs/MIGRATION_EDGE_FUNCTIONS.md` — Migração das Edge Functions — Runbook (224 linhas)
- `docs/MIGRATION_EXECUTIVE_BRIEF.md` — Migração Supabase — Brief Executivo (49 linhas)
- `docs/MIGRATION_MASTER_RUNBOOK.md` — Migration Master Runbook — Supabase → Supabase (187 linhas)
- `docs/MIGRATION_PASSWORD_RESET.md` — Reset de Senhas Pós-Migração — Runbook (179 linhas)
- `docs/MIGRATION_POSTMORTEM_TEMPLATE.md` — Postmortem — Migração Origem para Destino (70 linhas)
- `docs/MIGRATION_STORAGE.md` — Migração de Storage — Runbook (Supabase → Supabase) (137 linhas)
- `docs/ONBOARDING.md` — SINGU CRM — Guia de Onboarding para Desenvolvedores (147 linhas)
- `docs/POPs_PROCESSOS.md` — POPs — Procedimentos Operacionais Padrão (Singu V2) (111 linhas)
- `docs/PR3_CLOSED_REFERENCE.md` — PR #3 — Fechado como referência histórica (28 linhas)
- `docs/PRODUCT_DESIGN_STRATEGY_ANALYSIS_V6.md` — 🎨 ANÁLISE DE PRODUCT DESIGN STRATEGY - RelateIQ CRM (883 linhas)
- `docs/QA_ANALYSIS_REPORT.md` — 📋 Relatório de Análise QA - RelateIQ (377 linhas)
- `docs/RUNBOOK.md` — SINGU CRM — Runbook Operacional (758 linhas)
- `docs/SECURITY.md` — SINGU CRM — Política de Segurança (96 linhas)
- `docs/SIGNING_KEY_ROTATION.md` — Signing Key Rotation Runbook (79 linhas)
- `docs/SYSTEM_EXCELLENCE_10_10.md` — 🏆 SINGU CRM — Estado de Excelência Técnica 10/10 (41 linhas)
- `docs/TECH_DEBT.md` — 🚩 TECH DEBT BACKLOG — SINGU CRM (46 linhas)
- `docs/audit_report.md` — 🔍 RELATÓRIO DE AUDITORIA ENTERPRISE — SINGU CRM (88 linhas)
- `docs/auditoria-branches-261231.md` — Auditoria de branches remotas e PRs abertas — 31/12/2026 (148 linhas)
- `docs/data-dictionary.md` — 📖 Dicionário de Dados — SINGU CRM (4488 linhas)
- `docs/er-diagram.md` — 📊 Diagrama Entidade-Relacionamento (ER) — núcleo do CRM (226 linhas)
- `docs/postmortem-example.md` — Post-Mortem — Indisponibilidade parcial do salvamento de contatos (external-data) (99 linhas)
- `docs/postmortem-template.md` — Post-Mortem — {Título do Incidente} (96 linhas)
- `docs/prod-readiness.md` — Prod Readiness ? Singu_V2 (327 linhas)
- `docs/ux_improvement_strategy.md` (73 linhas)
- subpastas de docs/: docs/auditoria (42), docs/adr (26), docs/lacunas (18), docs/estado (13), docs/qa (8), docs/agentes (5), docs/auditoria-design (4), docs/contexto (3), docs/dr-drills (3), docs/dr (2), docs/incidents (2), docs/runbooks (2), docs/arquivo (1), docs/ci (1), docs/pendencias (1), docs/perf (1), docs/plano-execucao-2026-12-25 (1), docs/resgate-bd-docker (1)
- CHANGELOG topo: [Unreleased]

## Últimos commits
- 2026-12-31 `e9fc955` chore(deps-dev): bump js-yaml from 3.15.2 to 3.15.3 (#1173)
- 2026-12-31 `cfb6dc2` chore(deps-dev): bump ws from 8.23.1 to 8.23.4 (#1172)
- 2026-12-31 `5cf22c7` chore: registra a auditoria de branches de 31/12/2026 (#1171)
- 2026-12-31 `392fabc` chore: remove espaços no fim de linha em 20 arquivos (#1170)
- 2026-12-31 `9584845` fix(ci): índice de contexto busca a branch com o token do workflow (#1174)
- 2026-12-30 `44bbb66` feat(leads): lead do site na triagem, com volta completa (#1150)
- 2026-12-29 `29a59ff` feat(empresas): papéis, vínculos e CNPJ único, com o kit de eventos 0.23.0 (#1108)
- 2026-12-29 `5a87a3c` ci: obrigatórias no executor próprio e testes de navegador fora da produção (#1114)
- 2026-12-26 `66ec789` feat(bitrix): formulário de empresa sem o id legado do Bitrix (#1085)
- 2026-12-26 `2658dbf` fix(seguranca): pergunte ao crm deixa de aceitar sql que alcanca dado de outro usuario (#1096)
- 2026-12-26 `e662d0c` feat(bitrix): substitui v_bitrix_coverage por indicador proprio do sistema (#1056)
- 2026-12-26 `92f646a` fix(telas): remove numero e analise inventados das telas de contato e copy (#1101)
- 2026-12-26 `66fd509` fix(seguranca): restricao de IP/pais vale em toda edge com withAuth (#1106)
- 2026-12-26 `4a4afc4` chore(qualidade): travas de tamanho, casts, migrations e segredos passam a valer (#1105)
- 2026-12-26 `fd41415` fix(performance): contatos carregam em paginas maiores e respostas das edges sao validadas (#1104)

## Arquivos deste diretório
- `docs/contexto/codigo/rotas.json`
- `docs/contexto/codigo/modulos.json`
- `docs/contexto/codigo/componentes.json`
- `docs/contexto/codigo/hooks.json`
- `docs/contexto/codigo/edge-functions.json`
- `docs/contexto/codigo/banco.json`
- `docs/contexto/codigo/ferramentas.json`
- `docs/contexto/codigo/scripts.json`
- `docs/contexto/codigo/testes.json`
- `docs/contexto/codigo/logica.json`
- `docs/contexto/codigo/grafo.json`
- `docs/contexto/codigo/grafo-arestas.json`
- `docs/contexto/codigo/convencoes.json`
- `docs/contexto/codigo/grafo-graphify.json`
- `docs/contexto/codigo/baseline.json`
- `docs/contexto/codigo/manifest.json` (commit, data, hashes, erros — único arquivo com data/hora)
