# KPIs de Gestão (Singu V2)

Documento referenciado por `PR3_CLOSED_REFERENCE.md`. Criado em 2026-12-05 a partir dos
widgets e hooks reais — todo indicador abaixo é calculado por código existente, com o
caminho do arquivo. Indicador listado aqui e sem widget é dívida, não KPI.

## 1. KPIs executivos (tempo real)

Componente: `src/components/dashboard/widgets/ExecutiveKpisWidget.tsx`
Hook: `src/hooks/useInstantKpis.ts` → RPC de KPIs instantâneos.
Tela: `/` (aba Visão geral), `/intelligence` (aba Grafo).

| Indicador | Campo | Formato |
| --- | --- | --- |
| Pipeline aberto | `open_deals_value` | moeda |
| Receita do mês | `revenue_month` | moeda |
| Deals ganhos no mês | `deals_won_month` | número |
| Interações hoje | `interactions_today` | número |
| Follow-ups pendentes | `pending_followups` | número |
| Tarefas atrasadas | `overdue_tasks` | número (alerta) |

## 2. KPIs diários (base cadastral)

Componente: `src/components/dashboard/widgets/DailyKpisWidget.tsx`
Hook: `src/hooks/useDailyKpis.ts` → RPC `get_daily_kpis`.
Reuso: `src/components/reports/widgets/ReportWidgets.tsx`, `src/components/analytics/DailyStatsWidget.tsx`.

| Indicador | Campo |
| --- | --- |
| Empresas | `total_companies` |
| Contatos | `total_contacts` |
| Clientes ativos | `active_customers` |
| Receita acumulada | `total_revenue` |
| Interações hoje | `interactions_today` |
| Vendedores | `total_salespeople` |

## 3. KPIs de relacionamento

Componente: `src/components/crm/RelationshipKPIsDashboard.tsx` (tela `/`, aba Relacionamentos).

| Indicador | Como é calculado |
| --- | --- |
| Distribuição por estágio | contagem de `contacts.relationship_stage` |
| Score médio por estágio | média de `contacts.relationship_score` agrupada por estágio |
| Tendência de score | coorte dos últimos 6 meses: contatos criados até o fim de cada mês e média de score **atual** |
| Variação mês a mês | `(scoreAtual - scoreAnterior) / scoreAnterior` |

Nota de leitura: a tendência é coorte acumulada, não foto do mês — não usar para comparar
"performance do mês X" com "performance do mês Y".

## 4. KPIs comerciais por área

| Área | Tela | Fonte |
| --- | --- | --- |
| Funil e conversão | `/funil-vendas`, `/pipeline` | `deals`, `deal_stages` |
| Forecast | `/forecasting` | `src/pages/Forecasting.tsx` |
| Metas | `/metas` | tabela de metas |
| Performance de vendedor | `/performance` | `interactions`, `deals` |
| Comissões | `/comissoes` | edge `comissoes-gestao` |
| Win/loss | `/win-loss` | `deals.lost_reason` |
| NPS | `/nps` | `nps_responses` |
| Customer success | `/customer-success` | health score da conta |

## 5. KPIs de marketing

| Indicador | Onde | Fonte |
| --- | --- | --- |
| Atribuição (primeiro/último toque) | `/marketing` → Attribution | RPC `calculate_attribution` ou edge `attribution-calculator` |
| Submissões de formulário | `/marketing` | `form_submissions`, `landing_pages.submission_count` |
| Inscrições em nurturing | `/nurturing` | `nurturing_enrollments`, `nurturing_workflows.enrolled_count` |
| Intenção de compra | `/intent` | tabelas de intent |
| ABM | `/abm` | `abm_*` |

## 6. KPIs de saúde do contato/empresa

| Indicador | Campo | Tela |
| --- | --- | --- |
| Score de qualidade cadastral | `quality_score` | `/admin/qualidade-cadastral` |
| Enriquecimento pendente | `contact_enrichment_queue` | `/enrichment` |
| Score RFM | `useRFMSegmentConfig` | `/perfis-comportamentais` |

## 7. KPIs técnicos (operação)

| Indicador | Onde |
| --- | --- |
| Saúde de serviços | `/admin/readiness`, `/status`, edge `health` |
| Erros e orçamento | `/admin/error-budget`, `/admin/observabilidade` |
| Custos e uso de IA | `/admin/ia`, `/admin/telemetria` |
| Drift de schema | `/admin/schema-drift` |
| KPI de CI (Actions) | `scripts/ci/actions-kpi.mjs` |

## Regras de uso

1. Número exibido na tela é a fonte da verdade para reunião; planilha paralela é proibida.
2. Indicador que precisa de mais de uma tabela usa RPC no banco, nunca `select *` no front.
3. Meta (alvo) nunca fica no código do widget — fica na tabela de metas (`/metas`).
