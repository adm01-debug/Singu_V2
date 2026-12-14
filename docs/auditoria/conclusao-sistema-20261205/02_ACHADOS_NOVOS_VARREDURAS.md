# Achados novos das varreduras de 2026-12-05 (A1–A5)

base `main` 7e3ca88d · banco de produção `pgxfvjmuubtbowutlide` (só leitura) · 2026-12-05.

Cinco varreduras independentes, cada uma comparando uma camada com o que os planos prometiam: A1 telas e botões, A2 contratos front↔banco (colunas, CHECKs, NOT NULL, FKs), A3 edge functions e crons (com logs de produção), A4 banco (tabelas, triggers, funções, policies, dados reais), A5 planos, PRs abertas e CI.

Os 20 achados novos de gravidade crítica ou alta passaram por 2 ou 3 contestadores independentes, cada um instruído a derrubar o achado relendo o código atual e o banco. A linha **Verificação** de cada um diz o resultado. A gravidade mostrada no título já é a que ficou depois da contestação. Achados médios e baixos estão como o auditor de origem os registrou.

Achados marcados como "JÁ NO RELATÓRIO" repetem um item do RELATORIO de hoje e só acrescentam evidência. Não entram de novo na contagem do plano.

## Resultado da contestação (críticos e altos)

| ID | gravidade inicial | resultado | gravidade final |
|---|---|---|---|
| A1-001 | alto | confirmado 2/2 | alto |
| A1-002 | alto | confirmado 2/2 | medio |
| A2-001 | alto | confirmado 2/2 | alto |
| A2-002 | alto | confirmado 2/2 | alto |
| A2-003 | alto | confirmado 2/2 | alto |
| A2-004 | alto | confirmado 2/2 | alto |
| A2-005 | alto | confirmado 2/2 | alto |
| A3-001 | alto | confirmado 2/2 | medio |
| A3-002 | alto | confirmado 2/2 | alto |
| A3-004 | alto | confirmado 2/2 | alto |
| A4-001 | critico | confirmado 3/3 | alto |
| A4-002 | critico | confirmado 3/3 | critico |
| A4-003 | alto | confirmado 2/2 | alto |
| A4-004 | alto | confirmado 2/2 | medio |
| A4-005 | alto | refutado 2/2 | baixo (rebaixado) |
| A4-006 | alto | refutado 2/2 | baixo (rebaixado) |
| A5-001 | critico | confirmado 3/3 | alto |
| A5-011 | alto | confirmado 2/2 | medio |
| A5-012 | alto | confirmado 2/2 | medio |
| A5-013 | alto | confirmado 2/2 | medio |

## A1 · Telas, botões e fluxos (18)

### A1-001 · [alto] Gráficos da aba Analytics do Dashboard mostram dados fictícios fixos
- **Verificação:** confirmado 2/2. Toda a evidência central confere no código atual de origin/main (7e3ca88d, 2026-12-05). A aba Analytics do Dashboard está ligada e acessível (TAB_CONFIG em Index.tsx:39, sem feature flag). Ela renderiza AnalyticsTab, que passa contacts/interactions reais para os gráficos. Mesmo assim, dois gráficos ignoram esses dados por completo e sempre mostram séries fixas: Evolução do Relacionamento e Análise de Sentimento. Os badges de comparação de período do ActivityChart e do RelationshipScoreChart também são sempre fixos, mesmo com dados reais, e o card se chama "Atividades Reais". O dono vê números…
- **Correção do contestador:** O achado está correto, mas incompleto em três pontos: 1. ContactDistributionChart (DashboardCharts.tsx:150) também cai no array fixo contactsByRole (ChartDataUtils.ts:75-78) quando não há contatos. O certo é mostrar estado vazio. 2. RelationshipScoreChart, com contatos reais, ignora o período: `period` está só nas deps em :209 e não é usado no cálculo. 3. "Apagar ChartDataUtils.ts" não pode ser feito direto. ChartComponents.tsx:2 importa o tipo PeriodComparison desse arquivo, então esse tipo (e calcChange, se for reaproveitado) precisa ser movido antes.
- **Camada/módulo:** Frontend · Dashboard (`/`, aba Analytics)
- **Situação:** implementado com falha
- **Evidência:**
  - Montagem: `src/pages/Index.tsx:28,172` → `src/components/dashboard/tabs/AnalyticsTab.tsx:83-94` → `src/components/dashboard/DashboardCharts.tsx`.
  - `RelationshipEvolutionChart` (`DashboardCharts.tsx:113`) ignora as props e usa sempre `getEvolutionData`/`getEvolutionStats` de `src/components/dashboard/charts/ChartDataUtils.ts`. São séries fixas de Out/Nov/Dez.
  - `SentimentChart` (`:240`) usa sempre `getSentimentData`/`getSentimentStats`, que também são fixos.
  - `ActivityChart` (`:39`) tem o título "Atividades Reais", mas:
    - sem interações cai em `getActivityData` (`:41`);
    - os badges de comparação vêm sempre de `getActivityStats(period)` (`:67`), que é fictício.
  - `RelationshipScoreChart` cai em `getRelationshipData` (`:196`), e as estatísticas vêm sempre de `getRelationshipStats` (`:211`).
  - `ContactDistributionChart` cai em `contactsByRole` fixo quando não há contatos.
- **O que falta:**
  - Calcular evolução, sentimento e as comparações de período a partir de `interactions`/`contacts` reais.
  - Mostrar estado vazio em vez de série inventada.
  - Apagar `ChartDataUtils.ts`.
- **Relatório de hoje:** **NOVO.** FRON-058 trata só do drill-down. Não há menção a `ChartDataUtils`, `getActivityData` nem `SentimentChart`.

### A1-002 · [medio] Página de detalhe do contato não tem botão "Editar"
- **Verificação:** confirmado 2/2 · gravidade ajustada de alto para medio. A evidência central confere no main atual (7e3ca88d, 2026-12-05). ContatoDetalhe renderiza o ContactDetailHeader sem onEdit, e o header só mostra o botão "Editar" quando onEdit existe. A página nunca importa nem abre o ContactForm. Por isso, na tela de detalhe não dá para editar os dados básicos do contato (nome, e-mail, telefone, cargo, empresa). Rebaixo de alto para médio por dois motivos. Primeiro, existe caminho alternativo: a lista em Contatos.tsx edita o contato com o ContactForm. Segundo, a própria página de detalhe já edita parte dos dados: campos comportamentais, parentes por InlineE…
- **Correção do contestador:** Detalhe a ajustar: o EmpresaDetalhe abre o ContactForm só para criar contato novo na empresa (EmpresaDetalhe.tsx:354), não para editar. Na prática, o único lugar que edita os dados básicos de um contato é a lista em Contatos.tsx:374. A página de detalhe também não está "sem edição nenhuma": ela edita campos comportamentais, parentes, métricas, duplicidade e soft-delete. O que falta é só a edição dos dados cadastrais básicos.
- **Camada/módulo:** Frontend · Contatos (`/contatos/:id`)
- **Situação:** implementado com falha
- **Evidência:**
  - `src/pages/ContatoDetalhe.tsx:196-200` renderiza `<ContactDetailHeader contact company interactionCount />` sem `onEdit`.
  - `src/components/contact-detail/ContactDetailHeader.tsx:238` só mostra o botão quando `onEdit` existe: `{onEdit && <Button>Editar</Button>}`.
  - O `ContactForm` só é aberto a partir de `Contatos.tsx` (lista), `EmpresaDetalhe` e do quick-add.
- **O que falta:** passar `onEdit` abrindo o `ContactForm` em modo edição, já com os dados do contato carregado.
- **Relatório de hoje:** **NOVO.**

### A1-003 · [medio] Playbooks e Battle Cards sem criação ou edição manual; Battle Card sem exclusão
- **Camada/módulo:** Frontend · Vendas (`/playbooks`)
- **Situação:** parcial
- **Evidência:** três mutations existem e nenhum componente as importa.
  - `src/hooks/usePlaybooks.ts:101` `useUpsertPlaybook`
  - `src/hooks/useBattleCards.ts:92` `useUpsertBattleCard`
  - `src/hooks/useBattleCards.ts:168` `useDeleteBattleCard`
  - Hoje só existe geração por IA.
- **O que falta:** formulário de criar e editar (playbook e battle card), além de um botão de excluir battle card que use esses hooks.
- **Relatório de hoje:** **NOVO.** VEND-184 cobre só o detalhe e a exclusão de playbook.

### A1-004 · [medio] RevOps fica em skeleton para sempre quando a RPC falha
- **Camada/módulo:** Frontend · Vendas (`/revops`)
- **Situação:** implementado com falha
- **Evidência:**
  - `src/pages/RevOps.tsx:59,67` usa `{isLoading || !kpis ? <Skeleton…>`.
  - `src/hooks/useRevOps.ts:94` lança erro quando a RPC falha. Nesse caso `kpis` fica `undefined` e a página nunca lê `isError`.
- **O que falta:** tratar `isError` com mensagem e botão "Tentar novamente".
- **Relatório de hoje:** **NOVO.**

### A1-005 · [medio] Widgets do Dashboard somem em silêncio quando dá erro
- **Camada/módulo:** Frontend · Dashboard e Interações
- **Situação:** implementado com falha
- **Evidência:** todos fazem `if (error) return null`.
  - `src/components/dashboard/widgets/ExecutiveKpisWidget.tsx:23`
  - `src/components/dashboard/widgets/DailySummaryWidget.tsx:36`
  - `src/components/dashboard/widgets/StrategicAccountsWidget.tsx:21`
  - `src/components/dashboard/widgets/WeeklySummaryWidget.tsx:13`
  - `src/components/interactions/ActivityHeatmapChart.tsx:24`, montado em `src/pages/interacoes/InteracoesContent.tsx:444`
- **O que falta:** um card de erro com retry. O usuário não consegue distinguir "não há dados" de "quebrou".
- **Relatório de hoje:** **NOVO.**

### A1-006 · [medio] Hooks convertem erro em lista vazia (telas de segurança dizem "nenhuma regra" quando falham)
- **Camada/módulo:** Frontend · Segurança, Admin e transversal
- **Situação:** implementado com falha
- **Evidência:** ver a tabela abaixo.
- **O que falta:** propagar o erro (`throw`) e exibir estado de erro. Nas telas de segurança, uma falha de leitura não pode parecer "sem restrições".
- **Relatório de hoje:** **NOVO** como padrão. As exceções estão na tabela.

| Arquivo:linha | Efeito para o usuário | Relatório |
|---|---|---|
| `src/hooks/useAllowedIPs.ts:20` | Lista de IPs permitidos aparece vazia na falha | NOVO (SEGU-179 trata do ipapi) |
| `src/hooks/useGeoBlocking.ts:20` | Bloqueio geográfico aparece "sem regras" | NOVO |
| `src/hooks/useWebAuthn.ts:30` | Passkeys aparecem como nenhuma cadastrada | NOVO (SEGU-059 trata do challenge) |
| `src/hooks/useWorkspaceAccounts.ts:28` | Contas do workspace vazias | NOVO |
| `src·pages·admin·PermissionsPage.tsx:19` | Permissões vazias | NOVO |
| `src/pages/AdminDashboard.tsx:137` | Contadores mostram 0 | NOVO |
| `src·pages·Observability.tsx:67` | Métricas vazias | NOVO |
| `src/components/crm/RelationshipKPIsDashboard.tsx:218` | KPIs vazios | NOVO |
| `src/hooks/useBirthdayContacts.ts:31` | "Nenhum aniversariante" | NOVO (VEND-225/091 tratam da existência da RPC) |
| `src/hooks/useDuplicateContacts.ts:27` | "Nenhuma duplicata" | NOVO (VEND-091 é relacionado) |
| `src/hooks/useTonePersistence.ts:29` | Tom salvo se perde sem aviso | NOVO |
| `src/hooks/useExternalLookup.ts:13,37` | Busca externa "sem resultado" | NOVO |
| `src/hooks/useSchemaDriftAlerts.ts:61` | "Sem alertas de drift" | NOVO |
| `src/hooks/useAppUserId.ts:35` | ID nulo sem erro | NOVO |
| `src/hooks/usePasswordResetRequests.ts:18` | "Sem pedidos de reset" | NOVO |
| `useCompanyRelatedData`, `useCompanyViews` | — | JÁ: FRON-160 / VEND-154 |
| `useTerritories` | — | JÁ: SEGU-132 |

### A1-007 · [medio] Exclusão definitiva com um clique, sem confirmação, em ~25 lugares
- **Camada/módulo:** Frontend · transversal
- **Situação:** implementado com falha
- **Evidência:** o botão de lixeira chama `delete`/`mutate` direto, sem `AlertDialog`, `confirm` ou desfazer.

| Módulo | Arquivo:linha |
|---|---|
| Marketing | `src/pages/Campanhas.tsx:186`, `LandingPages.tsx:165`, `Nurturing.tsx:90`, `NPS.tsx:160`, `SmsMarketing.tsx:183`, `ABMCampaigns.tsx:79`, `PixelSetupCard.tsx:88` |
| Conhecimento / Relatórios | `KnowledgeBase.tsx:164`, `CustomReports.tsx:157` |
| Vendas | `CadenceRulesConfig.tsx:246`, `PurchaseHistoryElite.tsx:162`, `BuyingCommitteeBoard.tsx:101`, deal-rooms `StakeholderList.tsx:65`, `DocumentsList.tsx:45` |
| Win/Loss / Conversa | `ReasonsEditor.tsx:94`, `WinLossInsightCard.tsx:53`, `CompetitorEditor.tsx:96`, `TopicsEditor.tsx:76`, `CannedResponsesPanel.tsx:74` |
| Contato | `RelativesSection.tsx:191`, `LifeEventsTab.tsx:490`, `CustomFieldsManager.tsx:124`, `DocumentsPanel.tsx:103` |
| Segurança | `PasskeyManager.tsx:62`, `IPRestrictionManager.tsx:65`, `GeoBlockingManager.tsx:48` |

- **O que falta:** um diálogo de confirmação padrão (ou desfazer por toast) em todas essas exclusões. Nas de segurança (passkey, IP, geo), um clique acidental pode trancar o usuário fora ou abrir acesso.
- **Relatório de hoje:** **NOVO.** VEND-098 é só relacionado (lixeira e desfazer de contatos).

### A1-008 · [medio] Menu mobile não tem ~20 itens do menu desktop (Tarefas, Marketing, Cadastro, todo o Admin)
- **Camada/módulo:** Frontend · Navegação mobile
- **Situação:** parcial
- **Evidência:**
  - O `AppSidebar` tem 57 URLs; o `MobileSidebarDrawer` tem 32 paths e o `MobileBottomNav` tem 12.
  - Ausentes nos dois menus mobile: `/marketing`, `/cadastro`, `/nlp-analytics`, `/historico`, `/perfis-comportamentais`, `/aprovacoes-follow-up`, `/tarefas`, `/crm/copywriting`, `/landing-pages`, `/sequencias`, `/assistente`.
  - Também falta toda a seção admin: `/admin/roles`, `role-permissions`, `seguranca`, `error-logs`, `observabilidade`, `readiness`, `automacoes`, `ia`, `workspaces`.
- **O que falta:** gerar o drawer mobile a partir da mesma fonte do `AppSidebar`, com o filtro de permissão.
- **Relatório de hoje:** **PARCIAL.** FRON-198 cobre 5 dos ~25. Os demais são NOVO.

### A1-009 · [medio] 43 páginas com consultas mas sem estado de erro na UI
- **Camada/módulo:** Frontend · transversal
- **Situação:** implementado com falha
- **Evidência:**
  - Heurística `errstate.mjs`: a página e os componentes até 2 níveis abaixo usam `useQuery`/hooks de dados e não leem `isError`/`error`.
  - Exemplos: `Tarefas`, `RevOps`, `Forecasting`, `CustomerSuccess`, `DealRooms`, `Playbooks`, `WinLoss`, `LeadScoring`, `SmsMarketing`, `Rodizio`, `MarketingHub`, `AdminAuditTrail`.
  - Lista completa reproduzível com `node /tmp/claude-0/s/784805180081/scratchpad/scripts·errstate.mjs`.
- **O que falta:** um componente padrão de erro com retry em cada página. Combinado com A1-006, a falha aparece como "vazio".
- **Relatório de hoje:** **PARCIAL.** Só Performance está coberta (VEND-137), e FRON-188 é relacionado. **NÃO VERIFICADO linha a linha** nas 43: só RevOps (A1-004) foi confirmado manualmente.

### A1-010 · [baixo] Barra de ações em massa de Interações é montada duas vezes, e "Excluir em lote" nunca aparece
- **Camada/módulo:** Frontend · Interações (`/interacoes`)
- **Situação:** implementado com falha
- **Evidência:**
  - `src/pages/interacoes/InteracoesContent.tsx:426` monta `InteractionBatchActions` dentro do `motion.div` de `isSelectionMode`.
  - A linha `:463` monta de novo, sempre. A barra é fixa no rodapé.
  - Nenhuma das duas passa `onDelete`, então o botão "Excluir" do lote nunca renderiza.
- **O que falta:** remover a montagem duplicada e ligar `onDelete` ao delete em lote.
- **Relatório de hoje:** **NOVO.** O botão Tag do mesmo componente já está em FRON-172/VEND-027.

