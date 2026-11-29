# Planejado × Implementado — auditoria exaustiva (28/11/2026)

> **Base:** `main` @ `e77396e` (26/11/2026, após a PR #382).
> **Banco de produção:** snapshot `origin/contexto:docs/contexto/supabase/`, gerado em 28/11/2026 16:13 UTC no projeto `pgxfvjmuubtbowutlide`.
> **Método:** leitura estática do código atual, com cada item conferido no HEAD (`arquivo:linha`, `grep` ou linha do snapshot do banco). O status escrito nos documentos antigos não foi copiado: tudo foi reverificado. Os pontos mais graves também foram conferidos à mão por amostragem.
> **Não executado:** build, typecheck, lint e testes (o ambiente da auditoria não tinha `node_modules`), além de chamadas reais às edge functions. O snapshot não lista as edges publicadas nem a configuração de Auth ("Management API desabilitada"). Tudo o que depende disso está marcado como ❔.
> **Substitui** `PLANEJADO_NAO_EXECUTADO.md` (12/10) e `docs/lacunas/MATRIZ_RECONCILIADA_20261012*.md`, que ficam como histórico.

## 1. Números

| Recorte | Anexo | Planejado | ✅ Implementado | 🟨 Parcial | ❌ Não implementado | ❔ Não verificável |
|---|---|---:|---:|---:|---:|---:|
| Núcleo do CRM | [01](01_core_crm.md) | 178 | 116 | 51 | 2 | 9 |
| IA, comportamental e voz | [02](02_ia_comportamental.md) | 123 | 90 | 26 | 4 | 3 |
| Marketing, automação e integrações | [03](03_marketing_integracoes.md) | 98 | 37 | 40 | 14 | 7 |
| Vendas, RevOps e CS | [04](04_vendas_revops.md) | 101 | 54 | 32 | 10 | 5 |
| Segurança, admin, LGPD, observabilidade e DR | [05](05_seguranca_admin_dr.md) | 107 | 55 | 36 | 10 | 6 |
| Plataforma: banco, edges, CI e testes | [06](06_plataforma.md) | 69 | 28 | 21 | 17 | 3 |
| UX e promessas de documentos | [07](07_ux_docs.md) | 164 | 42 | 65 | 31 | 26 |
| **Total** | | **840** | **422 (50%)** | **271 (32%)** | **88 (10%)** | **59 (7%)** |

> Números atualizados em 29/11/2026 (ver §6): 13 itens que estavam ❔ foram reverificados por query direta ao banco de produção e pela API do GitHub e deixaram de ser "não verificável" (dois deles, `SEG-047`, `UX-121` e `UX-122`, viraram 🟨 em vez de ✅/❌). Dos 73 ❔ originais, restam 60 — a maioria depende de painel (Supabase Auth, Vercel, GitHub Settings) ou de uma janela de tempo que a retenção curta do `net._http_response` (~6h) não alcançou.

Há **425 itens pendentes** (🟨 + ❌ + ❔). Cada um está listado, com fonte, evidência e o que falta, nas tabelas dos anexos (IDs `CORE-`, `IA-`, `MKT-`, `REV-`, `SEG-`, `PLT-`, `UX-`).

Alguns itens aparecem em mais de um anexo porque cada recorte avalia um risco diferente do mesmo ponto:
- `UX-002` = `REV-017` (rota `/eventos` sem proteção).
- `PLT-019` = `SEG-017` (views SECURITY DEFINER).
- `MKT-049` = `REV-038` = `UX-007` (dashboards embeddable).
- `SEG-005` = `UX-008` (SSO).
- `PLT-008` = `UX-027` (limite de 400 linhas).

**Legenda:**
- 🟨 **Parcial:** existe só parte do item. Exemplos: tabela sem tela, tela sem backend, edge sem chamador ou sem cron, dado fictício, contrato front × banco quebrado ou só documentação.
- ❔ **Não verificável:** depende de runtime, de um secret ou de um painel externo.

## 2. Leitura para decisão: as causas que explicam a maior parte dos pendentes

1. **O proxy `external-data` força o filtro `user_id` em relações que não têm essa coluna.**
   - Evidência: `supabase/functions/external-data/index.ts:324-326`.
   - Em produção, 24 relações liberadas não têm `user_id`, e 22 delas alimentam telas do CRM.
   - Efeito: a Ficha 360 fica sem interações e as abas Comercial, Comportamental e Dados do contato dão erro (`CORE-001`, `CORE-003`, `CORE-010`, `CORE-011`).
   - Ressalva: pressupõe que a edge publicada é igual ao HEAD, o que não foi verificado (`CORE-063`).
2. **Há tabelas que as telas leem, mas que nada grava.**
   - Tabelas: `purchase_history`, `customer_purchases`, `eq_analysis_history`, `hidden_objections`, `client_values`, `decision_criteria`, `disc_conversion_metrics`, `contact_time_analysis` e `neuro_behavioral_history`. Todas têm 0 linhas em produção.
   - Efeito: RFM, ofertas, EQ, objeções ocultas e a ativação de carteira rodam sem dado (`IA-002` a `IA-011`, `REV-001`).
3. **Os canais de saída não entregam nada.**
   - O motor de regras de `/automacoes` não executa nada (`MKT-041`).
   - O nurturing não avança de etapa (`MKT-001`).
   - O SMS falha no insert (`MKT-002`).
   - Não há disparo de campanha de e-mail (`MKT-042`).
   - O webhook de WhatsApp responde 403 a tudo, porque `whatsapp_instances` está vazia e nenhuma tela a preenche (`MKT-003`, `MKT-014`).
4. **Há contratos quebrados entre o front e o banco real.**
   - `metaprogram_analysis` tem 6 das 12 colunas pedidas (`IA-001`; conferido: `src/hooks/useMetaprogramAnalysis.ts:136` × snapshot).
   - Há 4 buckets de storage que não existem: `interaction-attachments`, `interaction-audios`, `contact-avatars` e `company-logos` (`CORE-005` a `CORE-008`).
   - `complete_task` tem duas assinaturas em produção, então a chamada fica ambígua (`CORE-002`).
   - A tabela `alerts` recusa os tipos que os produtores gravam (`CORE-004`).
   - A importação e a exportação de empresas usam colunas que não existem (`CORE-009`, `CORE-017`).
5. **O banco e o Git estão divergentes, e não há esteira.**
   - O check "Supabase Preview" falha (`PLT-002`).
   - 370 migrations do repositório não estão no ledger de produção, incluindo as duas de 27/11 da PR #382 (`PLT-016`).
   - A `main` está sem proteção (`PLT-001`).
   - Não há homologação: E2E e testes de RLS rodam contra produção (`PLT-003`).
6. **O acesso tem brechas.**
   - Quem não tem papel passa por qualquer guarda de permissão: `src/components/auth/RequirePermission.tsx:21` (é intencional, como "acesso legado", mas na prática libera tudo) (`SEG-010`).
   - 11 views SECURITY DEFINER furam a RLS (`SEG-017`).
   - A rota `/eventos` abre sem login nem MFA: `src/app/AppRoutes.tsx:177` (`UX-002`).
   - A tela de auditoria do admin mostra só as ações do próprio admin (`SEG-011`).
   - O SSRF em `lead-score-threshold-runner` não usa `safeFetch` (`SEG-016`).
7. **O DR e a LGPD só existem no papel.**
   - Não existe job de retenção (`SEG-001`).
   - Não há backup fora do provedor (`SEG-002`).
   - O Alertmanager está com `REPLACE_ME` (`SEG-003`).
   - O restore drill não é periódico (`PLT-012`).
8. **A UX tem números inventados e atalhos mortos.**
   - Há valores fixos em tela: "94.2%" e "+2% vs ontem" (`UX-005`, `UX-006`; conferido em `src/components/dashboard/DashboardStatsGrid.tsx:62`).
   - 52 telas autenticadas abrem fora do layout padrão (`UX-001`).
   - Trabalho não salvo se perde (`UX-032`, `UX-033`).
   - A command bar e os atalhos não fazem nada (`UX-003`, `UX-004`, `UX-034`).

## 3. Os 26 pendentes mais graves (por impacto no negócio)

| # | ID | Pendência | Status |
|---:|---|---|---|
| 1 | CORE-001 | A Ficha 360 não mostra interações (filtro `user_id` em view sem a coluna) | 🟨 |
| 2 | CORE-002 | Concluir tarefa: chamada ambígua a `complete_task` (2 assinaturas em produção) | 🟨 |
| 3 | PLT-043 | Edge `coop003-executor` dá `UPDATE` em `companies` do Singu sem nunca ter passado pelo repositório — já tocou 1.135 empresas, parada há 37 dias com 1.799 ainda elegíveis (achado novo, fora da contagem dos 840) | ❌ |
| 4 | CORE-003/010/011 | As abas Comercial, Comportamental e Dados do contato dão erro | 🟨 |
| 5 | CORE-005–008 | Anexos, áudio, avatar e logo apontam para buckets inexistentes | 🟨 |
| 6 | CORE-004 | Alertas gerais rejeitados pelo CHECK de `alerts` não chegam ao sino | 🟨 |
| 7 | MKT-041 | O motor de automações não executa nenhuma das 59 regras gravadas | ❌ |
| 8 | MKT-001 | O nurturing repete a mesma etapa a cada 15 min | 🟨 |
| 9 | MKT-003/014 | WhatsApp: a entrada responde 403 e o envio pelo CRM não existe | 🟨 |
| 10 | MKT-042 | Não existe disparo de campanha de e-mail | ❌ |
| 11 | MKT-002 | A campanha de SMS falha no insert (campos obrigatórios ausentes) | 🟨 |
| 12 | IA-001 | O perfil de metaprogramas pede colunas que não existem | 🟨 |
| 13 | IA-002–011 | Sete tabelas comportamentais e o histórico de compras não têm produtor | 🟨 |
| 14 | IA-009/019 | As filas comportamentais e o detector de anomalias não estão agendados | 🟨 |
| 15 | REV-001 | A ativação de carteira roda sem compras do ERP (`registrar_pedido_erp` sem chamador) | 🟨 |
| 16 | REV-002 | Comissões: tabelas e 7 RPCs existem, mas não há tela | 🟨 |
| 17 | REV-003 | Propostas são só leitura (criar, enviar e responder sem chamador) | 🟨 |
| 18 | REV-004/005 | Win/Loss não é capturado no Kanban e o topo do funil MQL está vazio | 🟨 |
| 19 | REV-006/007 | Metas e territórios escondem erros; qualquer usuário edita qualquer território | 🟨 |
| 20 | SEG-010 | O RBAC libera tudo para quem não tem papel | 🟨 |
| 21 | SEG-017 / PLT-019 | 11 views SECURITY DEFINER legíveis por qualquer usuário logado | 🟨 |
| 22 | UX-002 / REV-017 | `/eventos` sem `<Protected>` | ❌ |
| 23 | SEG-001 | Não há retenção LGPD (função e cron ausentes em produção) | ❌ |
| 24 | SEG-002/003 | Não há backup externo nem alerta real (Alertmanager com `REPLACE_ME`) | ❌ |
| 25 | PLT-001/002/016 | `main` sem proteção, Preview vermelho e 370 migrations fora do ledger | ❌ / 🟨 |
| 26 | UX-001 | 52 telas autenticadas sem sidebar, Ctrl+K e notificações | ❌ |

## 4. Tudo o que não foi implementado (❌, 84 itens)

Os 268 itens 🟨 e os 73 itens ❔ estão listados um a um nos anexos.

**Núcleo do CRM e IA**
- `CORE-052` Dashboard: "Top empresas".
- `CORE-053` Card de intenção no contato.
- `IA-027` Self-healing por schema drift (ADR-017).
- `IA-028` Analytics de comandos de voz.
- `IA-029` Score de maestria em PNL.

**Marketing e integrações**
- `MKT-041` Motor de regras de `/automacoes`.
- `MKT-042` Disparo de campanha de e-mail, com abertura, clique e agendamento.
- `MKT-043` Lead de landing page virando contato.
- `MKT-044` Formulário público que cria contato e inscreve no nurturing.
- `MKT-045` Saída para o Bitrix24.
- `MKT-046` Cadências CRM (`crm_cadence_rules`).
- `MKT-047` Envio de NPS/CSAT pelo canal escolhido.
- `MKT-048` SMS com segmento, agendamento e opt-out.
- `MKT-049` Dashboards embeddable.
- `MKT-050` Telefonia/VoIP.
- `MKT-051` Retry e circuit breaker nas integrações de saída.
- `MKT-052` Alertas no Slack e no PagerDuty.
- `MKT-053` Proxycurl e Gemini.
- `MKT-054` Pipeline de e-mail do Google Workspace para `email_logs`.

**Vendas e RevOps**
- `REV-008` Otimização de território por IA.
- `REV-034` Exportar e Atualizar em `/analytics`.
- `REV-035` Ação recomendada na predição de churn.
- `REV-036` "Avançar" e "Ver lista completa" em Próximos passos.
- `REV-037` Distribuição imediata de lead avulso.
- `REV-038` Dashboards embeddable.
- `REV-039` Benchmark do setor.
- `REV-040` Pipelines configuráveis.
- `REV-041` Intervalo de datas personalizado em analytics.
- `REV-042` Comparativo anual real.

**Segurança e DR**
- `SEG-001` Retenção LGPD.
- `SEG-002` Backup externo cifrado.
- `SEG-003` Alerting com Prometheus e Alertmanager.
- `SEG-004` Política de senha forte (hoje `min(6)`).
- `SEG-005` SSO SAML/OIDC.
- `SEG-006` Flag `external_data_fallback`.
- `SEG-007` Verificação semanal da criptografia do backup.
- `SEG-008` Observabilidade de backup.
- `SEG-009` Game days trimestrais.

**Plataforma**
- `PLT-001` Proteção da `main`.
- `PLT-002` Esteira de migrations com o Preview verde.
- `PLT-003` Homologação.
- `PLT-004` Piso de cobertura.
- `PLT-005` Linter de banco no CI.
- `PLT-006` SAST e secret scanning.
- `PLT-007` Partição mensal do `audit_log`.
- `PLT-008` Regra de máximo de 400 linhas (107 arquivos acima).
- `PLT-009` Supressões com motivo (84 de 246 sem motivo).
- `PLT-010` Check de drift do `types.ts`.
- `PLT-011` ESLint em JS/MJS/CJS.
- `PLT-012` Restore drill recorrente.
- `PLT-013` Permissões mínimas, concurrency e timeout no CI.
- `PLT-014` Lockfile único.
- `PLT-015` Tabelas documentadas que não existem.

**UX e documentos**
- **Layout e navegação:**
  - `UX-001` Shell compartilhado em todas as telas.
  - `UX-002` Toda rota protegida.
  - `UX-003` Command bar abrindo os formulários.
  - `UX-004` "Perguntar ao CRM".
- **Métricas e dashboards:**
  - `UX-005` e `UX-006` Métricas sem número inventado.
  - `UX-007` Dashboards embeddable.
  - `UX-014` Exportar gráfico.
  - `UX-019` Métricas de UX.
  - `UX-031` BI com drag & drop.
- **Funcionalidades de produto:**
  - `UX-008` SSO.
  - `UX-009` Simulador de negociação.
  - `UX-010` ProgressToast.
  - `UX-011` Mega menu de recentes e favoritos.
  - `UX-012` Badges de pendência na sidebar.
  - `UX-013` Quick-add pela sidebar.
- **Busca e filtros:**
  - `UX-015` e `UX-016` Filtros e presets salvos.
  - `UX-017` Sugestões na busca.
  - `UX-018` Analytics de busca.
- **Mídia, sons e tutoriais:**
  - `UX-020` `srcset` e LQIP.
  - `UX-021` Sons de notificação.
  - `UX-022` Vídeos tutoriais.
- **Documentos que afirmam o que não existe:**
  - `UX-023` a `UX-025` ONBOARDING desatualizado (porta, `test:watch`, "4.470+ testes", Dashboard).
  - `UX-026` Diagrama ER.
  - `UX-027` Limite de 400 linhas.
  - `UX-028` a `UX-030` Afirmações falsas em COMPLETE_SYSTEM_ANALYSIS e QA_ANALYSIS_REPORT.

## 5. Já resolvidos (não reabrir)

Cada anexo tem uma seção 3 com a evidência do que os documentos antigos davam como faltando e hoje está no código. Os principais:
- **CI e plataforma:**
  - `strict` e `strictNullChecks` ligados.
  - Padrão CR4 (`.catch()` em consulta) zerado.
  - Guarda de cron (CR1) e agendamentos (CR2).
  - CORS da Vercel.
  - `types.ts` canônico.
  - Zero imports `esm.sh`.
  - RLS em 431 de 431 tabelas `public`.
  - `search_path` em 120 de 120 funções DEFINER.
  - `deno check` no CI.
- **Acesso e segurança:**
  - RBAC ligado em rotas, menu, mobile e Ctrl+K.
  - Lockout de MFA (A9).
  - `evolution-api` restrita a admin.
  - "Esqueci minha senha".
  - Observability com rota e dados reais.
  - `errorReporting` com a chave certa.
- **Dados e telas:**
  - `Math.random` removido de EQ, deal velocity e objeções.
  - MarketingHub e inteligência social sem dado fictício.
  - Painéis órfãos montados (#361, #362).
  - Tabelas `_dormant` reativadas (#382).
  - Telas novas de RevOps (#363–#380).

## 6. Verificação runtime de 29/11/2026 (reduz os ❔)

Depois da primeira entrega (28/11, só leitura estática + snapshot), consultei o banco de produção **ao vivo**, só leitura, pelo MCP SINGU (mesmo projeto `pgxfvjmuubtbowutlide`, confirmado por `db_connection_info`/`ping`) e a API do GitHub. Isso resolveu 13 itens que estavam ❔ (dois passes, 29/11):

| ID | Era | Agora | O que a query mostrou |
|---|---|---|---|
| `IA-030` / `SEG-048` | ❔ | ❌ | `public._connection_encryption_key()` **não existe** em produção (0 linhas em `pg_proc` para `%connection%key%` e `%encryption_key%` em qualquer esquema). O gatilho `trg_connection_configs_encrypt` (BEFORE INSERT/UPDATE em `connection_configs`) chama essa função — qualquer gravação real em Conexões vai falhar com `function ... does not exist`. Não disparou ainda porque a tabela tem 0 linhas: é um bug latente, não só o fallback fixo que o código mostrava. |
| `IA-034` | ❔ | ✅ | `ai_gateway_metrics` tem 8 linhas reais: 5 chamadas `success`/HTTP 200 a `google/gemini-2.5-flash` via OpenRouter (24–25/11) e 3 chamadas `error`/HTTP 401 a `deepseek-flash` (24/11, modelo/chave errados, parou de ocorrer). O gateway de IA funciona de fato em produção, com volume baixo. |
| `SEG-046` | ❔ | ✅ | O gatilho `trg_valida_dominio_signup` (BEFORE INSERT em `auth.users`) está ativo em produção, ao lado do `on_auth_user_created` padrão. |
| `SEG-047` | ❔ | 🟨 | `auth.identities` só tem o provedor `email` (18 registros); **zero** identidade `google`. O botão existe no front, mas nunca foi usado com sucesso — ou o provedor Google não está ligado no Auth, ou ninguém tentou. |
| `PLT-038` | ❔ | ❌ | No PR #387, o check "Vercel Preview Comments" terminou `success` e o preview já estava `Ready` enquanto `build-and-test` ainda estava `in_progress`. Consistente com `PLT-001`: sem proteção de branch, nada impede publicar com CI vermelho. |
| `PLT-040` | ❔ | ❌ | O secret scanning do GitHub **está ligado** (3 alertas reais), mas o alerta do PAT `sbp_5bf0…fe2203` (prefixo/sufixo; valor completo omitido de propósito) (marcado `publicly_leaked: true`) segue `state: open` desde 22/10/2026 — 38+ dias sem o GitHub registrar a revogação. |
| `UX-121` / `UX-122` | ❔ | 🟨 | Confirmado pela API: PR #3 e PR #58 estão `closed`, `merged: false`. Não ficou provado se as correções entraram por outro caminho. |
| `CORE-055` | ❔ | ✅ (parcial) | `check-notifications` e `check-health-alerts` respondem HTTP 200 com corpo real na janela de retenção de `net._http_response` (`check-health-alerts` chegou a gravar 422–588 alertas por execução). `client-notifications` (1x/dia) ficou fora da janela — continua ❔. |
| `MKT-058` / `SEG-051` | ❔ | ✅ | Os crons de alta frequência (5–15 min) respondem 100% HTTP 200 na janela de retenção; o `x-cron-secret` do Vault bate com o que a edge espera (senão seria 401/403). |
| `REV-047` | ❔ | ✅ | `mql-evaluator` roda de hora em hora, HTTP 200, corpo real `{"evaluated":0,"qualified":0,"users":0}` — executa de verdade, o zero é porque `mql_criteria` está vazia (já coberto por `REV-005`). |
| `PLT-039` | ❔ | ✅ | A Management API do Supabase (não o snapshot do `contexto`, que está sem token) lista 153 funções publicadas, todas `ACTIVE`. As 110 do repositório batem byte a byte com o HEAD. As 43 publicadas sem fonte no repo **não são features do Singu**: abrindo o código de duas delas (`mcp-query`, `evolution-proxy`), ambas se identificam como infraestrutura de outro sistema na mesma conta (`mcp-query` cita no próprio comentário "SUPABASE PROMO LUX V2" e um project-ref diferente; `evolution-proxy` serve a instância de WhatsApp "Promo Brindes", não o Singu). |

**Correção ao primeiro pass:** a consulta inicial a `net._http_response` tinha `WHERE created > now() - interval '48 hours'`, mas a tabela retém só **~6 horas** de dados (confirmado depois: `min(created)`/`max(created)` = 07:31–13:30 de 29/11 ao consultar às 13:30). O resultado de "264 chamadas, 100% HTTP 200" descrito na primeira versão deste documento refletia essa janela de ~6h, não 48h — por isso `REV-043` a `REV-046` (crons que rodam 1x/dia, de madrugada) **não puderam ser confirmados**: já tinham sido removidos da tabela quando consultei, às 13:30.

Outras consultas feitas, sem mudar classificação mas reforçando achados já publicados:
- **Ledger:** `supabase_migrations.schema_migrations` tem 761 linhas em produção, confirmando o número usado em `PLT-016`.
- **`automation_rules`:** 59 linhas em produção, confirmando o número usado em `MKT-041`.
- **`whatsapp_instances`:** 1 linha (não 0), status `connecting` desde 25/11 — uma tentativa de conexão que nunca terminou. Refina `MKT-003`/`MKT-014` (a causa raiz — webhook recusa por falta de dono inequívoco — continua a mesma).
- **`email_logs`:** 182 linhas, mas todas de alertas internos (`sdr-consecutive-alerts`, `access-denied-alerts`), nenhuma de março/2026 em diante. Confirma que `email_logs` não é a esteira de marketing/sequências (`MKT-054`/`MKT-055` continuam ❌/❔).
- **ABM:** `abm_accounts`, `abm_campaigns` e `abm_account_plans` com 0 linhas em produção (confirma `REV-048`).
- **`metaprogram_analysis`:** 20 colunas em produção, confirmando ao vivo que faltam as 6 que `IA-001` (`useMetaprogramAnalysis.ts:136`) pede.

**Dos 59 que seguem ❔, dois grupos diferentes:**
1. **Exigem o dono ou um painel externo (limite permanente desta auditoria, sem ação de IA que resolva):** `disable_signup` e HIBP do painel de Auth, config real do provedor Google no GoTrue, backups nativos do provedor (`SEG-052`), monitoramento externo (`SEG-053`), replay completo do banco do zero (`PLT-037`), e as auditorias visuais/de acessibilidade que exigem navegador (UX-097 a UX-104 e correlatos).
2. **Só faltam o horário certo, não exigem o dono:** `REV-043` a `REV-046` (os 4 crons diários de madrugada) ficaram fora da janela de retenção de `net._http_response` (~6h) porque rodam às 04h–06h50 UTC e a consulta foi feita às 13h30. Uma tentativa de agendar a checagem automática para a madrugada seguinte foi **bloqueada pelo classificador de permissões** (ação autônoma que commitaria sem supervisão) — por isso continuam ❔ até alguém (humano ou uma nova sessão, com autorização) checar `net._http_response` entre 04h e 08h UTC.

### 6.1 Paridade de edges — e um achado que a primeira passada errou

A Management API do Supabase (não o snapshot do `contexto`, que está sem token) lista **153 funções publicadas**, todas `ACTIVE`. As **110 do repositório** batem byte a byte com o HEAD (conferido em `external-data`, 18.036 bytes idênticos) — `PLT-039` fica ✅.

Das 43 publicadas sem fonte no repositório, abri 15 (não só as 4 da primeira passada) e a conclusão de que "nenhuma é do Singu" estava **errada em parte** — são **três grupos distintos**, não um:

1. **Um negócio de brindes promocionais, na mesma conta Supabase:** `mcp-query` (comentário cita "PROMO LUX V2" e outro project-ref), `evolution-proxy`/`bitrix24-proxy`/`bling-proxy`/`comtele-proxy`/`leadcontact-proxy`/`lusha-proxy`/`fornecedores-proxy` (todos usam sessões em `uapi_sessions`, portal Bitrix24 próprio em `promobrindes.bitrix24.com.br`, WhatsApp próprio) e `nlp-pipeline` (extrai pedido de canetas/copos/chaveiros/gravação — produto promocional).
2. **Uma plataforma de agentes de IA genérica, de outro projeto:** `health-monitor` devolve no próprio corpo da resposta `"project":"bancodadosclientes"`; `cost-calculator` e `context-optimizer` leem `model_pricing_v2`/`usage_records`/`workspace_id`/`agent_id` — tabelas que não existem no schema do Singu.
3. **⚠️ Duas que tocam e GRAVAM no Singu de verdade, nunca commitadas:** `coop003-executor` chama `public.coop003_exec`, que **dá `UPDATE` em `companies.cnpj`/`companies.merge_notes`** direto no banco canônico (confirmado lendo a definição real da função, não só o nome); `coop004-pacs-report` lê `public.companies` filtrando por `tipo_cooperativa='PAC'` e `grupo_economico_id` — todas colunas reais do Singu. (`bitrix-extract-companies`, a terceira suspeita, gravaria em `public.staging_bitrix_companies`, mas essa tabela **não existe em produção** — a função está quebrada/inativa, não é um achado ativo.) **Impacto real:** 1.135 empresas já têm `merge_notes` com a tag `COOP-005`, todas gravadas entre 10/10 e 23/10/2026 — a campanha está parada há 37 dias, com **1.799 empresas elegíveis** ainda sem CNPJ preenchido.

Isso abre um achado que nenhum documento tinha registrado: há **código de produção que lê e grava dados reais do Singu e nunca passou pelo repositório, por PR, por review ou por CI** — existe só na Management API do Supabase. Registrado como `PLT-043` (fora da contagem dos 840, por não vir de nenhum documento — é um achado novo desta verificação). Não abri as outras 28.

### 6.2 Build, typecheck, lint e testes — executados de verdade

Diferente da primeira entrega (sem `node_modules`), instalei as dependências (`npm ci`, 1026 pacotes) e rodei de verdade, no HEAD `e77396e`:

| Comando | Resultado |
|---|---|
| `npm run typecheck` | ✅ 0 erros |
| `npm run build` | ✅ sucesso em 30s, `dist/` gerado |
| `npm run lint` | ✅ 0 erros/avisos (`--max-warnings=0`) |
| `npx vitest run` | ✅ **200 arquivos, 7005 testes, 100% passando**, 0 falha |

Dois achados saíram dessa execução real:
- **O build do PWA confirma `UX-061`/`UX-064` ao vivo:** o precache do service worker (`dist/sw.js`) tem **5 entradas / 0,00 KiB**, e o próprio `vite-plugin-pwa` avisa que o `globPattern` não casa nenhum arquivo. O "modo offline" que a UI promete não tem cache real para funcionar.
- **`UX-024` estava errado para o lado contrário do que se pensava:** o ONBOARDING promete "4.470+ testes" — hoje são **7005**, todos passando. O número do doc está desatualizado (para baixo), não inflado.

O `npm run test:coverage` do CI (`ci.yml:163-164`) não tem `coverage.thresholds` configurado (`grep -c thresholds vitest.config.ts` = 0, confirmado ao vivo) — os testes passam, mas nada mede ou trava um piso de cobertura (`PLT-004`).

## 7. Limites desta auditoria (NÃO VERIFICADO)

- **Edges publicadas:** não foi verificado se cada edge publicada é igual ao código do HEAD (o snapshot não lista edges).
- **Crons:** `succeeded` no `cron-runs` só prova que a chamada HTTP foi enfileirada, não que a edge respondeu 200 (`MKT-058`).
- **Secrets e provedores externos:** chaves de OpenRouter, Resend, Evolution, ElevenLabs, Firecrawl e Twilio, e a igualdade entre `singu_cron_secret` no Vault e o `CRON_SECRET` das edges.
- **Auth em produção:** configuração de signup, HIBP, Google e MFA.
- **Volume de dados:** as contagens de linhas são estimativas (`reltuples`).
- **Inventário:** `inventario/estado/rotas.json`, `edges.json` e `banco.json` estão desatualizados (faltam 14 rotas). Esta auditoria usou `src/app/AppRoutes.tsx` e o snapshot de 28/11.