### A1-011 · [baixo] Ações de menus rápidos e de massa nunca ligadas (callbacks opcionais nunca passados)
- **Camada/módulo:** Frontend · Empresas e Contatos (listas)
- **Situação:** parcial
- **Evidência:**
  - `BulkActionsBar`: `onSendEmail` e `onToggleFavorite` nunca são passados. Empresas (`src/pages/empresas/EmpresasContent.tsx:224`) só passa `onDelete` e `onAddTag`.
  - `QuickActionsMenu`: `onNewInteraction`, `onAddTag` e `onToggleFavorite` nunca são passados (`CompanyCardWithContext.tsx:89`, `ContactCardWithContext.tsx:132`).
  - Os itens ficam ocultos, então o recurso desenhado não existe para o usuário.
- **O que falta:** ligar os callbacks (e-mail em massa, favoritar, nova interação, tag) ou remover as props.
- **Relatório de hoje:** **NOVO.**

### A1-012 · [baixo] Subárvore "behavior" morta (6 sub-abas) e evidência do VEND-076 apoiada em código morto
- **Camada/módulo:** Frontend · Perfil comportamental
- **Situação:** código morto
- **Evidência:**
  - Seis sub-abas em `src/components/crm/behavior/`:
    - `BusinessContext` (78 linhas)
    - `Communication` (91)
    - `DISC` (127)
    - `DecisionMaking` (78)
    - `InfluencePower` (72)
    - `Motivations` (78)
  - Elas só são importadas por `ContactBehaviorExtended`, que é órfão.
- **O que falta:** decidir entre montar as sub-abas no detalhe do contato ou apagá-las. Também é preciso revisar o VEND-076, cuja evidência cita `DecisionMakingSubTab`, que é inalcançável.
- **Relatório de hoje:** **PARCIAL.** FRON-335 cobre só o pai e VEND-076 é afetado. As 6 sub-abas são NOVO.

### A1-013 · [baixo] `confirm()`, `alert()` e `prompt()` nativos do navegador em 18 pontos
- **Camada/módulo:** Frontend · transversal
- **Situação:** implementado com falha (UX e acessibilidade)
- **Evidência:**
  - 16 chamadas `confirm()`, por exemplo:
    - `ConnectionCard.tsx:73`
    - `DealDetailDrawer.tsx:164`
    - `ErrorLogs.tsx:45`
    - `Documentos.tsx:247,310`
    - `PlaybookDetail.tsx:47`
    - `TaskDetailDrawer.tsx:137`
  - `alert()` em `RelativeDialog.tsx:66` e `window.prompt` em `AskTab.tsx:171`.
- **O que falta:** trocar por `AlertDialog` e `Dialog` do shadcn. O diálogo nativo bloqueia, não segue o tema e falha em alguns webviews.
- **Relatório de hoje:** **NOVO.**

### A1-014 · [baixo] Copiar template em "Sugestões por perfil" não registra o uso
- **Camada/módulo:** Frontend · Templates
- **Situação:** implementado com falha
- **Evidência:**
  - `src/components/triggers/ProfileBasedSuggestions.tsx:143` passa `onCopy={() => {}}`, e esse é o único callsite.
  - A cópia funciona (`TemplatePreviewDialog.tsx:46`), mas a contagem e o histórico de uso do template não são gravados.
- **O que falta:** chamar a mutation de registro de uso.
- **Relatório de hoje:** **NOVO.**

### A1-015 · [baixo] Componentes e hooks órfãos ainda não listados no relatório
- **Camada/módulo:** Frontend · Design system e hooks
- **Situação:** código morto
- **Evidência:**
  - Arquivos inalcançáveis a partir de `main.tsx`: `src/components/celebrations/index.ts`, `src/hooks/useBulkSelection.ts`, `src·hooks·useTableDensity.ts`.
  - Exportados só pelo barrel, sem consumidor: `LoadingStates.tsx` (301 linhas), `SuccessCheckmark.tsx` (293), `ContextualLoader.tsx` (216), `NumberTicker.tsx` (72).
  - Exports nomeados sem uso: `InlineNumberEdit`, `KeyboardShortcutsButton`, `ShortcutHint`, `AnimatedTabs`, `AccessibleMotion`, `LiveRegion`, `FlipCounter`, `SlotCounter`, `CountUp`, `CompactNumber`, `ScoreIndicator`, `LiveIndicator`, `ConnectionStatus`, `MiniFloatingAction`, `WithErrorBoundary`, `LoadingWithError`, `HeaderMemo`, `CelebratoryAction`.
- **O que falta:** apagar, ou usar onde fazia sentido. `useBulkSelection` resolveria parte do A1-011.
- **Relatório de hoje:** **NOVO.** Os outros 29 órfãos já estão no relatório (tabela C).

### A1-016 · [baixo] 12 RPCs e 1 tabela chamadas com cast porque faltam em `types.ts`
- **Camada/módulo:** Frontend · Integração Supabase
- **Situação:** parcial
- **Evidência:**
  - RPCs: `get_score_explicability`, `get_ai_gateway_health`, `get_commission_dashboard`, `compute_account_health`, `get_deal_room_by_token`, `evaluate_mql`, `dismiss_revops_alert`, `get_rpc_perf_stats`, `seed_win_loss_defaults`, `increment_form_view`, `increment_magnet_view`, `get_public_csat_survey`.
  - Tabela: `social_insights`.
  - Todas têm migration, exceto `get_commission_dashboard`, que não tem migration (VEND-135).
- **O que falta:** regenerar `src/integrations/supabase/types.ts` e remover os casts. Hoje uma mudança de assinatura não quebra o typecheck.
- **Relatório de hoje:** **PARCIAL.** INFR-047 trata do gate de CI de tipos. A lista de chamadas com cast é NOVO.

### A1-017 · [baixo] Hooks sem nenhum consumidor (funcionalidade escrita e não ligada)
- **Camada/módulo:** Frontend · hooks
- **Situação:** código morto
- **Evidência:** `useAllLeadScores`, `useCompanyAnalyticsMemo`, `useDebouncedCallback`, `useSimpleSearch` e `useVimNavigation` não têm nenhum import fora do próprio arquivo.
- **O que falta:** apagar, ou ligar `useAllLeadScores` na página de Lead Scoring.
- **Relatório de hoje:** **NOVO.** Os relacionados já cobertos: `useSnoozeReminder` (FRON-176/VEND-206), `useWeightedForecast` (VEND-229), `useSavedFilters` (FRON-031).

### A1-018 · [medio] Otimização de Territórios mostra skeleton quando a RPC falha
- **Camada/módulo:** Frontend · Vendas (`/territory-optimization`)
- **Situação:** implementado com falha
- **Evidência:** `src/pages/TerritoryOptimization.tsx:94` tem o mesmo padrão do A1-004, e `useTerritoryOptimization.ts:70` devolve `EMPTY` no erro.
- **O que falta:** propagar o erro e mostrar estado de erro.
- **Relatório de hoje:** **JÁ NO RELATÓRIO: EDGE-134.**

---

## Tabelas de cobertura: varredura que o relatório já cobre

### B. Rotas, menus e permissões
`ROUTE_PERMISSIONS` (`src/lib/routePermissions.ts`) está consistente com os `RequirePermission` de `AppRoutes.tsx`. Não há link estático morto. Toda página de topo está roteada, exceto `TelemetryTable` (órfão, FRON-285/270).

| Achado | Evidência | Relatório |
|---|---|---|
| 16 rotas acessíveis só via Ctrl+K: `/inbox` `/report-builder` `/relatorios-customizaveis` `/knowledge-base` `/territory-optimization` `/forecasting` `/revops` `/customer-success` `/deal-rooms` `/playbooks` `/sms-marketing` `/deduplicacao` `/erp` `/rodizio` `/intent` `/win-loss` | `commandRegistry.ts` × AppSidebar/drawers | JÁ: FRON-163, FRON-164, FRON-189…210 (uma por rota) |
| `/whatsapp/importar` sem entrada | AppRoutes | JÁ: FRON-162 |
| `/admin/permissions` sem entrada | AppRoutes | JÁ: FRON-202 |
| `/admin/component-gallery` sem link | `AppRoutes.tsx:150`, `AdminSidebar.tsx:8-25` | JÁ: FRON-141/140 |
| `/design-system` pública, sem Protected | `AppRoutes.tsx:81` | JÁ: SEGU-080 |
| `/status` verde em erro e público | `StatusPage.tsx:57` | JÁ: FRON-004, SEGU-141, INFR-154 |
| Hub `/admin` e 15 subpáginas sem link a partir do app | AdminSidebar só em AdminLayout | JÁ: FRON-032/033 |
| `/rodizio` no Ctrl+K para quem não é admin | `commandRegistry.ts:55` × `AppRoutes.tsx:196` | JÁ: FRON-197 |
| Link morto `/interacoes/${id}` | `ConversationAnalysesTable.tsx:46` | JÁ (no relatório, na seção de ConversationAnalyses) |
| Feature flags: `useFeatureFlag` sem consumidor, tabela com 0 linhas | `src/hooks/useFeatureFlag*` | JÁ: FRON-263, SEGU-027, BANC-156, INFR-075 |

### C. Órfãos já reportados (inalcançáveis a partir de `main.tsx`)

| Arquivo | Relatório |
|---|---|
| composeProviders | FRON-144 |
| AccessSecurityManager, PasswordResetApproval, EmailPipelineStatus, TelemetryTable | FRON-285 / FRON-270 |
| TopicsChart | FRON-334 |
| ContactBehaviorExtended | FRON-335 |
| PerformanceHistory | FRON-331 / FRON-336 |
| SmartNotificationsCard | FRON-337 |
| FollowUpItem | FRON-338 |
| DISCCompatibilityAlertSettings | FRON-339 |
| TechTooltip, VersionBadge | FRON-279 |
| ContextualHelpTooltip, ContextualHelp | FRON-073 / FRON-087 |
| withProviderCheck | INFR-163 |
| DensityChips | FRON-340 |
| InteractionCardMemo | FRON-341 |
| lead-scoring LeadScoreCard / Breakdown / Sparkline | FRON-200 |
| MetaprogramRadioGroup | FRON-342 |
| TemplatePreviewContent | FRON-343 |
| density-toggle | FRON-344 |
| closingScore, dealState | VEND-170 |
| useFocusTrap | FRON-098 |
| useSavedFilters | FRON-031 |
| shim validationSchemas | FRON-087 |
| useUIStore | FRON-085 |
| NeuroTooltipSystem | FRON-284 |
| CarnegieQuickAccess | IA_I-036 |
| EmptyStateIllustrations | FRON-229 |

### D. Botões que não fazem nada ou só mostram toast

| Botão | Evidência | Relatório |
|---|---|---|
| Alterar senha / Ver sessões / Excluir conta | `ConfigSecurityTab` | JÁ: SEGU-058 |
| Ação na aba Interações da empresa | `CompanyInteractionsTab.tsx:236` | JÁ: FRON-165 |
| Seg

## A2 · Contratos front ↔ banco (16)

### A2-001 · [alto] Excluir, restaurar e cadastrar empresa pelo proxy external-data devolve 405
- **Verificação:** confirmado 2/2. Achado confirmado no main e na produção. Em supabase/functions/external-data/tables.ts:194-195, `companies` está em USER_RLS_READ_ONLY_TABLES. Em index.ts:274-275, o proxy devolve 405 ('O legado comercial aceita somente leitura nesta sessão') para qualquer operação diferente de select quando a chamada não vem do service role. O index.ts:75 define operation = action, e esse guard roda antes de handleMutation (index.ts:399). Os três chamadores enviam action insert, update ou delete ao EDGE_URL do external-data (src/lib/externalData.ts:56, 200, 212, 291), sempre com o JWT do usuário. As três tel…
- **Correção do contestador:** Linhas corretas. Detalhe a acrescentar: a exclusão em lote de Empresas.tsx:213 também falha. Provável, não conferido no código: o 'Desfazer' após excluir (restore('companies', snapshot) em Empresas.tsx:198) também passaria pelo mesmo proxy.
- Camada: Contrato front→edge (external-data)→banco
- Situação: implementado com falha
- Evidência: `supabase/functions/external-data/tables.ts:194-195` põe `companies` em `USER_RLS_READ_ONLY_TABLES`; `external-data/index.ts:274-275` responde `405 'O legado comercial aceita somente leitura nesta sessão'` para qualquer operação diferente de select com JWT de usuário, antes do `handleMutation` (`index.ts:392`). Chamadores: `src/hooks/useCompanies.ts:577` (`deleteExternalData('companies')`), `src/pages/EmpresaDetalhe.tsx:101` (`updateExternalData('companies', id, {deleted_at:null})` = Restaurar), `src/pages/cadastro/EmpresaForm.tsx:50` (`insertExternalData('companies')`, rota /cadastro). Criar e editar pela tela principal usam `persist_company_composite` (RPC canônica, fora do proxy) e não são afetados.
- Efeito para o usuário: o botão Excluir empresa, o Restaurar da lixeira e o cadastro em /cadastro mostram erro.
- O que falta: mandar essas três escritas para RPC canônica (ou soft delete via `persist_company_composite`/`soft_delete_company`) ou liberar escrita em `companies` no proxy. Não testado em runtime (as edges tiveram pouco tráfego nas últimas 24h).
- Relatório de hoje: NOVO (VEND-157, VEND-068 e VEND-098 tratam esses fluxos como implementados e não citam o 405)

### A2-002 · [alto] Análise DISC não grava: valor de `analysis_source` recusado pelo CHECK
- **Verificação:** confirmado 2/2. Confirmado. Em produção, o CHECK chk_disc_source só aceita 'manual', 'ai' e 'interaction'. O código em main grava 'behavior_tracking' (análise automática pelo hook) e 'ai_analysis' (edge function de IA). Os dois valores são recusados, o erro sobe nos dois caminhos e a tabela segue vazia. A causa é drift entre o banco e o repositório: as migrations do repo criam a coluna com outro CHECK, que aceita 'manual', 'ai_analysis', 'questionnaire' e 'behavior_tracking'. O nome chk_disc_source não aparece em nenhuma migration do repo, então o CHECK foi trocado direto no banco. Só a gravação manual (useD…
- **Correção do contestador:** Faltou citar a causa: o CHECK de produção difere do que as migrations do repo criam (elas aceitam 'ai_analysis' e 'behavior_tracking'), e o nome chk_disc_source não existe em nenhuma migration. O conserto precisa alinhar banco e migrations, não só trocar os valores no código. A gravação manual (useDISCAnalysis.ts:384) funciona, então a falha atinge só a análise automática e a de IA.
- Camada: Contrato front→banco e edge→banco
- Situação: implementado com falha
- Evidência: CHECK `chk_disc_source`: `analysis_source = ANY (ARRAY['manual','ai','interaction'])` (pg_constraint). O código grava `'behavior_tracking'` em `src/hooks/useDISCAnalysis.ts:153` e `'ai_analysis'` em `supabase/functions/disc-analyzer/index.ts:250`; o erro sobe (`useDISCAnalysis.ts:163` `if (error) throw`, `disc-analyzer/index.ts:266-268` `throw Database save error`). `disc_analysis_history` tem 0 linhas em produção.
- Efeito para o usuário: "Analisar perfil DISC" (automático e por IA) falha com erro; só a entrada manual grava.
- O que falta: trocar os valores para `'interaction'`/`'ai'` ou ampliar o CHECK por migration.
- Relatório de hoje: NOVO

### A2-003 · [alto] Resumo de reunião por IA nunca salva (`meeting_summaries.meeting_date` NOT NULL)
- **Verificação:** confirmado 2/2. Confirmado. Em produção, meeting_summaries.meeting_date é NOT NULL, sem default e sem trigger que preencha o campo. O único trigger é o de updated_at. O upsert da edge function não envia meeting_date, então todo INSERT quebra na restrição NOT NULL e a função devolve 500 "Erro ao salvar resumo". Por isso a tabela tem 0 linhas. O onConflict não é o problema: existe índice único em interaction_id. O fluxo está ligado na UI (ContactInteractionsTab renderiza MeetingSummaryCard, que usa o hook useMeetingSummary e invoca a edge function). Não invoquei a função (tarefa somente leitura). A falha foi d…
- **Correção do contestador:** Faixa de linhas um pouco deslocada: o upsert fica em index.ts:186-206 (.upsert na :189) e o retorno 500 em :210-219 (status: 500 na :215). O resto confere.
- Camada: Contrato edge→banco
- Situação: implementado com falha
- Evidência: `meeting_summaries.meeting_date` é NOT NULL sem default e sem trigger BEFORE INSERT (pg_attribute/pg_trigger). `supabase/functions/meeting-summary/index.ts:188-204` faz upsert sem `meeting_date` e devolve 500 "Erro ao salvar resumo" (`:209-215`). Chamado por `src/hooks/useMeetingSummary.ts:51` (MeetingSummaryCard na aba Interações do contato). Tabela com 0 linhas.
- Efeito para o usuário: o botão de gerar resumo da reunião gasta a chamada de IA e termina em erro.
- O que falta: preencher `meeting_date` com a data da interação (ou dar default na coluna).
- Relatório de hoje: NOVO

### A2-004 · [alto] Criar pedido de assinatura falha: `document_signatures.document_id` NOT NULL não enviado
- **Verificação:** confirmado 2/2. Confirmado. Em produção, document_signatures.document_id é uuid NOT NULL, sem default. Os dois únicos triggers da tabela disparam BEFORE UPDATE (tgtype=19), então nenhum preenche a coluna no INSERT. O insert do hook não envia document_id. O cast `as TablesInsert<'document_signatures'>` esconde do TypeScript que o campo falta, já que o tipo gerado exige `document_id: string` no Insert. Qualquer clique em "Enviar" na rota /documentos dá erro de NOT NULL (23502). A tabela tem 0 linhas, o que bate com o fluxo nunca ter funcionado. A feature é alcançável: a rota existe e aparece no menu lateral.
- Camada: Contrato front→banco
- Situação: implementado com falha
- Evidência: `document_signatures.document_id` NOT NULL sem default e sem trigger; não há FK para outra tabela. `src/hooks/useDocumentTemplates.ts:190-200` insere sem `document_id` (só template_id, contact_id, company_id, signer_*, rendered_html, merge_data, expires_at). Tabela com 0 linhas.
- Efeito para o usuário: "Enviar para assinatura" dá erro de banco (antes mesmo do problema de entrega já registrado).
- O que falta: tornar `document_id` opcional por migration ou criar o registro de documento antes e passar o id.
- Relatório de hoje: NOVO (VEND-024 trata a falta de envio do e-mail; VEND-235 trata o status 'declined'; nenhum cita o NOT NULL)

### A2-005 · [alto] objection-handler sempre responde "Contact not found": embed sem FK
- **Verificação:** confirmado 2/2. Confirmei a evidência central. Na main, objection-handler embute contact_behavior(*) num select de contacts. Em produção, contact_behavior é uma tabela comum (relkind r) com coluna contact_id, mas não tem nenhuma FK. Sem FK, o PostgREST não acha a relação e o select falha com PGRST200. O código não checa o error: lê só data, que vem null, e a linha 52 devolve 404 "Contact not found" para qualquer contato. A recomendação de objeção fica quebrada nas duas telas da UI que chamam a função. Gravidade alto: a feature falha 100% das vezes e o usuário vê uma mensagem errada; não há perda de dado. NÃO…
- **Correção do contestador:** O achado confere. Dois detalhes a ajustar: (a) o insert da linha 126 nunca chega a rodar hoje, porque a função já sai com 404 na linha 52; quando o embed for corrigido, ele vai falhar por coluna inexistente, sem aparecer, porque está dentro de bestEffortWrite. (b) Ponto vizinho não citado: a linha 130 lê contact.behavior?.dominant_style, mas a chave do embed é contact_behavior, então behavioral_profile sairia sempre 'Não Identificado'.
- Camada: Contrato edge→banco (PostgREST embed)
- Situação: implementado com falha
- Evidência: `supabase/functions/objection-handler/index.ts:47` faz `.select('*, contact_behavior(*), contact_personality(*)')` em contacts. Em produção `contact_behavior` não tem nenhuma FK (pg_constraint vazio nos dois sentidos); `contact_personality` tem (`contact_personality_contact_id_fkey`). O PostgREST recusa o embed (PGRST200), `contact` fica null e `:52` devolve 404. Chamado por `src/components/crm/NextBestAction.tsx:112` e `src/components/nlp/copywriting/CopywritingObjectionTab.tsx:43`. Além disso `:126` grava `user_id` em `crm_objection_intelligence`, coluna que não existe (best-effort, falha muda); tabela com 0 linhas.
- Efeito para o usuário: o tratamento de objeção por IA (Next Best Action e aba Copywriting) nunca gera resposta.
- O que falta: criar a FK `contact_behavior.contact_id → contacts.id` (migration) ou buscar contact_behavior em query separada; remover `user_id` do insert.
- Relatório de hoje: NOVO

### A2-006 · [medio] Mesmo defeito de FK quebra os insights de marketing
- Camada: Contrato front→banco (embed)
- Situação: implementado com falha
- Evidência: `src/hooks/useMarketingInsights.ts:67-72` usa `contact:contacts!inner(user_id)` a partir de `contact_behavior` e faz `if (error) throw error`; sem FK o PostgREST devolve PGRST200.
- Efeito para o usuário: o bloco de distribuição DISC/VAK/motivação dos insights de marketing fica em erro.
- O que falta: a mesma FK do A2-005 resolve.
- Relatório de hoje: NOVO

### A2-007 · [medio] Assistente de IA não recebe contexto da empresa (companies.name/city/state)
- Camada: Contrato edge→banco
- Situação: implementado com falha
- Evidência: `supabase/functions/ai-assistant/index.ts:110` faz embed `company:companies(name, industry)` e `:117` seleciona `name, industry, city, state, ...` em companies. Em produção companies tem `nome_crm`, `razao_social`, `nome_fantasia`, `industry`, mas não `name`, `city` nem `state`. O erro não é lido (`{ data: entityData }`, `:123-131`), então `contextBlock` fica vazio.
- Efeito para o usuário: no chat de IA aberto em um contato ou empresa, a resposta ignora o registro em foco, sem aviso.
- O que falta: trocar por `nome_crm`/`razao_social` (cidade/UF vêm de company_addresses) e tratar o erro.
- Relatório de hoje: NOVO

### A2-008 · [medio] Visão 360 e Cross-Reference (Inteligência) usam colunas inexistentes
- Camada: Contrato front→external-data→banco
- Situação: implementado com falha
- Evidência: `src/hooks/useEntity360.ts:104` select/order `occurred_at` em interactions (não existe); `:128` e `:204` `companies` com `name` (não existe); `:153` deals com `title, stage, value` (prod: `titulo, valor, pipeline_stage`). `src/hooks/useCrossReference.ts:92` deals com `title, value, stage`. O seletor de entidade usa `nameCol = 'name'`/`'title'` para companies/deals em `src/components/intelligence/Entity360Tab.tsx:93-98` e `CrossRefTab.tsx:84-89, 203`.
- Efeito para o usuário: na aba Inteligência, buscar empresa ou negócio no seletor não retorna nada, e a visão 360 sai sem timeline, sem negócios e sem nome de empresa.
- O que falta: mapear para `nome_crm`, `titulo`, `valor`, `pipeline_stage` e `created_at`/`data_interacao`.
- Relatório de hoje: NOVO para useEntity360 e para deals no useCrossReference; o `occurred_at` do useCrossReference JÁ NO RELATÓRIO VEND-025/BANC-121

### A2-009 · [medio] Painel de saúde do cron comportamental (admin) sem permissão para as RPCs
- Camada: Contrato front→banco (RPC)
- Situação: implementado com falha
- Evidência: `get_behavioral_regen_cron_health()` e `simulate_behavioral_regen_alert(_alert_type,_severity)` têm ACL `{postgres=X, service_role=X}`, `has_function_privilege('authenticated')=false`. Chamadas pelo navegador em `src/components/admin/BehavioralRegenCronHealth.tsx:45` e `:57` (página `src/pages/admin/BehavioralRegenAudit.tsx`).
- Efeito para o usuário: o card de saúde do cron e o botão "Simular alerta" dão "permission denied" até para admin.
- O que falta: GRANT EXECUTE a authenticated com guarda `has_role(auth.uid(),'admin')` dentro da função, ou chamar via edge com service role.
- Relatório de hoje: NOVO (EDGE-145 diz que as funções existem, sem citar o GRANT)

### A2-010 · [medio] territory-optimization chama `get_territory_performance` sem o parâmetro obrigatório
- Camada: Contrato edge→banco (RPC)
- Situação: implementado com falha
- Evidência: prod: `get_territory_performance(p_territory_id uuid)`, 0 defaults. `supabase/functions/territory-optimization/index.ts:232` chama `externalDb.rpc("get_territory_performance", {})` e `:235` lança o erro. O ramo só roda se `EXTERNAL_SUPABASE_URL/KEY` estiverem setados (valor do secret NÃO VERIFICADO; o proxy external-data funciona, o que indica que estão).
- Efeito para o usuário: a otimização de território por IA falha sempre (o hook converte o erro em tela vazia).
- O que falta: chamar por território (loop) ou criar overload sem parâmetro.
- Relatório de hoje: JÁ NO RELATÓRIO EDGE-135/EDGE-134 (citam as RPCs e o cliente externo, não o parâmetro faltante) → complemento NOVO

### A2-011 · [medio] Realtime em tabelas fora da publicação e filtro em coluna inexistente
- Camada: Contrato front→Realtime
- Situação: implementado com falha
- Evidência: publicação `supabase_realtime` (public) só tem companies, contacts, interactions, alerts, insights, health_alerts, whatsapp_messages, smart_notifications. Escutas fora dela:

| Tabela | Onde | Problema extra |
|---|---|---|
| crm_cadence_rules | src/components/crm/CadenceRulesConfig.tsx:155 | — |
| crm_objection_intelligence | src/components/crm/RelationshipKPIsDashboard.tsx:174 | filtro `user_id=eq.` em coluna inexistente |
| neuro_behavioral_history | src/components/crm/RelationshipKPIsDashboard.tsx:189 | filtro `user_id=eq.` em coluna inexistente |
| stakeholder_alerts | src/hooks/useRealtimeNotifications.ts:205 | — |

- Efeito para o usuário: os "eventos ao vivo" do painel de KPIs de relacionamento e as notificações de stakeholder nunca aparecem sem recarregar. Se o servidor Realtime rejeitar o filtro inválido, o canal inteiro do painel cai junto (NÃO VERIFICADO em runtime).
- O que falta: incluir as tabelas na publicação (migration) ou remover as escutas; trocar o filtro por `contact_id` ou remover.
- Relatório de hoje: NOVO

### A2-012 · [medio] Gravações best-effort de edges falham por NOT NULL omitido
- Camada: Contrato edge→banco
- Situação: implementado com falha (falha silenciosa)
- Evidência (coluna NOT NULL sem default, sem trigger BEFORE INSERT; tabela com 0 linhas em prod):

| Tabela | Coluna(s) omitida(s) | Onde | Linhas em prod |
|---|---|---|---|
| device_login_notifications | event_type | supabase/functions/detect-new-device/index.ts:78 | 0 (user_known_devices = 4) |
| document_views | document_id, user_id | supabase/functions/get-signature/index.ts:84 | 0 |
| semantic_search_cache | query_embedding_hash | supabase/functions/semantic-search/index.ts:214 | 0 |
| access_blocked_log | block_reason (grava em `reason`) | supabase/functions/validate-access/index.ts:62 e :81 | 0 |

- Efeito para o usuário: aviso de login em dispositivo novo nunca é criado, leitura do documento de assinatura não é registrada, a busca semântica não usa cache (custo de IA a cada busca) e bloqueios de IP/geo não ficam no log.
- O que falta: preencher as colunas nos inserts (ou default/nullable por migration).
- Relatório de hoje: NOVO (SEGU-206 e SEGU-063/064 tratam policies e UI, não o NOT NULL)

### A2-013 · [baixo] connection-introspect lê `information_schema` pelo PostgREST
- Camada: Contrato edge→banco externo
- Situação: implementado com falha
- Evidência: `supabase/functions/connection-introspect/index.ts:98` e `:110` fazem `externalClient.from("information_schema.tables")`/`("information_schema.columns")`. O PostgREST resolve isso como uma tabela de nome "information_schema.tables" no schema exposto, não como o catálogo. O erro não é lido, então `tableList` fica vazio.
- Efeito para o usuário: "Re-descobrir schema" de uma conexão Supabase volta sempre sem tabelas.
- O que falta: usar RPC de introspecção ou o endpoint OpenAPI (`/rest/v1/`). Não testado contra uma conexão real.
- Relatório de hoje: NOVO (EDGE-096 dá a edge como implementada)

### A2-014 · [baixo] Filtros por valor que o CHECK nunca aceita (resultado sempre vazio)
- Camada: Contrato front→banco
- Situação: implementado com falha
- Evidência:

| Onde | Filtro | CHECK em prod | Efeito |
|---|---|---|---|
| src/hooks/useClosingScoreAlerts.ts:31 e :58 | alerts.type = 'closing_score' | alerts_type_check não tem closing_score; 0 linhas | card de alertas de Closing Score sempre vazio; "dispensar" não faz nada |
| src/components/lead-score/LeadScoreWidget.tsx:42 | interactions.type = 'deal' | interactions.type aceita whatsapp, call, email, meeting, note, social, system, commercial, sdr_alert | fator "negócios ativos" do lead score sempre 0 |
| ContactEmailThreadsSection.tsx:45, email-thread-summary/index.ts:95, usePreContactBriefing.ts:160 | 'email_received', 'email_sent', 'video_call' em `.in()` | idem | inofensivo (a lista também tem 'email'/'call'/'meeting') |

- Efeito para o usuário: dois widgets mostram zero/vazio mesmo com dados.
- O que falta: produtor de alertas `closing_score` + CHECK; contar negócios em `deals`.
- Relatório de hoje: NOVO (VEND-062 trata o ranking de Closing Score, não o card de alertas)

### A2-015 · [baixo] View `v_bitrix_coverage` não existe e não está na allowlist
- Camada: Contrato front→external-data
- Situação: implementado com falha
- Evidência: `src/hooks/useQualidadeCadastral.ts:111` consulta `v_bitrix_coverage`; não há relação com esse nome em nenhum schema de produção nem em `ALLOWED_TABLES`; o hook lança o erro (`:115`).
- Efeito para o usuário: o card "vínculo Bitrix" da Qualidade Cadastral fica em erro.
- O que falta: remover o card. Pela nota de memória do dono (Bitrix24 sai do ecossistema, decisão de 28/11/2026), isso é descomissionamento, não conserto.
- Relatório de hoje: NOVO

### A2-016 · [baixo] types.ts desatualizado em relação ao banco
- Camada: Contrato tipos→banco
- Situação: parcial
- Evidência: usadas no código e ausentes no types.ts: tabelas `social_insights` (src/hooks/useSocialInsights.ts:45), `external_data_audit_log`, `incoming_webhook_nonces`, `sequence_email_reservations` (só edges); RPCs usadas pelo front e ausentes: `confirm_sequence_manual_step`, `enroll_sequence_contact`, `resume_sequence_email`, `merge_records_atomically`, `persist_company_composite`, `get_activity_overview` (mais 12 só de edges). No types e inexistentes no banco: `ai_gateway_metrics_2026_07`, `vw_suppliers`, `vw_suppliers_completo`. O helper `src/lib/rodizioRpc.ts` diz que as views/RPCs do rodízio não estão no types, mas estão (cast desnecessário).
- Efeito para o usuário: nenhum direto; os casts `as never`/`as unknown` escondem do typecheck os erros de coluna deste relatório (ex.: `useTeamDashboard.ts:54`).
- O que falta: regerar types.ts e remover os casts.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-002 (a lista acima é atual)

### Já registrados hoje (confirmados de novo em produção)

| Contrato quebrado | Onde | ID |
|---|---|---|
| interactions.tipo | src/hooks/useInboundActivityHeatmap.ts:75 | FRON-159 / VEND-240 / BANC-121 |
| interactions.occurred_at (cross-reference) | src/hooks/useCrossReference.ts:40 | VEND-025 / BANC-121 |
| cadence_enrollments.created_at | src/hooks/useCadenceEnrollments.ts:23 | FRON-161 / VEND-025 |
| vw_companies_duplicatas.user_id / company_id | useCompaniesDuplicatasView.ts:10, useCompanyIntelligence.ts:333 | FRON-158 |
| vw_companies_completo.user_id | src/hooks/useCompaniesCompletoView.ts:15 | FRON-157 |
| vw_search_contacts.user_id | src/components/search/GlobalSearch.tsx:258 | FRON-010 |
| deals.value / stage | src/hooks/useTeamDashboard.ts:54 | VEND-014 |
| products: category_name, sale_price, suggested_price, stock_quantity, order_count, target_audience, use_cases, key_benefits, tags, is_deleted | supabase/functions/generate-offer-suggestions/index.ts:67-70 | VEND-252 |
| mcp-server: companies.name/intent_score, deals.title/value/stage | supabase/functions/mcp-server/index.ts:60-123 | EDGE-085 / VEND-238 / VEND-247 |
| seed_win_loss_defaults sem EXECUTE para authenticated | src/hooks/useWinLoss.ts:235 | VEND-012 |
| reopen_task fora da allowlist (cai no fallback) | src/hooks/useTasks.ts:311 | VEND-023 / EDGE-114 |
| purchase_history fora da allowlist | src/components/contact-detail/ContactCommercialTab.tsx:72 | VEND-054 |
| document_signatures.status = 'declined' (CHECK) | useDocumentTemplates.ts:225, submit-signature/index.ts:100 | VEND-235 |
| migration_password_reset_log inexistente | supabase/functions/clear-must-reset-flag/index.ts:69 | BANC-170 / EDGE-037 |
| check-notifications → send-push-notification com anon key (401; 718 respostas 401 nas últimas 24h em function_edge_logs) | check-notifications/index.ts:179 | EDGE-126 |

### Conferido e OK
- 89 edges chamadas por invoke/fetch: todas têm `supabase/functions/<nome>/index.ts`.
- 6 buckets usados (company-logos, contact-avatars, interaction-attachments, interaction-audios, documents, whatsapp-audio): todos existem em `storage.buckets`.
- 167 RPCs: todas existem em public; só os 5 casos acima têm problema de parâmetro ou de permissão. As 5 RPCs "canônicas" (`persist_company_composite`, `merge_records_atomically`, `enroll_sequence_contact`, `confirm_sequence_manual_step`, `resume_sequence_email`) estão fora de ALLOWED_RPCS, mas

## A3 · Edge functions, crons e logs (17)

### A3-001 · [medio] Push nunca é entregue: send-push-notification responde 401 a ~720 chamadas/dia, e quem chama é check-health-alerts, não check-notifications
- **Verificação:** confirmado 2/2 · gravidade ajustada de alto para medio. A evidência central se reproduz. Em function_edge_logs, todas as chamadas a send-push-notification voltam 401 e caem no minuto :17, que é o horário do cron 2449 (singu-edge-check-health-alerts, '17 * * * *', ativo). São cerca de 30 por hora, ou ~720 por dia, sem nenhuma resposta 2xx. O user-agent é o próprio Deno/SupabaseEdgeRuntime, ou seja, a chamada parte de uma edge function e não do navegador. Não há chamada no minuto :07 (cron 2448, check-notifications), então o relatório anterior errou ao atribuir as 401 a check-notifications:179. Rebaixo de alto para medio: push_subscriptions tem 0 li…
- **Correção do contestador:** Rebaixar para medio. Com push_subscriptions vazio, o push não seria entregue nem com a autenticação corrigida, então o efeito imediato é feature morta mais ~720 invocações 401 por dia. No dia 28/11 foram 328 chamadas, não ~720, provavelmente porque o cron começou no meio do dia. Os ~720 por dia valem a partir de 29/11 (conferido de 04/12 a 05/12). A causa do 401 não está provada. A hipótese principal é que send-push-notification está fora do config.toml (verify_jwt=true por padrão) e a service key não é JWT, o que precisa ser confirmado antes do patch.
- Edge: send-push-notification (+ check-health-alerts) · Situação: com falha
- Evidência: `function_edge_logs` 28/11–05/12: `send-push-notification` POST 401 = 716–720 por dia, 0 respostas 2xx em 7 dias; UA `Deno/... SupabaseEdgeRuntime` e todas no minuto :17 (05/12 00–12h: 360×401 no minuto 17), que é o horário do cron 2449 (`check-health-alerts`, `17 * * * *`). `check-notifications` (minuto :07) devolve `totalNotifications:0` em todas as execuções (`net._http_response`), então não origina essas chamadas. O chamador é `check-health-alerts/index.ts:251` (`supabase.functions.invoke` com cliente service role, `:115-117`); a guarda é `withAuthOrServiceRole` (`send-push-notification/index.ts:25`). As 401 executam a função (`execution_time_ms` ≈195, `execution_id` presente), logo a recusa é da guarda, não do gateway. Causa exata da recusa do token service role: NÃO VERIFICADO (não é possível ler o valor do secret). Além disso `push_subscriptions` = 0 linhas.
- Efeito no negócio: alerta de cliente em risco nunca chega por push; ~5 mil chamadas inúteis por semana.
- O que falta: fazer a chamada edge→edge passar na guarda (testar com o mesmo header que `template-success-notifications/index.ts:209` usa) e ter ao menos uma assinatura de push.
- Relatório de hoje: JÁ NO RELATÓRIO EDGE-017 / EDGE-126 para o sintoma, mas com causa errada (atribuem as 401 à anon key de `check-notifications:179`); a origem em `check-health-alerts` e a recusa do service role são NOVO.

### A3-002 · [alto] check-health-alerts gera ~11,5 mil alertas duplicados por dia porque lê só 1.000 linhas (dedupe, contatos e interações truncados)
- **Verificação:** confirmado 2/2. O achado se confirma no código de main e no banco de produção. A função faz três leituras via PostgREST sem paginação e sem .range(). O banco mostra 24 execuções por dia (todo hh:17) que inserem de 440 a 630 alertas cada, de 10,8 mil a 13,1 mil alertas por dia. São sempre de 983 a 1.000 contatos distintos por dia, com 1 tipo de alerta por contato. Cada contato recebe em média 11 alertas por dia e no máximo 23, ou seja, a dedupe de 24h não funciona. O limite de 1.000 linhas vale porque supabase/config.toml não define max_rows (padrão 1.000) e o padrão aparece nos dados. Há impacto além do que …
- **Correção do contestador:** As linhas citadas estão levemente deslocadas no main atual. As queries ficam em index.ts:141-153 (não 142-152), a dedupe recentAlertSet em :172-174 (não 168-170) e o skip em :205. O faixa diária de 10.778-12.134 omite 27/11, com 13.108. Falta no achado o efeito colateral principal: cada alerta duplicado dispara um push (push_notifications=true nos 23 settings, index.ts:251), ~500 pushes por hora. O mesmo teto de 1.000 também corta contacts: só ~1.000 dos 4.755 são avaliados, e por isso o número de contatos distintos por dia é sempre ~1.000. Também corta interactions: 1.000 de 10.461, o que distorce o score.
- Edge: check-health-alerts · Situação: com falha
- Evidência: `check-health-alerts/index.ts:142-152` busca `contacts`, `interactions` e `health_alerts` (24 h) sem paginação → teto de 1.000 linhas do PostgREST. Prod: `health_alerts` = 153.348 linhas; por dia (27/11–04/12) 10.778–12.134 alertas para **exatamente 996–1.000 contatos distintos**; `contacts` = 4.755 e `interactions` = 10.461, logo só 1.000 de cada entram no cálculo. Como o dedupe (`recentAlertSet`, `:168-170`) só enxerga 1.000 dos ~11 mil alertas das últimas 24 h, cada execução horária recria ~440–520 alertas (`net._http_response`: `"alertsCreated":521`, `441`).
- Efeito no negócio: a lista de alertas de saúde é ruído (≈11 alertas por contato por dia), 3.755 contatos nunca são avaliados e o score usa interações truncadas.
- O que falta: paginar as três leituras (ou mover para RPC) e índice único por (user, contato, tipo, dia); limpar as duplicatas exige decisão do dono.
- Relatório de hoje: JÁ NO RELATÓRIO VEND-079 (sintoma: 150 mil linhas); a causa raiz (teto de 1.000 linhas, inclusive em contatos/interações) é NOVO.

### A3-003 · [medio] sync-social-interests não consegue chamar generate-offer-suggestions (401 + 429)
- Edge: sync-social-interests → generate-offer-suggestions · Situação: com falha (downstream)
- Evidência: janela 28/11 12:30–29/11 12:29: `sync-social-interests` 316×200 e, no mesmo período, `generate-offer-suggestions` 160×401 e 157×429, nenhuma 2xx. Chamada em `sync-social-interests/index.ts:115` (`supabase.functions.invoke` com cliente service role). Em `generate-offer-suggestions/index.ts:92` o rate-limit por IP (10/min, `:36`) roda **antes** da auth (`:96`), então a rajada do lote recebe 429; o resto recebe 401 (mesma recusa do service role do A3-001). `offer_suggestions` = 144, último registro 26/11 (antes do lote de 2.320 contatos de 29/11).
- Efeito no negócio: a sincronização social de 2.320 contatos não gerou nenhuma sugestão de oferta.
- O que falta: autenticar a chamada interna de forma aceita pela guarda e isentar chamador interno do rate-limit por IP.
- Relatório de hoje: NOVO (contradiz EDGE-155, que diz que `withAuthOrServiceRole` resolve o downstream).

### A3-004 · [alto] territory-optimization falha em 100% das execuções
- **Verificação:** confirmado 2/2. O achado se confirma. Nos logs de 7 dias há 158 POST com 500, 6 POST com 401 e nenhum POST com 200. O código atual de main bate com as linhas citadas. O log da função mostra a mensagem exata: a RPC get_territory_performance é chamada com {}, mas no banco ela exige p_territory_id e não tem valor padrão, então o PostgREST devolve PGRST202. A função relança o erro na linha 236 e o catch das linhas 336-338 devolve 500. A tela /territory-optimization nunca carrega. Não é crítico: não há vazamento nem perda de dado, a funcionalidade apenas está fora do ar.
- **Correção do contestador:** A mensagem exata agora está verificada: PGRST202, "Could not find the function public.get_territory_performance without parameters". O erro vem de pRes, relançado na linha 236. Não vem de tRes nem de falha de credencial: get_territories com {} passa. A causa raiz é contrato errado da RPC, não indisponibilidade do banco externo. get_territory_performance exige p_territory_id e é chamada com {}. Mesmo com essa chamada corrigida, os tipos TerritoryRow e TerritoryPerformanceRow continuam fora do contrato real. get_territories devolve territory_id e territory_name, não id e name. get_territory_performance devolve companies, active_deals, pipeline_value, won_deals_month e revenue_month, não conversion_rate. Ou seja, a função também entregaria métricas vazias ou erradas. Contexto dos números: o último POST foi em 2026-12-02 16:46Z. Depois disso só aparecem OPTIONS (11 entre 12-03 e 12-04), e n…
- Edge: territory-optimization · Situação: com falha
- Evidência: 7 dias: 158×500 e 6×401 em POST. Nas janelas em que o método foi separado, 30/11: 95 OPTIONS 200, **0** POST 200, 66 POST 500, 5 POST 401; 02/12: 38 OPTIONS, **0** POST 200, 32 POST 500. O `catch` final (`territory-optimization/index.ts:336-338`) devolve 500; o caminho que lança é a RPC no banco externo (`:229-236`, `get_territories`/`get_territory_performance` com `EXTERNAL_SUPABASE_SERVICE_ROLE_KEY`). Mensagem de erro exata: NÃO VERIFICADO (a consulta a `function_logs` devolveu Bad Gateway 3 vezes).
- Efeito no negócio: a tela de Otimização de Território nunca entrega recomendação; o usuário tentou ~170 vezes em 7 dias.
- O que falta: ler o erro da RPC externa (log), corrigir RPC/credencial e mostrar o erro na UI.
- Relatório de hoje: JÁ NO RELATÓRIO EDGE-134 (trata do erro virar EMPTY); a falha total em produção é NOVO.

### A3-005 · [medio] validate-access e detect-new-device recebem milhares de chamadas/dia de datacenters, com 25% de 429, para 2 usuários ativos
- Edge: validate-access, detect-new-device · Situação: parcial
- Evidência: 30/11: `validate-access` 3.782 POST 200, 1.491 POST 429, 551 POST 401; `detect-new-device` 1.013 POST 200, 52 POST 429. 03/12: origem por ASN = "Microsoft Corporation" / "Microsoft Limited" (Azure) e "Amazon Data Services Ireland", UAs de navegador. `auth.users` com login nos últimos 7 dias = 2. `src/hooks/useAuth.tsx:101-121` chama `validate-access` uma vez por carga; o limite é 20/min por usuário (`validate-access/index.ts:14`). `.github/workflows/ci.yml:148-162` roda E2E com `VITE_SUPABASE_URL` e `TEST_USER_EMAIL` reais. Que o tráfego é do E2E/CI contra produção: inferência pelo ASN, NÃO VERIFICADO.
- Efeito no negócio: testes automatizados consomem produção e geram 429; `validate-access` é fail-open (`useAuth.tsx:109,119`), então 1 em cada 4 checagens de política de acesso é pulada.
- O que falta: apontar E2E para staging/branch e tornar a política fail-closed quando ativa.
- Relatório de hoje: JÁ NO RELATÓRIO INFR-048 (E2E fora de produção) e SEGU-063 (fail-open); os volumes e os 429 são NOVO.

### A3-006 · [medio] Um Postgres desconhecido (pg_net, AWS Seoul) chamava as 14 edges agendadas com segredo errado até 04/12
- Edge: as 14 de cron (2444–2457) + 3 do Zapp (`embed-message`, `process-pending-media`, `generate-daily-summary`) · Situação: com falha (resolvido sozinho em 04/12 ~13h)
- Evidência: janela 03/12–04/12: UA `pg_net/0.20.4`, ASN "AWS Asia Pacific (Seoul) Region" → 2.112×401 em 14 caminhos e 290×404 em 3 caminhos; as chamadas legítimas vêm de "A100 ROW … BRASIL" (1.060×200). Padrão ≈2 chamadas extras por execução de cada job (ex.: `sequence-processor` 288×200 + 573×401/dia). Última ocorrência: 04/12 13h; depois disso, 0. Nenhuma função deste banco chama `embed-message`/`process-pending-media` (`pg_proc`), e os crons `zapp-*` 1–5 estão inativos.
- Efeito no negócio: havia outro banco (provável cópia/legado) disparando os lotes de produção; se o segredo dele estivesse certo, os lotes rodariam em dobro.
- O que falta: identificar o projeto de origem e remover os jobs dele.
- Relatório de hoje: NOVO.

### A3-007 · [medio] 88 das 114 edges não receberam nenhuma chamada em 7 dias; 51 nunca gravaram nada
- Edge: ver matriz (situação "nunca rodou"/"nunca rodou\*") · Situação: nunca rodou
- Evidência: `function_edge_logs` 28/11–05/12: só 26 slugs do repo aparecem. Tabelas-alvo com 0 linhas, entre outras: `ai_chat_threads`, `conversation_analyses`, `disc_analysis_history`, `insights`, `meeting_summaries`, `email_thread_summaries`, `sales_playbooks`, `deal_rooms`, `document_signatures`, `win_loss_records`, `lead_scores`, `intent_signals`, `incoming_webhooks`, `mcp_tool_calls`, `whatsapp_messages`, `social_profiles`, `sms_campaigns`, `csat_surveys`, `abm_accounts`, `churn_risk_scores`.
- Efeito no negócio: a maior parte das funções de IA e automação nunca foi usada em produção; "existe no código" não prova que funciona.
- O que falta: smoke real por função (uma chamada autenticada + checagem da tabela) antes de declarar pronto; decidir quais remover.
- Relatório de hoje: NOVO como visão consolidada de uso real (itens isolados aparecem em vários IDs, ex. IA_I-018, EDGE-079, EDGE-096).

### A3-008 · [medio] Crons de RevOps/marketing rodam ~420 vezes/dia sem produzir nada porque o insumo está vazio
- Edge: mql-evaluator, revops-snapshot-builder, forecast-snapshot-cron, cs-health-recalc, nurturing-runner, sequence-processor, weekly-digest, lead-score-cron · Situação: parcial
- Evidência: respostas (`net._http_response`): `{"ok":true,"evaluated":0,"qualified":0,"users":0}`, `{"snapshots":0}`, `"Nada a processar"`, `"No users eligible"`. Insumos: `mql_criteria` 0, `forecast_periods` 0, `cs_accounts` 0, `cs_health_signals` 0, `nurturing_workflows` 0, `weekly_report_settings` 0, `lead_scores` 0. `interactions` sem nenhum registro novo desde 2026-04-12 15:26 (10.461 linhas), então `lead-score-cron/index.ts:24-33` (janela de 60 dias) enfileira 0; `deals` também parou em 12/04.
- Efeito no negócio: funil RevOps, forecast, saúde de CS, nurturing e digest ficam vazios mesmo com cron "verde"; e o CRM não registra interação há ~8 meses.
- O que falta: configurar os insumos (critérios MQL, períodos de forecast, contas CS, workflows) ou desligar os jobs; descobrir por que `interactions` parou em abril.
- Relatório de hoje: JÁ NO RELATÓRIO VEND-034, VEND-035, VEND-124, EDGE-035, MARK-025, MARK-072, VEND-038 (por função); a parada de `interactions` desde 12/04 é NOVO.

### A3-009 · [medio] Canal de e-mail dos alertas de saúde nunca dispara: nenhuma configuração tem e-mail, e 5 de 23 são de usuários apagados
- Edge: check-health-alerts · Situação: com falha
- Evidência: `health_alert_settings` = 23 linhas, todas `email_notifications=true`, **0** com `email_address` preenchido; 5 com `user_id` sem `auth.users`. O envio exige `email_address` (`check-health-alerts/index.ts:230`). Respostas do cron: `"notificationsSent":0` em todas.
- Efeito no negócio: o alerta de saúde não chega nem por e-mail nem por push (A3-001); só aparece se o usuário abrir a tela.
- O que falta: preencher o e-mail a partir do perfil (ou exigir na tela) e limpar configurações órfãs.
- Relatório de hoje: NOVO (EDGE-031 trata do provedor de e-mail, não da ausência de destinatário).

### A3-010 · [baixo] Alertas de saúde com "null" no nome do cliente
- Edge: check-health-alerts · Situação: com falha (cosmético)
- Evidência: `check-health-alerts/index.ts:93` monta `` `${contact.first_name} ${contact.last_name}` `` sem tratar nulo; resposta do cron lista `"Danilo null"`, `"Cecília Rivera null"`, `"social@aurobindo.com null"`.
- Efeito no negócio: título do alerta aparece como "Saúde Crítica: Danilo null".
- O que falta: concatenar só partes preenchidas.
- Relatório de hoje: NOVO.

### A3-011 · [baixo] bulk-revalidate responde 200 mas a fila de validação não cresce desde 25/11
- Edge: bulk-revalidate · Situação: parcial
- Evidência: POST 200 = 15 (30/11), 9 (02/12) e dezenas por dia nos outros dias; `validation_queue` = 4 linhas, último `created_at` 25/11 18:45; `email_verifications` = 1, `phone_validations` = 1. Se é dedupe esperado ou insert perdido: NÃO VERIFICADO.
- Efeito no negócio: o botão "revalidar em massa" parece funcionar e não enfileira nada.
- O que falta: retornar e mostrar quantos itens foram enfileirados.
- Relatório de hoje: NOVO.

### A3-012 · [baixo] Pré-voo CORS sem a chamada real em várias edges do front
- Edge: comissoes-gestao, win-loss-record-deal, system-health, external-data · Situação: NÃO VERIFICADO
- Evidência: 02/12: `comissoes-gestao` OPTIONS 1×404 e 1×200, 0 POST; `win-loss-record-deal` 1 OPTIONS, 0 POST (e `win_loss_records` = 0); 30/11: `system-health` 4 OPTIONS, 0 POST/GET do navegador; `external-data` 6.784 OPTIONS para 3.523 POST. Os logs não trazem o header `Origin`, então não dá para provar bloqueio CORS (`_shared/auth.ts:80-93` devolve `https://singu-v2.vercel.app` para origem fora da lista).
- Efeito no negócio: se for CORS, quem acessa por outro domínio não salva Win/Loss nem vê comissões.
- O que falta: logar a origem recusada e comparar com o domínio de produção.
- Relatório de hoje: NOVO.

### A3-013 · [baixo] "job startup timeout" derrubou 3 crons em 01/12
- Edge: process-webhook-dlq, sequence-processor (+ SQL `auto_resolve_ai_gateway_alerts`) · Situação: falha pontual
- Evidência: `cron.job_run_details` 7d: 2 falhas cada, `return_message = 'job startup timeout'`, 01/12 11:57–12:01; o restante 100% `succeeded`.
- Efeito no negócio: janela de ~5 min sem drenagem de DLQ/sequências; sem impacto persistente visto.
- O que falta: nada imediato; monitorar `job_run_details` por status `failed`.
- Relatório de hoje: NOVO.

### A3-014 · [baixo] bitrix-outbound e send-survey deployadas com verify_jwt=false fora do config.toml
- Edge: bitrix-outbound, send-survey · Situação: drift deploy x repo
- Evidência: `list_edge_functions`: ambas `verify_jwt=false` (deploy 04/12 11:32); `supabase/config.toml` não tem bloco para elas (padrão `true`). O código valida JWT (`withAuth`). Pela memória do usuário, o Bitrix24 sai do ecossistema (nota de 28/11), então `bitrix-outbound` não merece hardening.
- Efeito no negócio: nenhum hoje; o próximo deploy pelo config pode mudar o comportamento.
- O que falta: alinhar `config.toml` com o que está no ar.
- Relatório de hoje: NOVO.

### A3-015 · [baixo] clear-must-reset-flag grava em tabela que não existe
- Edge: clear-must-reset-flag · Situação: com falha
- Evidência: `clear-must-reset-flag/index.ts:69` `.from("migration_password_reset_log")`; `pg_class` não tem a tabela em `public`. 0 chamadas em 7d.
- Efeito no negócio: o fluxo de senha forçada pós-migração não registra a troca.
- O que falta: criar a tabela ou remover a escrita.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-170 / EDGE-037.

### A3-016 · [baixo] dual-write-proxy (Singu, sem código no repo) já autentica; sem uso em 7 dias
- Edge: dual-write-proxy (deployada v24, `verify_jwt=false`) · Situação: órfã
- Evidência: `get_edge_function`: usa `requireWebhookSecret(req, "DUAL_WRITE_SECRET", "x-dual-write-secret")`, Zod e whitelist `DUAL_WRITE_TABLES`; escreve no banco `LEGACY_SUPABASE_URL` com `LEGACY_SERVICE_ROLE_KEY`. 0 chamadas em 7 dias. `ESTADO_ATUAL.md:254` ("handler sem autenticação alguma") está desatualizado.
- Efeito no negócio: nenhum uso; continua guardando credencial de service role do banco legado.
- O que falta: decidir aposentar (remover deploy e secrets LEGACY_*).
- Relatório de hoje: JÁ NO RELATÓRIO EDGE-025.

### A3-017 · [baixo] 9 edges órfãs (nenhum chamador)
- Edge: attribution-calculator, enrich-contacts, health-aggregate, auto-rebatch-behavioral, auto-regen-behavioral-profiles, process-behavioral-regen-queue, sync-product-catalog, coop003-executor, coop004-pacs-report · Situação: órfã
- Evidência: grep do slug em `src/`, `supabase/functions/`, `supabase/migrations/`, `.github/` só encontra o próprio código, `scripts/migration/functions/deploy-all.sh` ou inventário; nenhum job em `cron.job`; 0 chamadas em 7d. `products` (alvo de sync-product-catalog) tem 7.974 linhas, último 25/11.
- Efeito no negócio: código e secrets mantidos sem uso; catálogo de produtos não se atualiza sozinho.
- O que falta: agendar (comportamentais, catálogo) ou remover (attribution-calculator, enrich-contacts, health-aggregate).
- Relatório de hoje: JÁ NO RELATÓRIO EDGE-008, EDGE-074, EDGE-083, INFR-093; attribution-calculator órfã é NOVO.

## A4 · Banco de dados (30)

### A4-001 · [alto] Trigger de `companies` quebra toda mudança de `status`
- **Verificação:** confirmado 3/3 · gravidade ajustada de critico para alto. A evidência central se reproduz, e eu mesmo provoquei o erro. O trigger está ativo (tgenabled=O) e dispara AFTER UPDATE quando old.status muda. A função compara NEW.status = 'qualificado', mas companies.status é do enum company_status {ativo,inativo,suspenso}. A mesma comparação, rodada como SELECT puro no banco de produção, falha com 22P02. Toda troca de status (ativo<->inativo<->suspenso) aborta o UPDATE inteiro. Sobre o split-brain: as telas escrevem neste banco, não num externo. CompanyFormBasicTab expõe o campo status e 'status' está na lista de campos graváveis. O salvamento passa por c…
- **Correção do contestador:** Duas correções de detalhe. 1) A gravidade fica melhor como 'alto' do que 'critico': a falha afeta só UPDATEs que mudam status, sem perda de dado. 2) O destino da escrita: não há split-brain para esta operação. O formulário de empresa grava status em pgxfvjmuubtbowutlide via external-data, RPC persist_company_composite com cliente do usuário obrigatoriamente apontado para este projeto, então o bug atinge a UI de produção. Extra: o trigger não é criado por nenhuma migration do repo (drift de schema), o que deve entrar na correção.
- Objeto: trigger `trg_create_deal_on_qualification` (AFTER UPDATE ON `public.companies` WHEN `old.status IS DISTINCT FROM new.status`) → função `public.trigger_create_deal_on_qualification()`.
- Situação: a função compara `NEW.status = 'qualificado'` (linha 3 do corpo) e tenta criar um deal com `pipeline_stage='qualificado'`. A coluna `companies.status` é do enum `company_status` = {ativo, inativo, suspenso}. O literal 'qualificado' não existe no enum, então o cast falha (`22P02 invalid input value for enum`). O trigger só dispara quando o status muda, e aí aborta o UPDATE inteiro.
- Evidência: `plpgsql_check` sobre o trigger → 22P02. `pg_trigger.def` acima. A função não está em nenhuma migration do Singu (só aparece no REVOKE de `supabase/migrations/20260924181300_t204_fase1_revoke_remaining_trigger_functions.sql`), então veio do sistema legado ou de outro sistema. `audit_log`: 0 mudanças de `companies.status` em 30 dias. Isso é coerente com "toda tentativa falha", mas também com "ninguém tentou". O erro em tempo de execução é NÃO VERIFICADO (não executei UPDATE).
- Efeito no negócio: inativar ou suspender uma empresa (pela tela, importação ou API) falha com erro de banco. A "criação automática de negócio ao qualificar" nunca funcionou.
- O que falta: decidir se a regra existe. Se não existe, dropar o trigger. Se existe, reescrever com um valor válido (ou adicionar 'qualificado' ao enum) e mapear para um estágio real de `pipeline_stages`.
- Relatório de hoje: NOVO

### A4-002 · [critico] 53.404 empresas ativas sem dono: o vendedor não as enxerga
- **Verificação:** confirmado 3/3. A evidência central se confirma: o vendedor não enxerga as empresas da carteira. A única regra de leitura para usuários logados exige que a empresa seja do próprio usuário (auth.uid() = user_id) ou que ele seja admin. Não existe regra por equipe, território, SDR/closer, rodízio ou carteira compartilhada. A tela principal de Empresas passa pela edge function external-data, que lê com o login do próprio usuário neste mesmo projeto, então valem as mesmas regras de acesso. Erro no achado: o total citado está errado (75.527, quando o real é 57.475). Com isso, o impacto é bem maior que os ~71% cita…
- **Correção do contestador:** O total de empresas é 57.475, não 75.527; o achado parece ter trocado a ordem dos dígitos. Das 56.979 não excluídas (deleted_at IS NULL), 53.404 (93,7%) não têm dono e outras 3.574 apontam para um usuário inexistente em auth.users. A "~71% invisível" está subestimada: só 1 empresa pertence a um vendedor. Para os 16 vendedores, cerca de 99,99% da carteira fica invisível; só os 2 admins a veem. Os 3.606 órfãos se confirmam (3.574 entre as não excluídas). Ponto menor: o critério de "ativa" que confere com os 53.404 é deleted_at IS NULL. Pela coluna status='ativo', são 53.114 sem dono.
- Objeto: `public.companies.user_id` e as policies de SELECT de `companies`.
- Situação: de 75.527 empresas, 53.404 ativas têm `user_id IS NULL` e 3.606 têm um `user_id` que não existe em `auth.users`. Não há FK em `companies.user_id`. As policies exigem `auth.uid() = user_id` ou papel admin. Existem 18 usuários: 2 admins e 16 com papel salesperson.
- Evidência: `SELECT count(*) FROM companies WHERE user_id IS NULL AND status='ativo'` = 53.404; anti-join com `auth.users` = 3.606; `user_roles`: admin 2 / salesperson 16; `pg_constraint`: nenhuma FK sobre `companies.user_id`.
- Efeito no negócio: cerca de 71% da carteira fica invisível para qualquer vendedor; só os 2 admins veem tudo. Buscas, dashboards e rodízio rodam sobre uma fração da base.
- O que falta: regra de posse (atribuir dono, usar uma carteira compartilhada ou uma policy "empresa sem dono visível a todos os vendedores"), saneamento dos 3.606 donos inexistentes e FK `ON DELETE SET NULL`.
- Relatório de hoje: NOVO

### A4-003 · [alto] Criptografia de `connection_configs` quebrada
- **Verificação:** confirmado 2/2. Evidência central reproduzida no banco de produção. As três funções têm search_path=public, pg_temp e chamam pgp_sym_encrypt/pgp_sym_decrypt sem prefixo de schema. O pgcrypto está só em `extensions` e não existe nenhum public.pgp_sym_encrypt. O trigger BEFORE INSERT OR UPDATE OF config, secret_refs está ativo e chama pgp_sym_encrypt sempre que config||secret_refs <> '{}'. Logo, salvar uma conexão com qualquer config não vazia dá erro 42883 e a conexão não é gravada. Também ficam quebradas as RPCs encrypt/decrypt para admin. A tabela tem 0 linhas, o que bate com a ideia de que nenhum save func…
- **Correção do contestador:** Dois ajustes de detalhe, sem mudar a conclusão. (1) A decrypt_connection_config chama pgp_sym_decrypt, não pgp_sym_encrypt; a falha 42883 é a mesma. (2) O trigger só falha quando config||secret_refs é não vazio; uma conexão salva com config e secret_refs vazios ({}) passa.
- Objeto: trigger `trg_connection_configs_encrypt` → `public.connection_configs_encrypt_trigger()`; também `encrypt_connection_config` e `decrypt_connection_config`.
- Situação: as funções têm `search_path = public, pg_temp` e chamam `pgp_sym_encrypt`/`pgp_sym_decrypt` sem schema. A extensão `pgcrypto` está instalada só no schema `extensions`, então a chamada não resolve (`42883 function pgp_sym_encrypt(text, text) does not exist`).
- Evidência: `plpgsql_check` → 42883 nas 3 funções; linha 10 do corpo: `NEW.encrypted_config := pgp_sym_encrypt(combined::text, public._connection_encryption_key());`. `pg_extension`: pgcrypto em `extensions`. `connection_configs` tem 0 linhas.
- Efeito no negócio: salvar qualquer conexão (WhatsApp, e-mail ou outra integração configurada por `connection_configs`) com config ou segredo falha. O módulo Conexões não consegue persistir credenciais.
- O que falta: qualificar como `extensions.pgp_sym_encrypt` (ou incluir `extensions` no search_path) nas 3 funções e testar um insert real.
- Relatório de hoje: NOVO. Contradiz SEGU-016 e SEGU-015, que dão a criptografia como pronta.

### A4-004 · [medio] Intenção de e-mail das sequências nunca é gravada
- **Verificação:** confirmado 2/2 · gravidade ajustada de alto para medio. A evidência central confere no código e no banco de produção. A função `sequence_event_to_intent_signal()` que está no banco faz INSERT em `intent_signals(..., source, ..., metadata)`, mas a tabela tem as colunas `signal_source` e `signal_value`. Nenhuma das duas colunas usadas no INSERT existe. O erro é engolido por `EXCEPTION WHEN OTHERS THEN RETURN NEW`. O trigger existe e está ativo, e `intent_signals` tem 0 linhas. Rebaixo de alto para médio porque o defeito hoje está latente. Em produção há 0 sequências, 0 inscrições (`sequence_enrollments`) e 0 linhas em `sequence_events`. Mesmo com o …
- **Correção do contestador:** Faltou citar que `metadata` também não existe; a coluna correta é `signal_value` (jsonb, NOT NULL, default '{}'). O INSERT erra duas colunas: `source` deveria ser `signal_source` e `metadata` deveria ser `signal_value`. Outro ponto: `intent_signals`=0 não prova o bug sozinho. Hoje também não há nenhuma inscrição em `sequence_enrollments`, então a função retornaria antes do INSERT de qualquer forma. O impacto é latente; ainda não houve perda real em produção.
- Objeto: trigger `tg_sequence_events_to_intent` (AFTER INSERT ON `sequence_events`) → `public.sequence_event_to_intent_signal()`.
- Situação: o insert usa a coluna `source` em `intent_signals`, mas a coluna real é `signal_source`. O erro é engolido por `EXCEPTION WHEN OTHERS` (linha 46 do corpo), então nada aparece.
- Evidência: corpo, linha 41: `INSERT INTO public.intent_signals (user_id, contact_id, signal_type, source, weight, …)`; colunas de `intent_signals` sem `source`; `plpgsql_check` → 42703. `intent_signals` = 0 linhas.
- Efeito no negócio: abertura, clique e resposta de e-mail de cadência não viram sinal de intenção, e o lead score (que recalcula a partir de `intent_signals` via `tg_intent_signals_enqueue_score`) não sobe.
- O que falta: trocar `source` → `signal_source`, registrar o erro em vez de engolir e validar com um evento real.
- Relatório de hoje: NOVO (MARK-067 trata só do CORS do pixel)

### A4-005 · [baixo] RPCs sobrecarregadas: `get_yoy_comparison` ambígua e 56 nomes com overload
- **Verificação:** refutado 2/2 · a falha como descrita não se sustenta; resta só o resíduo abaixo. A ambiguidade existe no banco, mas o código atual nunca a dispara. O único caso citado como quebra, useYoyComparison mandando {}, não acontece: o único chamador sempre passa o ano. Nenhuma das 11 RPCs com overload que o código chama de fato manda parâmetros ambíguos. Sobra dívida de schema (funções sobrecarregadas e mortas), não um bug de PGRST203 em produção, e "alto" não se sustenta.
- **Correção do contestador:** Está certo que get_yoy_comparison é ambígua para chamada sem argumentos (confirmado com EXPLAIN, 42725) e que há 56 nomes com overload fora da extensão plpgsql_check. Está errado dizer que useReportsAnalytics.ts:168-175 manda {} e gera PGRST203: o único chamador sempre passa p_year. São 11 nomes com overload chamados pelo código, não 19, e todos com parâmetros que levam a uma única assinatura. O achado deve ser rebaixado para "baixo", como dívida de schema (overloads legados, por exemplo get_daily_summary(p_vendedor_id integer) e get_pending_tasks(p_vendedor_id integer)), com risco latente só se alguém chamar get_yoy_comparison sem ano.
- Objeto: funções em `public` com o mesmo nome e assinaturas diferentes, chamadas pelo PostgREST (`/rest/v1/rpc`) ou pela edge function `external-data`.
- Situação: o PostgREST escolhe o overload pelos nomes dos parâmetros enviados. Quando mais de uma assinatura aceita a chamada, ele responde `PGRST203`.
  - `get_yoy_comparison()` × `get_yoy_comparison(p_year DEFAULT)`: `src/hooks/useReportsAnalytics.ts:168-175` envia `{}` quando não há ano → ambígua.
  - `get_activity_heatmap`: 3 overloads, todos chamáveis sem argumentos. O código envia `{p_days}` (`src/hooks/useInteractionsRpc.ts:202`), que hoje resolve, mas é frágil.
  - `get_daily_summary`: `(p_date, p_timezone)` × `(p_date)` × `(p_vendedor_id)`. Com `{}` são duas candidatas com default.
  - Também chamáveis com zero argumentos e ambíguas: `export_contacts_csv`, `export_companies_csv`, `find_duplicate_emails`, `find_duplicate_companies`, `get_cohort_analysis`, `get_best_contact_times`, entre outras (tabela no Apêndice C).
  - 56 nomes com overload; 19 são chamados pelo código.
- Evidência: `pg_proc` (Apêndice C). `error_logs` com 37 ocorrências "Error calling external RPC get_activity_heatmap" (o contexto mostra 401/403, ou seja, a falha atual é de permissão e não de ambiguidade; a ambiguidade é NÃO VERIFICADA em runtime).
- Efeito no negócio: o comparativo ano contra ano e alguns relatórios e exportações podem falhar com erro genérico, dependendo de quais filtros o usuário preenche.
- O que falta: dropar os overloads legados não usados e deixar uma assinatura por nome. Onde precisa de duas, tirar os DEFAULTs que colidem.
- Relatório de hoje: NOVO. Corrige VEND-149, que afirma que `get_yoy_comparison` não existe neste projeto: ela existe, com 2 overloads. VEND-090 cobre parte (`get_daily_summary`/weekly).

### A4-006 · [baixo] 1.949 erros "Error querying external data" em 14 dias
- **Verificação:** refutado 2/2 · a falha como descrita não se sustenta; resta só o resíduo abaixo. O total de 1.949 confere, mas o que o achado diz sobre ele não. Desses 1.949 registros, 1.945 (99,8%) vêm de http://localhost:8080 e de um único usuário, em ambiente de dev. 1.860 deles são 'NetworkError when attempting to fetch resource', sem 403 nem 401. Só 83 são 401 Unauthorized e 2 são outros 403, todos em localhost. Em produção (singu-v2.vercel.app) há apenas 4 registros com 403 'Admin role required', em 2 sessões (29/11 e 03/12). Eles vêm de um usuário que TEM role admin em user_roles, e não de vendedor não-admin. Não há evidência de vendedores vendo telas vazias em produção. O que se …
- **Correção do contestador:** O correto seria: 1.949 erros 'Error querying external data' em 14 dias, dos quais 1.945 vêm do dev localhost:8080 (1 usuário com role salesperson). Destes, 1.860 são NetworkError, 83 são 401 e 2 são 403. Em produção há só 4 erros 403 'Admin role required', de um usuário que JÁ tem role admin. Daí saem dois achados separados, ambos de gravidade baixa a média. Primeiro: o ambiente de dev grava no error_logs de produção e polui as métricas. Segundo: um possível falso 403 de admin para um usuário admin, a investigar na edge function. Não há evidência de que vendedores não-admin vejam telas vazias em produção.
- Objeto: `public.error_logs` × edge function `external-data` (`supabase/functions/external-data/index.ts:247-259`, allowlist em `tables.ts`).
- Situação: nos últimos 14 dias:
  - 1.949 registros "Error querying external data" com contexto 403 "Admin role required" ou 401 Unauthorized.
  - 630 erros de ErrorBoundary e 552 de "Global Overlays".
  - Erros de chunk do MFAGuard apontando para `localhost:8080` (sessões de dev gravando no log de produção).
- Evidência: `SELECT message, count(*) FROM error_logs WHERE created_at > now()-interval '14 days' GROUP BY 1`. A string "Admin role required" não aparece em RELATORIO.md.
- Efeito no negócio: telas que dependem de dados externos aparecem vazias ou com erro para vendedores (não admins). O log de erro fica poluído por dev local, o que esconde incidente real.
- O que falta: decidir quais consultas do `external-data` vendedor pode fazer (hoje parte exige admin), filtrar origem `localhost` na ingestão do `error_logs` e investigar os ErrorBoundary/Overlays (camada de front, fora do escopo A4).
- Relatório de hoje: NOVO (error_logs aparece em FRON/INFR, mas sem este volume nem esta causa)

### A4-007 · [alto] Inundação de `health_alerts`
- Objeto: `public.health_alerts` e o cron/edge `check-health-alerts`.
- Situação: 153.348 alertas críticos para 1.001 contatos; 12.894 só nas últimas 24h; 1.372 combinações contato+dia duplicadas.
- Evidência: contagens por `severity`, `contact_id` e `date_trunc('day')`.
- Efeito no negócio: o alerta perde valor (ruído) e a tabela cresce ~13 mil linhas por dia.
- O que falta: dedup por contato e janela, além de expiração.
- Relatório de hoje: JÁ NO RELATÓRIO VEND-079

### A4-008 · [medio] `anon` executa 24 funções do `plpgsql_check`
- Objeto: extensão `plpgsql_check` (v2.7) instalada em `public`.
- Situação: `anon` e `authenticated` têm EXECUTE em 24 funções da extensão (`plpgsql_check_function`, `plpgsql_check_function_tb`, `plpgsql_profiler_*`, `plpgsql_check_tracer`…), todas expostas em `/rest/v1/rpc`. `plpgsql_check_function` devolve trechos de consultas de qualquer função, e as funções de profiler/tracer ligam e desligam instrumentação.
- Evidência: `has_function_privilege('anon', oid, 'EXECUTE')` = true nas 24 (`funcs.json`, `ext=true`).
- Efeito no negócio: um visitante sem login pode ler a lógica interna do banco e mexer na instrumentação de diagnóstico.
- O que falta: `REVOKE EXECUTE … FROM anon, authenticated, PUBLIC` nas funções da extensão (ou movê-la para o schema `extensions`).
- Relatório de hoje: NOVO (BANC-041 e SEGU-150 pedem para mover a extensão, mas não apontam a exposição a anon)

### A4-009 · [medio] Contatos de WhatsApp criados sem telefone
- Objeto: trigger `trg_parse_connector_log` em `public.connector_log` → `zapp_history.parse_connector_log_to_messages()`.
- Situação: a função grava `phone_type = 'celular'`, valor que não existe no enum de tipo de telefone. O bloco está dentro de `EXCEPTION`, então o contato é criado e o telefone é descartado sem aviso.
- Evidência: `plpgsql_check` → 22P02 'celular'. `connector_log`: 286 inserções / 275 deleções (fila processada).
- Efeito no negócio: contatos que chegam pelo WhatsApp ficam sem número no CRM. O vendedor não consegue retornar a ligação.
- O que falta: usar o valor correto do enum (NÃO VERIFICADO qual, por exemplo 'mobile') e reprocessar. Se o schema `zapp_history` é de outro sistema, avisar o dono desse sistema.
- Relatório de hoje: NOVO

### A4-010 · [medio] 2 triggers desativados, e um também quebrado
- Objeto: `company_emails.trg_company_emails_normalizar` (D) e `company_addresses.trg_singu_sync_company_address` (D).
- Situação: os dois triggers estão `DISABLED`. O de endereço, além disso, referencia uma coluna `city` inexistente (`plpgsql_check` 42703). Ligá-lo como está quebraria todo insert ou update de endereço.
- Evidência: `pg_trigger.tgenabled = 'D'`.
- Efeito no negócio: e-mails de empresa entram sem normalização (duplicidade e busca falhando) e o endereço não sincroniza para a ficha da empresa.
- O que falta: decidir. Corrigir `singu_sync_company_address` e religar os dois, ou dropar.
- Relatório de hoje: NOVO

### A4-011 · [medio] MVs de KPI congeladas
- Objeto: `mv_daily_kpis` e `mv_daily_stats`; funções `refresh_daily_kpis` e `refresh_daily_stats`.
- Situação: última data em `mv_daily_kpis` é 2026-04-11; em `mv_daily_stats`, 2026-11-26 (refresh manual pontual). Nenhum job em `cron.job` e nenhum chamador das funções de refresh. `src/hooks/useDailyKpis.ts:40,59` lê as MVs. `mv_daily_stats` tem SELECT para `authenticated` (uma MV ignora RLS; contém só agregados).
- Evidência: `max(dia)` de cada MV; `cron.job` sem refresh; `func_refs` vazio para as duas funções.
- Efeito no negócio: o dashboard de KPIs diários mostra número velho como se fosse atual.
- O que falta: cron de refresh (CONCURRENTLY), ou trocar por view ou RPC.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-021 / BANC-047 (detalhe novo: stats foi atualizada à mão em 2026-11-26)

### A4-012 · [medio] 302 tabelas vazias em `public`, classificadas
- Objeto: tabelas de `public` com 0 linhas (`pg_stat_user_tables` + checagem `EXISTS` via `query_to_xml`).
- Situação: 302 tabelas vazias.
  - (a) 190 têm gravador alcançável (código de produção ou função chamada por código, cron ou trigger): a feature existe e nunca foi usada. Exemplos: ABM, Deal Rooms, Forecast, CS, Sequências, Marketing (forms, LPs, iscas), Lead Score, Notificações, Tarefas.
  - (b) 92 sem nenhum gravador alcançável: tabela órfã, ou que só o front lê (vai mostrar vazio para sempre).
  - (c) 15 são de outro sistema (`carrier_*`, `supplier_*`, `*_upload_mapping`, `_stg_pac_nums`, `product_novelties`, `pix_accounts`…).
  - 5 são partições de `ai_gateway_metrics` (infra).
  - 35 das vazias não foram criadas por migration do Singu (vieram do banco legado).
- Evidência: Apêndice A (lista completa com módulo, classe e motivo).
- Efeito no negócio: dezenas de módulos aparecem no menu, mas nunca receberam dado real. O usuário encontra telas vazias e o custo de manutenção e de RLS é pago à toa.
- O que falta: para cada módulo (a), decidir entre ligar ao fluxo real e esconder do menu. Para cada tabela (b), dropar ou mover para `_dormant`.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-152 (que conta 38) / BANC-008. A classificação das 302 é NOVA.

### A4-013 · [medio] Tabelas vazias com milhares de inserções revertidas
- Objeto: `pg_stat_user_tables.n_tup_ins` × linhas vivas.
- Situação: várias tabelas vazias acumulam inserções sem deleções correspondentes. O padrão é de transação revertida (ROLLBACK).
  - `sequences` 14.772 · `sequence_enrollments` 13.960 · `conversation_topics_catalog` 11.976
  - `behavioral_insight_feedback` 7.350 · `contact_cadence` 5.394 · `csat_surveys` 4.761
  - `system_alerts` 4.055 · `contact_behavior` 3.419 · `disc_analysis_history` 2.457
  - `nurturing_workflows` 1.000 · `cs_accounts` 999 · `forecast_periods` 998 · `mql_criteria` 996 · `notifications` 956
- Evidência: coluna `n_tup_ins` do Apêndice A.
- Efeito no negócio: indica suíte de testes (provavelmente `tests/rls/`, que roda em transação e dá rollback) apontada para o banco de **produção**. Isso gera carga, consome sequências e é um risco se algum teste não reverter. NÃO VERIFICADO: a origem exata (não há log por sessão).
- O que falta: confirmar qual job de CI usa a URL de produção e apontá-lo para um branch ou banco de teste.
- Relatório de hoje: NOVO

### A4-014 · [medio] 825 funções sem chamador (111 do Singu)
- Objeto: funções em `public` (excluindo as de extensões).
- Situação: 1.299 nomes de função próprios, dos quais só 411 são definidos em migrations do Singu; ~888 vieram do banco legado ou de outro sistema. 825 nomes não são chamados por código de produção, cron, trigger, outra função alcançável, view nem policy: 712 não são do Singu e 111 são (lista no Apêndice B). Ficaram fora 2 falsos positivos (`handle_new_user` e `fn_valida_dominio_signup`, que são triggers em `auth.users`). Exemplos do Singu: `refresh_daily_kpis/stats`, `singu_query/insert/update/delete`, `multiplix_*`, `upsert_company`, `move_to_pipeline_stage`, `clone_company`.
- Evidência: `func_refs.json` (cruzamento por nome em `src/`, `supabase/functions/`, `cron.job.command`, `pg_trigger`, corpo de funções, views e policies). Chamadas por string montada em runtime: NÃO VERIFICADO.
- Efeito no negócio: superfície de ataque e de manutenção enorme. Agentes e devs perdem tempo achando que essas funções importam.
- O que falta: dropar em lotes as 111 do Singu (após checar cada uma); combinar com o dono do outro sistema sobre as 712.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-009 (números NOVOS)

### A4-015 · [medio] 278 funções com erro de compilação estática
- Objeto: funções plpgsql em `public` e `zapp_history`.
- Situação: `plpgsql_check` aponta 366 erros em 278 funções. Delas, 29 são do Singu (Apêndice D), todas sem chamador ou com falso positivo:
  - Falsos positivos por SQL dinâmico: `persist_company_composite`, `merge_records_atomically`, `sync_contact_fields_dynamic` e `sync_nlp_to_contact`.
  - Overloads quebrados que ninguém usa: `create_notification` (versão varchar) e `log_activity` (versão com `title`). Os triggers usam as versões que funcionam.
  - As outras 249 funções quebradas são de outro sistema ou legado e não têm uso.
- Evidência: `pcheck.json`; Apêndice D.
- Efeito no negócio: código morto que quebraria se alguém o ligasse. Exemplos: `move_deal` e `update_deal_amount` referenciam colunas que não existem em `deals`.
- O que falta: dropar junto com A4-014.
- Relatório de hoje: NOVO

### A4-016 · [medio] Sem FK em `user_id`: contatos e interações órfãos
- Objeto: `companies.user_id`, `contacts.user_id`, `interactions.user_id`.
- Situação: nenhuma das três colunas tem FK para `auth.users`. Há 100 contatos e 7 interações com `user_id` inexistente, que ficam invisíveis pelas policies. `customers` tem 13.501 linhas com `vendedor_id` nulo.
- Evidência: `pg_constraint` sem FK; anti-joins com `auth.users`.
- Efeito no negócio: quando um vendedor sai e é apagado, a carteira dele some para todos, exceto os admins.
- O que falta: reatribuir os órfãos e criar FK `ON DELETE SET NULL` com uma regra de carteira sem dono (ver A4-002).
- Relatório de hoje: NOVO

### A4-017 · [medio] `deals.pipeline_stage` é texto livre
- Objeto: `public.deals.pipeline_stage` × `public.pipeline_stages.nome`.
- Situação: a coluna é `text`, sem FK nem CHECK. Os valores gravados (`fechamento`, `proposta`) não batem com `pipeline_stages.nome`, que está em português com maiúsculas. Só existem 3 deals.
- Evidência: `SELECT DISTINCT pipeline_stage FROM deals` × `SELECT nome FROM pipeline_stages`.
- Efeito no negócio: o Kanban e o funil não conseguem casar o deal com a etapa. Relatórios por etapa saem zerados ou errados.
- O que falta: migrar para `pipeline_stage_id uuid` com FK, ou um CHECK com os slugs oficiais.
- Relatório de hoje: NOVO

### A4-018 · [medio] Policies duplicadas e permissivas
- Objeto: policies de `public`.
- Situação: o advisor gera 473 avisos `multiple_permissive_policies` em 154 tabelas. `contacts`, `companies`, `interactions` e `activities` têm 3 ou 4 policies por comando (as legadas mais as `singu_*`); o resultado é o OR de todas, então a mais frouxa vence. Há `USING(true)` em SELECT para `authenticated` em:
  - `system_config`, `entity_relationships`, `disc_profile_config`, `role_permissions`
  - `feature_flags`, `product_novelties`, `permissions`, `pipeline_stage_transitions` (2 policies iguais)
  - e `ALL USING(true)` em `trigger_templates`.
- Evidência: `pg_policies` (`policies.json`); advisor de performance.
- Efeito no negócio: qualquer usuário logado lê configuração e permissões, e em `trigger_templates` pode escrever. Policies redundantes também deixam as consultas mais lentas.
- O que falta: consolidar uma policy por comando nas tabelas core e fechar `trigger_templates` para admin.
- Relatório de hoje: JÁ NO RELATÓRIO SEGU-111 / SEGU-112

### A4-019 · [medio] `zz_rt_pol` sem RLS
- Objeto: `public.zz_rt_pol`.
- Situação: RLS desligada. É o único nível ERROR do advisor de segurança.
- Evidência: advisor `rls_disabled_in_public`.
- Efeito no negócio: a tabela fica aberta via API para quem tiver grant.
- O que falta: habilitar RLS ou dropar (parece resto de teste).
- Relatório de hoje: JÁ NO RELATÓRIO SEGU-119

### A4-020 · [baixo] Funções públicas sem limite de abuso
- Objeto: `submit_public_form`, `increment_form_view`, `increment_landing_page_view`, `increment_magnet_view`, `record_buyer_view`, `track_magnet_download`, `buyer_add_comment`.
- Situação: todas validam slug ou token e `is_published`/`share_enabled` (OK). Mas `submit_public_form` não limita o tamanho de `_data`/`_user_agent` nem tem rate limit, e os contadores de visualização podem ser inflados por anon em loop. Expiração do token do Deal Room: NÃO VERIFICADO (não confirmei se existe uma coluna de expiração).
- Evidência: corpo das funções (`prosrc.json`).
- Efeito no negócio: alguém pode lotar a tabela de submissões ou falsificar métricas de marketing.
- O que falta: limite de tamanho no JSON e rate limit por IP/slug (na edge ou numa tabela de controle).
- Relatório de hoje: NOVO (complementa SEGU-125)

### A4-021 · [baixo] Triggers `updated_at` duplicados ou ausentes
- Objeto: triggers BEFORE UPDATE de timestamp.
- Situação: 3 triggers de `updated_at` em `contacts`, `companies` e `profiles`; 2 em `deals`, `pipelines` e `pipeline_stages`. `activities` e `reminders` não têm nenhum.
- Evidência: `triggers.json` (funções `update_updated_at_column`, `set_updated_at`, `handle_updated_at`).
- Efeito no negócio: custo extra em cada update da carteira inteira, e "última alteração" errada em atividades e lembretes.
- O que falta: deixar um trigger por tabela e criar nas duas que faltam.
- Relatório de hoje: NOVO

### A4-022 · [baixo] Índices não usados e duplicados
- Objeto: índices de `public`.
- Situação: o advisor aponta 263 índices nunca usados (em 175 tabelas) e 4 pares duplicados (`document_templates`, `purchase_history`, `search_products_cache`, `vak_analysis_history`).
- Evidência: advisor de performance (`unused_index`, `duplicate_index`).
- Efeito no negócio: escrita mais lenta e mais disco ocupado, sem nenhum ganho.
- O que falta: dropar os duplicados e revisar os não usados das tabelas grandes. Nas tabelas vazias, o índice "não usado" é esperado.
- Relatório de hoje: NOVO

### A4-023 · [baixo] FKs sem índice
- Objeto: FKs de `public` (e `_dormant`).
- Situação: 123 FKs sem índice em `public` (336 avisos no advisor, contando os outros schemas). Os maiores casos estão em `customer_rotation_state` (`bloqueio_aprovado_por_id`, `bloqueado_por_id`; 11 MB), `psychographic_audit_log` (`contact_id`, `changed_by`) e `social_sync_queue.contact_id`.
- Evidência: advisor `unindexed_foreign_keys`.
- Efeito no negócio: deletes e joins lentos nessas tabelas.
- O que falta: criar índices nas tabelas com volume.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-173 / BANC-172

### A4-024 · [baixo] `auth.uid()` reavaliado por linha
- Objeto: 249 policies em 99 tabelas.
- Situação: as policies usam `auth.uid()` sem `(select …)`, o que faz a função ser reavaliada para cada linha.
- Evidência: advisor `auth_rls_initplan`.
- Efeito no negócio: lentidão em listagens grandes (`companies` tem 75 mil linhas).
- O que falta: envolver em `(select auth.uid())`.
- Relatório de hoje: JÁ NO RELATÓRIO SEGU-202

### A4-025 · [baixo] Enums e extensão sem uso
- Objeto: tipos enum e extensão `http`.
- Situação: 10 enums não são usados por nenhuma coluna: `gender`, `motivo_carteira`, `interaction_status`, `interaction_direction`, `channel_type`, `company_type`, `supplier_alert_severity`, `contact_role`, `company_size`, `evento_tipo`. A extensão `http` não tem nenhuma referência em funções nem no repo. `vector`, `pg_trgm` e `unaccent` estão em uso.
- Evidência: `pg_type` × `pg_attribute`; busca de `http_get`/`http_post` em `prosrc`.
- Efeito no negócio: nenhum direto. É lixo de schema, e a extensão `http` permite que o banco faça chamadas de rede.
- O que falta: dropar enums e a extensão `http` (depois de confirmar que nenhum outro sistema do banco compartilhado usa).
- Relatório de hoje: NOVO

### A4-026 · [baixo] RLS sem policy
- Objeto: `_stg_pac_nums`, `_dormant.company_tags` e partições de `ai_gateway_metrics`.
- Situação: as tabelas têm RLS ligada e 0 policies, o que nega tudo a quem não é service_role. Nas partições de métricas isso é intencional; `_stg_pac_nums` é uma staging órfã de outro sistema.
- Evidência: advisor `rls_enabled_no_policy` (8 tabelas).
- Efeito no negócio: nenhum (bloqueio seguro).
- O que falta: documentar a exceção e dropar a staging.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-171 / SEGU-123

### A4-027 · [baixo] Extensões no schema public
- Objeto: `pg_net` e `plpgsql_check`.
- Situação: as duas estão instaladas em `public`. Ver A4-008 para a exposição a anon.
- Evidência: advisor `extension_in_public` ×2.
- Efeito no negócio: as funções das extensões aparecem na API.
- O que falta: mover para `extensions`.
- Relatório de hoje: JÁ NO RELATÓRIO BANC-041 / SEGU-150

### A4-028 · [baixo] 12 SECDEF abertas a anon
- Objeto: `buyer_add_comment`, `buyer_toggle_milestone`, `get_buyer_document_path`, `get_deal_room_by_token`, `get_public_csat_survey`, `increment_form_view`, `increment_landing_page_view`, `increment_magnet_view`, `record_buyer_view`, `submit_public_csat_survey`, `submit_public_form`, `track_magnet_download`.
- Situação: são intencionais (páginas públicas) e todas validam token ou slug. As 36 SECDEF executáveis por `authenticated` que conferi têm guarda (`auth.uid()`/`has_role`); os `merge_*` delegam a `merge_records_atomically`, que valida o dono.
- Evidência: `funcs.json` (`anon_exec`, `auth_exec`) e corpo das funções.
- Efeito no negócio: aceitável. Lacunas em A4-020.
- O que falta: nada além de A4-020.
- Relatório de hoje: JÁ NO RELATÓRIO SEGU-125

### A4-029 · [baixo] Tabela sem chave primária
- Objeto: `public.acl_snapshot`.
- Situação: a tabela não tem PK.
- Evidência: advisor `no_primary_key`.
- Efeito no negócio: não dá para editar ou deduplicar linhas com segurança, nem replicar.
- O que falta: adicionar PK ou dropar, se for snapshot avulso.
- Relatório de hoje: NOVO

### A4-030 · [info] Verificado e OK
- Objeto: views, grants, SECDEF, cron.
- Situação:
  - As 137 views de `public` têm `security_invoker` e definição válida (`pg_get_viewdef` sem erro). A execução de cada view em runtime: NÃO VERIFICADO.
  - Nenhuma view tem SELECT para anon. Grants de anon em tabela: só `landing_pages` SELECT e `landing_page_submissions` INSERT. Nenhum grant TRUNCATE.
  - SECDEF sem `search_path`: 0.
  - Cron: 38 jobs, todos com última execução `succeeded` (5 jobs do zapp inativos); `net._http_response` com 266 respostas 200 nas últimas 6h. O job `revalidate-stale-emails` (2462) roda `INSERT … INTO validation_queue`, mas grava 0 linhas por execução (`INSERT 0 0`).
- Evidência: catálogo e `cron.job_run_details`.
- Efeito no negócio: a base de segurança das views e dos grants anon está correta.
- O que falta: nada.
- Relatório de hoje: NOVO (evidência negativa)

---

## Apêndice A · Tabelas vazias (302)

#### Resumo por módulo

| Módulo | (a) | (b) | (c) | infra | Total |
|---|---|---|---|---|---|
| ABM | 5 | 0 | 0 | 0 | 5 |
| CS/Suporte | 9 | 4 | 0 | 0 | 13 |
| Core CRM/Vendas/Admin/Infra | 42 | 40 | 0 | 5 | 87 |
| DISC | 3 | 3 | 0 | 0 | 6 |
| Deal Rooms | 6 | 0 | 0 | 0 | 6 |
| E-mail/Campanhas | 5 | 2 | 0 | 0 | 7 |
| Forecast | 5 | 1 | 0 | 0 | 6 |
| Integrações/Conexões/Webhooks | 10 | 4 | 0 | 0 | 14 |
| Inteligência relacional/NLP/Comportamental/Coaching | 59 | 28 | 0 | 0 | 87 |
| Lead score/MQL/Intenção | 16 | 0 | 0 | 0 | 16 |
| Marketing (forms/LP/iscas) | 6 | 2 | 0 | 0 | 8 |
| Outro sistema | 0 | 0 | 15 | 0 | 15 |
| Outros | 3 | 0 | 0 | 0 | 3 |
| SMS | 3 | 1 | 0 | 0 | 4 |
| Segurança/Acesso | 8 | 3 | 0 | 0 | 11 |
| Sequências/Cadências/Nurturing | 10 | 4 | 0 | 0 | 14 |
| **Total** | 190 | 92 | 15 | 5 | 302 |

#### Lista completa (n_tup_ins = inserções já registradas nas estatísticas; >0 com 0 linhas = gravou e foi apagado/revertido)

| Tabela | Módulo | Classe | n_tup_ins | Motivo |
|---|---|---|---|---|
| abm_account_plans | ABM | a | 0 | código grava: hooks/useABM.ts |
| abm_accounts | ABM | a | 0 | código grava: hooks/useABM.ts, fn:abm-account-scorer/index.ts |
| abm_buying_committee | ABM | a | 0 | código grava: hooks/useABM.ts |
| abm_campaigns | ABM | a | 0 | código grava: hooks/useABM.ts |
| abm_whitespace_opportunities | ABM | a | 0 | código grava: hooks/useABM.ts, fn:abm-whitespace-analyzer/index.ts |
| ai_chat_messages | Core CRM/Vendas/Admin/Infra | a | 0 | código grava: fn:ai-assistant/index.ts |
| ai_chat_threads | Core CRM/Vendas/Admin/Infra | a | 1 | código grava: hooks/useAiAssistant.ts, fn:ai-assistant/index.ts |
| commissions | Core CRM/Vendas/Admin/Infra | a | 272 | função alcançável grava: approve_commission, pay_commission |
| conversational_search_cache | Core CRM/Vendas/Admin/Infra | a | 0 | código grava: fn:conversational-search/index.ts |
| crm_automation_logs | Core CRM/Vendas/Admin/Infra | a | 0 | código grava: components/crm/CRMAutomationAuditLog.tsx, fn:crm-automation-monitor/index.ts |
| crm_automation_reprocess_queue | Core CRM/Vendas/Admin/Infra | a | 0 | código grava: components/crm/CRMAutomationAuditLog.tsx |
| crm_metric_overrides | Core CRM/Vendas/Admin/Infra | a | 0 | código grava: components/contact-detail/MetricOverrideFlow.tsx |
| crm_objection_intelligence | Core CRM/Vendas/Admin/Infra | a | 0 | código grava: fn:objection-handler/index.ts |
| custom_field_values | Core CRM/Vendas/Admin/Infra | a | 805 | código grava: hooks/useCustomFields.ts |
| customer_purchases | Core CR

## A5 · Planos, PRs e CI (24)

### A5-001 · [alto] PR #508 consolida cerca de 70 correções (incluindo críticas), mas está em conflito, sem CI e traz de volta o dual-write-proxy
- **Verificação:** confirmado 3/3 · gravidade ajustada de critico para alto. Toda a evidência central confere. A PR #508 está aberta, com 83 commits e 203 arquivos, mergeable=false e mergeable_state=dirty. O head 1bb1cb79 não tem nenhum workflow run. O último CI da branch falhou: CI e RLS exposure guard, em b9fa16a0. A PR adiciona a migration 20261205160000_ask_crm_readonly_por_usuario.sql, que não está em main, e readiciona supabase/functions/dual-write-proxy/index.ts, que a #488 removeu e que não existe em main. A correção de execute_readonly_query não chegou à produção: a função continua na versão antiga, sem identidade do usuário e sem bloqueio de user_roles. Sugi…
- **Correção do contestador:** O número "~70 correções" não aparece no corpo da PR, que só descreve a correção de RBAC. Dos 83 commits, 60 têm prefixo fix/feat/chore/infra, então "~60 commits de correção" é o número mais fiel. O comentário da migration também a identifica como AUDC-01, além dos IDs BANC-028/IA_I-023. O resto confere.
- **Fonte:** PR #508 "chore: incorpora pendências da matriz".
- **Situação:** com falha.
- **Evidência:**
  - Estado da PR (`gh api repos/.../pulls/508`): 83 commits, 203 arquivos, `mergeable=false`, `mergeable_state=dirty`.
  - CI: 0 runs no head 1bb1cb7. O último CI rodou em b9fa16a (12-04) e deu `failure`; o RLS exposure guard também falhou.
  - Ela reincorpora quase todas as PRs fechadas: smart-notify, push no painel, consumidor de flags, RLS de territories, admin do audit_log, retenção LGPD, dedupe de contatos Bitrix e claim da DLQ.
  - Traz 15 migrations. Entre elas, `20261205160000_ask_crm_readonly_por_usuario.sql` (corrige os críticos BANC-028/IA_I-023) e `20261204120000_rbac_has_role_nao_expoe_papeis.sql`.
  - **Readiciona** `supabase/functions/dual-write-proxy/index.ts`, que a #488 aposentou (regressão).
  - Fere a regra "uma tarefa = uma PR" do AGENTS.md.
- **O que falta:**
  - Fatiar a PR em PRs por tema, a começar pela correção do ask-crm (crítico).
  - Retirar o dual-write-proxy.
  - Fazer rebase em `main` e rodar o CI.
  - Migrations ficam para o dono aprovar (regra 8).
- **Relatório de hoje:** NOVO. Nenhum ID cita a #508. Os IDs que ela corrige continuam abertos.

### A5-002 · [medio] Analytics RPCs seguem SECURITY INVOKER, embora a #379 diga ter aplicado SECURITY DEFINER
- **Fonte:** PR #379 (fechada sem merge; o corpo afirma "aplicado em produção").
- **Situação:** não iniciado: nem no banco, nem no repo.
- **Evidência:** em `pg_proc.prosecdef`, as funções `get_sales_funnel`, `get_executive_dashboard`, `get_rfm_dashboard`, `get_data_quality_report`, `get_industry_analysis` e `get_churn_risk_report` estão todas com `false`. Não há migration no repo que mude isso.
- **O que falta:** decidir entre DEFINER com filtro por `auth.uid()` e INVOKER com índices. Hoje os dashboards dependem do RLS de cada tabela.
- **Relatório de hoje:** NOVO. O VEND-090 só cita as RPCs de dashboard, sem a questão do DEFINER.

### A5-003 · [medio] Comissões não têm produtor: `calculate_commission` não tem chamador e `commissions` tem 0 linhas
- **Fonte:** PRs #454 e #459, que prometiam um botão "gerar comissão".
- **Situação:** não iniciado.
- **Evidência:**
  - Em produção, `commissions` tem 0 linhas.
  - A função `calculate_commission` existe, mas o grep não encontra chamador nem em `src/` nem em `supabase/functions/`.
  - Nada grava em `commissions`.
- **O que falta:** um gatilho ou ação (deal ganho → `calculate_commission` → insert) e o botão prometido.
- **Relatório de hoje:** NOVO. Está relacionado a VEND-135, que trata só da tela e de `get_commission_dashboard`.

### A5-004 · [medio] `contacts.bitrix_contact_id` tem duplicata e não tem índice
- **Fonte:** PR #461 (fechada sem merge, com a dedupe dos contatos Bitrix).
- **Situação:** iniciado e abandonado. A branch `fix-dedupe-contatos-bitrix` não foi mergeada.
- **Evidência:** em produção há 1 grupo de `bitrix_contact_id` duplicado, e não existe índice nessa coluna (`pg_indexes`).
- **O que falta:** deduplicar e criar um índice único parcial. É migration, então depende do dono.
- **Relatório de hoje:** NOVO.

### A5-005 · [medio] Push não chega ao painel de notificações (#493 não entrou) e `notifications` tem 0 linhas
- **Fonte:** PR #493 (fechada).
- **Situação:** iniciado e abandonado. Está na branch `feat-push-dispatch` e na #508.
- **Evidência:** `registrarNoPainel` não existe na `main`, e `notifications` tem 0 linhas em produção.
- **O que falta:** fazer o despacho de push gravar em `notifications`.
- **Relatório de hoje:** NOVO. Está relacionado a EDGE-017 (VAPID) e EDGE-126.

### A5-006 · [baixo] O teste de contrato de Win/Loss se perdeu
- **Fonte:** PR #484 (fechada), branch `fix-dlq-claim`.
- **Situação:** iniciado e abandonado.
- **Evidência:** `src/hooks/__tests__/useWinLoss.contract.test.tsx` não existe na `main`.
- **O que falta:** recuperar o teste da branch.
- **Relatório de hoje:** NOVO.

### A5-007 · [baixo] Unificação das suítes Deno no CI (#490) não foi feita
- **Fonte:** PR #490 (fechada), branch `chore-ci-deno-suites`.
- **Situação:** iniciado e abandonado.
- **Evidência:** `.github/workflows/ci.yml` continua com 6 passos `deno test` separados.
- **O que falta:** um único runner que descubra todos os `*_test.ts`.
- **Relatório de hoje:** NOVO, adjacente ao INFR-029.

### A5-008 · [baixo] `workspace_accounts.contact_id` está nulo em 100% das linhas
- **Fonte:** PR #373 (mergeada), que prometia o vínculo das contas Workspace com contatos.
- **Situação:** parcial.
- **Evidência:** produção tem 29 de 29 linhas com `contact_id IS NULL`.
- **O que falta:** o sincronizador que preenche o vínculo.
- **Relatório de hoje:** NOVO. Está relacionado a EDGE-132.

### A5-009 · [baixo] A PR #508 e várias branches abandonadas repetem o mesmo trabalho
- **Fonte:** branches remotas.
- **Situação:** iniciado e abandonado.
- **Evidência:** veja a tabela A5-010. As correções existem em 2 a 3 lugares (branch da PR fechada, `f497`/`f503`/`ef10-8` e a #508).
- **O que falta:** escolher uma fonte (a #508 fatiada) e apagar o resto.
- **Relatório de hoje:** NOVO.

### A5-011 · [medio] Três correções mergeadas em 12-04 não estão em produção: system-health, conversation-analyzer e abm-account-scorer
- **Verificação:** confirmado 2/2 · gravidade ajustada de alto para medio. A evidência central se confirma: as três funções publicadas em produção são de 01/12, e a main tem cinco commits posteriores que mudam o index.ts delas. Comparei o código publicado (get_edge_function) com os diffs, e nenhuma das correções está em produção. Mesmo assim, o impacto real é menor que "alto": (a) A coluna interactions.duration existe em produção. O select antigo do conversation-analyzer funciona, e o #464/#506 só limpa o contrato. (b) O system-health antigo já gravava "degraded" no lugar de "unavailable" no snapshot. Os snapshots estão sendo gravados normalmente (125 nos últimos 5 …
- **Correção do contestador:** Os horários das versões publicadas estão em UTC (09:44 a 09:47Z de 01/12), e as funções seguem sem deploy depois disso. Também ficou fora de produção o 3b0770c1 (#432, 02/12 09:47 -03 = 12:47Z), que já é posterior ao deploy. Os efeitos práticos são menores que os títulos dos PRs sugerem: - conversation-analyzer: o select antigo funciona em produção, porque a coluna duration existe. - system-health: o snapshot já era gravado como degraded no código antigo. A falha de insert descrita no #466 não acontece no código publicado. Só o status devolvido na resposta difere. - abm-account-scorer: o único defeito real em produção é a falha do upsert ser engolida (#478). O #489 é refatoração. Gravidade sugerida: médio, e não alto.
- **Fonte:** `list_edge_functions` (`updated_at`) comparado com `git log origin/main`.
- **Situação:** com falha (código corrigido, produção antiga).
- **Evidência:**

  | Função | Versão em prod | Commit que mudou o `index.ts` depois | Efeito em prod |
  |---|---|---|---|
  | system-health | v23, 2026-12-01 09:47 | 72ba426 (#466), 12-04 00:41 | insert do snapshot recusado pelo CHECK ("unavailable") |
  | conversation-analyzer | v24, 2026-12-01 09:45 | 44bc5ea (#464), 12-04 00:41; 41f8583 (#506), 12-04 22:52 | select pede a coluna inexistente `duration`; auth antiga |
  | abm-account-scorer | v22, 2026-12-01 09:44 | 7b833a0 (#478), 1a40629 (#489), 12-04 | falha ao persistir o score segue silenciosa |

  - As demais funções mudadas depois de 12-02 foram reimplantadas em 12-04: check-health-alerts, cs-health-recalc, incoming-webhook, process-webhook-dlq, smart-notify, auto-rebatch-behavioral, generate-behavioral-profile (11:32), weekly-digest, auto-regen-behavioral-profiles e process-behavioral-regen-queue (22:52).
- **O que falta:** implantar as 3 funções e conferir a chamada real. Garantir que o deploy pegue toda função cujo `index.ts` mudou.
- **Relatório de hoje:** NOVO. O IA_I-062 e o EDGE-125 dão a correção do conversation-analyzer como feita no código, mas a produção continua com o bug. Relacionado a INFR-020, INFR-150 e EDGE-154.

### A5-012 · [medio] dual-write-proxy continua ACTIVE em produção, embora aposentado no repo
- **Verificação:** confirmado 2/2 · gravidade ajustada de alto para medio. A evidência central confere. A dual-write-proxy continua ACTIVE v24 em pgxfvjmuubtbowutlide e o diretório não existe em origin/main desde o #488. MIGRATION_MASTER_RUNBOOK.md:166 e docs/estado/05_ADMIN_SEGURANCA_OBSERVABILIDADE.md:186-188 dizem que ela foi "despublicada" ou "resolvida por remoção", o que é falso: ela segue no ar. Sugiro "medio" em vez de "alto". O código publicado (lido com get_edge_function) exige requireWebhookSecret("DUAL_WRITE_SECRET", "x-dual-write-secret") e falha fechado: devolve 500 sem o secret e 503 sem LEGACY_SUPABASE_URL/LEGACY_SERVICE_ROLE_KEY. Também valida o pay…
- **Correção do contestador:** A "Observação" está meio errada. docs/agentes/edges-externas.md NÃO registra a dual-write-proxy. Quem já registra é o RELATORIO.md (EDGE-025, SEGU-081 e as entradas das linhas 171 e 201). Detalhe a acrescentar: o deploy v24 (2026-12-02) é anterior ao merge do #488 (2026-12-04), ou seja, a função nunca foi despublicada; não houve redeploy depois da aposentadoria. A gravidade "alto" está exagerada: o código publicado autentica por segredo e falha fechado, então "medio" (drift de doc + superfície órfã com acesso ao banco legado) é mais preciso.
- **Fonte:** #488 (aposentou) e `list_edge_functions`.
- **Situação:** parcial.
- **Evidência:** `dual-write-proxy` aparece com v24, ACTIVE, atualizado em 2026-12-02 14:25. O diretório saiu da `main` na #488 (12-04).
- **O que falta:** excluir a função publicada (`supabase functions delete`).
- **Relatório de hoje:** NOVO. **Corrige** o SEGU-081 e o EDGE-025, que tratam o proxy como aposentado.

---

## 3. Banco de produção: tabelas abertas a qualquer usuário logado

### A5-013 · [medio] Policies permissivas sem restritiva em tabelas de negócio: qualquer autenticado lê ou escreve
- **Verificação:** confirmado 2/2 · gravidade ajustada de alto para medio. A evidência central confere: as policies existem, as 15 tabelas citadas não têm nenhuma policy RESTRICTIVE e os números de linhas batem. Mesmo assim, "alto" exagera. Em quase todas as tabelas não existe coluna de dono (user_id ou owner_id), então são catálogos ou configurações compartilhadas por desenho. O problema real é outro: falta checagem de papel na escrita. Hoje qualquer um dos 18 usuários autenticados pode fazer UPDATE e DELETE nos 7.974 produtos, em commission_rules, grupos_economicos e badges. Policy restritiva não é a correção, porque não há dono por linha. A correção é limitar a e…
- **Correção do contestador:** 1. O título engana. A correção não é acrescentar policy restritiva: em 13 das 15 tabelas não há coluna de dono, então não existe dono por linha para filtrar. O defeito real é escrita (INSERT, UPDATE, DELETE) liberada a qualquer usuário autenticado, sem has_role('admin') nem restrição a service_role. Isso pesa em products (7.974 linhas, mantida por sync-product-catalog via service_role, então o usuário comum não precisaria escrever), commission_rules, grupos_economicos, badges, achievements e coop_sistemas. 2. campaigns não tem policy ALL, só SELECT para autenticado. Está com 0 linhas. 3. clients, campaigns, inactivity_alerts, duplicate_candidates, deal_competitors e sales_cadences estão vazias e sem uso no código. São legado ou órfãs, possivelmente de outro sistema que usa o mesmo banco, e não há dado exposto nelas. 4. Leitura compartilhada de catálogo (products, badges, achievements, d…
- **Fonte:** `pg_policies` + `information_schema.role_table_grants` em produção.
- **Situação:** não iniciado.
- **Evidência:**
  - `products_all` é ALL com `auth.uid() IS NOT NULL`, sobre 7974 linhas.
  - `email_logs` tem SELECT para qualquer autenticado, sobre 182 linhas de e-mails.
  - O mesmo padrão (`*_all` ou SELECT aberto, sem RESTRICTIVE, com DML total para `authenticated`) aparece em: clients, commission_rules, campaigns, competitors, grupos_economicos, sales_cadences, achievements, badges, coop_sistemas, daily_challenges, deal_competitors, duplicate_candidates e inactivity_alerts.
  - Para comparação, `contact_emails` tem o mesmo tipo de policy, mas contida por uma RESTRICTIVE, e está OK.
- **O que falta:** decidir tabela a tabela entre catálogo compartilhado e dado do vendedor, e trocar por owner/role. É migration (dono).
- **Relatório de hoje:** NOVO na lista nominal. Os genéricos são SEGU-036 e SEGU-111.

### A5-014 · [medio] 12 funções SECURITY DEFINER executáveis por `anon`
- **Fonte:** `pg_proc` com `has_function_privilege('anon', …)`.
- **Situação:** não iniciado.
- **Evidência:** 12 funções com `prosecdef=true` e EXECUTE para anon em produção (consulta de 2026-12-05).
- **O que falta:** REVOKE de anon nas que não são públicas de propósito, como `submit_public_form`.
- **Relatório de hoje:** JÁ NO RELATÓRIO: BANC-042 / SEGU-148. A contagem de 12 é nova.

### A5-016 · [baixo] `bump-toolchain.mjs` ainda monitora o bun
- **Fonte:** PR #424, que tirou o bun.
- **Situação:** parcial.
- **Evidência:** `scripts/ci/bump-toolchain.mjs:58` (`chave: 'bun'`).
- **O que falta:** remover a entrada.
- **Relatório de hoje:** NOVO.

### A5-017 · [baixo] Skip-link duplicado: SkipNav e RouteAnnouncer em AppProviders, mais SkipToContent em AppLayout
- **Fonte:** PR #448.
- **Situação:** parcial.
- **Evidência:** `src/app/AppProviders.tsx:64,70` e `src/components/layout/AppLayout.tsx:128`.
- **O que falta:** manter um único skip-link.
- **Relatório de hoje:** NOVO. O FRON-090 (WCAG geral) e o FRON-111 cobrem só parcialmente.

### A5-018 · [baixo] `send-survey` não tem teste
- **Fonte:** PR #426.
- **Situação:** parcial.
- **Evidência:** `supabase/functions/send-survey/` tem só `index.ts`.
- **O que falta:** um `*_test.ts` do contrato.
- **Relatório de hoje:** NOVO.

### A5-021 · [baixo] 55 branches remotas candidatas, a maioria resto de squash-merge
- **Fonte:** `gh api branches` + `compare`. Excluí dependabot, `contexto` e `main`.
- **Situação:** não iniciado (higiene).
- **Evidência:**
  - Mais de 30 branches têm a PR mergeada por squash e continuam no remoto.
  - Branches **não mergeadas** com trabalho (mapeadas na A5-010): fix-escalation-role, fix-smart-notify-provider, fix-cron-smart-notify-provider, feat-push-dispatch, feat-feature-flag-consumer, fix-dlq-claim (8 commits: win/loss + error-budget), fix-cron-auth, fix-killswitch-dual-write, fix-dedupe-contatos-bitrix, fix-retencao-lgpd-restaura, feat-retencao-lgpd, fix-rls-auditoria-admin, fix-rls-territorios, fix-guard-persona-rls, chore-ci-deno-suites, ef10-8, f497, f503 e computador_local.
  - `fix-uptime-amostras` tem 0 commits à frente: o trabalho da #483 se perdeu.
  - `claude/fix-buckets-storage` e `claude/docs-motor-automacoes` não têm PR, mas o conteúdo já está na `main`.
- **O que falta:** apagar as branches já mergeadas e decidir o destino das não mergeadas (via #508 fatiada).
- **Relatório de hoje:** NOVO.

---

## 6. inventario/estado e grafo

### A5-023 · [baixo] O GRAPH_REPORT.md está defasado
- **Fonte:** `graphify-out/GRAPH_REPORT.md`.
- **Situação:** parcial.
- **Evidência:** foi gerado do commit 9e96cb58 em 2026-10-11 e lista 6093 nós isolados. O `graph.json` teve commit em 12-02, mas o relatório não foi regenerado.
- **O que falta:** regerar no CI a partir do HEAD.
- **Relatório de hoje:** JÁ NO RELATÓRIO: INFR-233.

---

## 7. Marcadores TODO/FIXME/stub

### A5-025 · [alto] A matriz de RLS testa 85 das 432 tabelas (≈20%)
- **Fonte:** `tests/rls/*` (53 arquivos, 61 tabelas reais) e `scripts/rls-matrix/rls-baseline.json` (38 tabelas). A união dá 85.
- **Situação:** parcial.
- **Evidência:** sem teste estão, entre outras, tasks, proposals, territories, email_logs, products, campaigns, automation_rules, notifications e whatsapp_messages. São justamente as tabelas da A5-013.
- **O que falta:** cobrir primeiro as tabelas com dado de cliente.
- **Relatório de hoje:** JÁ NO RELATÓRIO: INFR-058 / INFR-059. A conta 85/432 é nova.

### A5-026 · [alto] Toda jornada E2E de escrita é pulada no CI
- **Fonte:** `e2e/support/auth.ts` (`requireWritableEnvironment` exige `E2E_ALLOW_WRITES=1`) e `.github/workflows/ci.yml:157-163`, que nunca define a variável.
- **Situação:** com falha (o teste existe e não roda).
- **Evidência:** 9 chamadas são afetadas: as jornadas A/B/C de `smoke.spec`, contacts-rapport, contatos-excelencia, `tests/e2e/contacts` e contacts-e2e.
- **O que falta:** um ambiente de escrita, como um branch Supabase ou um seed descartável.
- **Relatório de hoje:** JÁ NO RELATÓRIO: INFR-049.

### A5-027 · [medio] Fluxos de negócio sem nenhum spec E2E
- **Fonte:** `playwright.config.ts`. O projeto e2e usa `./e2e`; o de regressão usa `./tests` e ignora integration, security, stress, load e rls.
- **Situação:** não iniciado.
- **Evidência:** há specs só para smoke, gap-modules, prefs/back, contacts, ai-gateway, auth/navigation e hubs-smoke. Não há spec para propostas, comissões, campanhas, importação, rodízio e MFA. O pipeline de deals está com skip.
- **O que falta:** um spec por fluxo de receita (propostas, pipeline, importação).
- **Relatório de hoje:** parcial: JÁ INFR-051 (MFA) e INFR-049. Propostas, comissões, campanhas, importação e rodízio são NOVO.

### A5-028 · [medio] 27 suítes Node fora do CI, incluindo o teste do baseline RLS
- **Fonte:** `scripts/ci/check-test-inventory.mjs` (`ALLOWLIST_NODE` com 27 entradas, `ALLOWLIST_DENO` com `external-data/optimistic-locking_test.ts`).
- **Situação:** parcial.
- **Evidência:** a allowlist inclui `scripts/rls-matrix/check-rls-baseline.test.mjs`, ou seja, o próprio verificador do baseline RLS não roda.
- **O que falta:** ligar as suítes, a começar pelas de segurança.
- **Relatório de hoje:** JÁ NO RELATÓRIO: INFR-029 (Deno), INFR-213 e INFR-163 (algumas). A lista Node completa e o check-rls-baseline são NOVO.

### A5-030 · [medio] A main tem proteção, mas parcial (corrige a evidência do INFR-041)
- **Fonte:** `gh api repos/.../branches/main`.
- **Situação:** parcial.
- **Evidência:**
  - `protected: true`, `required_status_checks.contexts=[build-and-test]`, `enforcement_level: non_admins`. Os rulesets estão vazios (`[]`).
  - O admin pode burlar a proteção. A exigência de PR e de revisão não aparece (o endpoint de detalhe deu 403).
  - O relatório diz "sem proteção", o que está desatualizado.
- **O que falta:** incluir admins e o RLS guard nos checks obrigatórios. Mudança de config: dono.
- **Relatório de hoje:** JÁ NO RELATÓRIO: INFR-041, com **correção de evidência**.

### A5-032 · [baixo] O CHANGELOG não tem release desde 2.7.4 (2026-04-20) e não há ROADMAP
- **Fonte:** `CHANGELOG.md` (Unreleased nas linhas 8-163). Procurei `ROADMAP*` no repo.
- **Situação:** não iniciado.
- **Evidência:** o Unreleased lista só itens entregues, sem nenhum planejado, e acumula cerca de 8 meses. O ROADMAP não existe.
- **O que falta:** cortar a versão. O roadmap pode ser o próprio RELATORIO.
- **Relatório de hoje:** NOVO.

---

## 10. Reconferência dos 15 [critico]

| ID | Continua aberto? | Evidência de hoje |
|---|---|---|
| BANC-028 | sim | `execute_readonly_query` ACL `{postgres=X, service_role=X}`; correção só na #508 (A5-001) |
| IA_I-023 | sim | `ask-crm/index.ts:167,177,180` usa SERVICE_ROLE |
| SEGU-034 | sim | `zz_rt_pol` sem RLS; `trigger_templates_owner_access` USING true; gate ignora `zz_*` |
| MARK-032 | sim | nenhum cron de campanha |
| SEGU-008 | NÃO VERIFICADO | API de secret scanning deu 403 |
| VEND-166 | NÃO VERIFICADO em detalhe | evidência em `src/`, fora do meu escopo |
| VEND-040 | sim | `customer_purchases` = 0 |
| INFR-099 | NÃO VERIFICADO | PITR não aparece via SQL |
| MARK-001 | sim | `automation_executions` = 0 |
| MARK-021 | sim | último `sent` em 2026-03-21 |
| INFR-033 | sim | `supabase/functions/mcp-server/` só tem `index.ts`; nenhum teste cita mcp-server (o `_shared/tenant-guard_test.ts` não cobre o servidor) |
| INFR-041 | sim, parcial | **evidência desatualizada**: há proteção clássica com check obrigatório, mas admin burla (A5-030) |
| INFR-098 | sim | nenhum cron/job de backup externo |
| MARK-043 | sim | `landing_page_submissions` sem trigger |
| MARK-044 | sim | `submit_public_form` não insere em contacts |

---

## Notas
- Os dados de apoio ficam em `/tmp/claude-0/s/784805180081/scratchpad/a5data/`: `prs_all.json`, `closed_unmerged.txt`, `mp3.txt`, `br_cmp.txt`, `runs_main.json`, `wf.txt`, `rls_tested.txt`, `all_tables.txt` e `rg.sh`.
- Nada foi editado, commitado ou comentado no GitHub. Nenhum segredo foi impresso.

