# Segurança e documentos raiz

[Voltar ao índice da matriz reconciliada](MATRIZ_RECONCILIADA_20261012.md)


**Origem:** docs/auditoria/01_ACHADOS_SEGURANCA.md; docs/lacunas/A_docs_raiz_e_memoria_lovable.md.

## Reconciliação — segurança e documentos raiz

**Base:** `a2b73c7dee837f19aa756e6afe385eba837b5d54`. Revisão somente leitura, em 12/10/2026. README, CONTRIBUTING, AGENTS, índice das lacunas, os dois anexos e o consolidado foram lidos integralmente. Graphify foi consultado e confrontado com código; não constitui prova de produção.

## Prioridades confirmadas para o pai

1. **SEC-6: bloqueio SSRF incorreto.** `connection-tester` compara inteiro com sinal com bases IPv4 sem sinal. Reprodução matemática local do predicado: 127.0.0.1/10.0.0.1 bloqueados; 172.16.0.1/192.168.0.1/169.254.1.1 não bloqueados. Não houve requisição a rede privada. Normalizar uint32, cobrir IPv6 mapeado e revisar DNS/egress. Atualização de configuração filtra proprietário, mas inserção de logs não confirma ownership antes de escrever.
2. **A9: bloqueio circular de MFA.** Todo admin em AAL1 é encaminhado a `/seguranca`, que também está dentro da guarda e retorna conteúdo nulo. Mesmo alcançando o componente, fator já verificado mostra somente “2FA ativo”, sem desafio para elevar a sessão. Separar enrollment/challenge acessível em AAL1 e conservar conteúdo administrativo protegido por AAL2.
3. **A1–A3: credenciais e criptografia.** Zero PATs detectados nos arquivos correntes examinados, mas remoção não revoga históricos. Usuário deve rotacionar PAT/senha; permanece um JWT literal legado em migration e fallback determinístico de criptografia. Não declarar chave segura sem verificar GUC. Remover fallback com plano de recifragem, sem perder acesso a credenciais existentes.
4. **A6: main sem proteção.** API GitHub retornou “Branch not protected”; regras aplicáveis e rulesets, incluindo herdados, retornaram listas vazias. Proteger fluxo de merge/checks; conferir separadamente o gating Vercel.
5. **X-02: operações manuais versus cron.** Botões enviam JWT a endpoints que exigem `x-cron-secret`. Não corrigir trocando a guarda por “qualquer autenticado”: jobs globais precisam de autorização administrativa; jobs individuais, escopo de proprietário. Agendamentos remotos continuam não verificados.
6. **A10 e AUDC-01 antes de reativar integrações.** Evolution aceita operações destrutivas sem admin; Ask CRM ainda executa SQL validado por regex com service role. Manter integrações adiadas desabilitadas, sem solicitar chaves nesta etapa.

## Evidências e limites

Passaram **46 testes Vitest** de contratos do proxy/isolamento/autenticação do error reporter, **28 testes Deno** de autenticação/tenant guard e o checker de CORS. Não houve testes UI, escrita SQL, deploy ou alteração de arquivos versionados. Scanner redigido dos arquivos versionados, excluindo grafo derivado: **0 PATs Supabase/GitHub; 1 JWT literal legado**. Valores não reproduzidos.

GET do frontend canônico: HTTP 200, CSP HTTP presente; bundle `/assets/js/index-BoFRLH6I.js` referencia somente `pgxfvjmuubtbowutlide.supabase.co` entre URLs Supabase encontradas. Isso não verifica todos os fluxos/envs nem usuários no Lovable. GitHub settings são evidência remota atual, não propriedade do SHA.

Não houve acesso SQL nesta unidade. **Ausência de prova não significa ausência de tabela, cron, grant ou secret.** “RESOLVIDO NO CÓDIGO” nunca significa publicado. PRs [108](https://github.com/adm01-debug/Singu_V2/pull/108) e [109](https://github.com/adm01-debug/Singu_V2/pull/109) foram contextualizados pelo pai; não foram usados como prova de correção permanente nem revalidados aqui. Nenhum item desta unidade foi atribuído a esses PRs por inferência.

**Notação:** `F/` = `supabase/functions/`; `M/` = `supabase/migrations/`; `H/` = `src/hooks/`; `C/` = `src/components/`; `R` = `src/app/AppRoutes.tsx`; `A` = `docs/lacunas/A_docs_raiz_e_memoria_lovable.md`. Prefixos numéricos de migrations identificam o arquivo único correspondente. Linhas de `A` são referências documentais, não provas operacionais.

## Segurança: A1–A10 e SEC-*

| ID | Estado | Evidência atual | Falta | Aceite |
|---|---|---|---|---|
| A1; HER-01 | NÃO VERIFICADO NO RUNTIME | Scanner corrente: zero PAT; histórico informado pelo pai | Revogar PAT/senha históricos | Antigas credenciais recusadas; novas funcionam, sem exposição |
| A2 | RESOLVIDO NO C?DIGO (verificado 05/12/2026) | supabase/migrations/20260417120721 (JWT removido) + 20261205140000_drop_cron_com_jwt_literal.sql; job ativo = singu-edge-validation-queue-worker (20261111210500) com x-cron-secret do Vault | Nenhuma migration contem JWT literal (grep eyJ = 0). Em Postgres 16 descartavel com cron.job simulado: migration remove validation-queue-drain e preserva o job atual. | Migration/cron não dependem de JWT embutido |
| A3 | RESOLVIDO NO C?DIGO (verificado 05/12/2026) | 20261201015644_connection_encryption_key_via_vault.sql: chave gerada por gen_random_bytes no Vault, sem fallback; sem segredo a funcao RAISE EXCEPTION (fail-closed) | A versao com chave fixa (20260420120250) foi substituida e nenhuma migration posterior recria o fallback. | Sem GUC não cifra; dados existentes continuam recuperáveis |
| A4 | NÃO VERIFICADO NO RUNTIME | Bundle Vercel canônico; `supabase/config.toml:1` ainda aponta projeto antigo | Lovable, uso humano e defaults de CLI | Fronts/deploys aprovados utilizam projeto canônico |
| A5 | RESOLVIDO NO CÓDIGO | F/_shared/auth.ts:70–88 inclui Vercel; teste Deno passou | Publicação em todas as funções | Preflight/POST do domínio real funcionam |
| A6; NV-03 | RESOLVIDO NA INFRA (05/12/2026) | API GitHub protection/main:404; branch_rules/rulesets:[] | Proteção e gate Vercel | API confirmou `required_status_checks=[build-and-test]`, `allow_force_pushes=false`, `allow_deletions=false`; `enforce_admins=false` para o dono nao ficar travado |
| A7 | NÃO VERIFICADO NO RUNTIME | Preview verde informado pelo pai para PRs posteriores | Ledger/migrations permanentes | Preview e banco canônico alinhados, sem inferir aplicação do rollback |
| A8 | RESOLVIDO NO C?DIGO (verificado 05/12/2026) | 20260925102411: trigger trg_valida_dominio_signup em auth.users le DOMINIOS_SIGNUP_PERMITIDOS de config_regras_negocio; fail-closed quando vazio | Postgres 16 descartavel: gmail.com recusado, dominio falsificado recusado, B@PromoBrindes.com.BR aceito, config vazia bloqueia todos. | E-mail externo recusado; usuário sem papel não lê dados alheios |
| A9 | RESOLVIDO NO C?DIGO (verificado 05/12/2026) | R:31–35,154; H/useMFAGuard.ts:30–39; C/security/TwoFactorSetup.tsx:33–46 | Enrollment/challenge navegável | `MFAGuard` aceita `setupFallback` e `/seguranca` recebe a tela de configura??o dentro da guarda (sem redirect circular); `useMFAGuard.test.tsx` 10/10 passando |
| A10 | RESOLVIDO NO CODIGO | F/evolution-api/index.ts:49-68: withAuth + rpc has_role admin exigido antes de qualquer acao; usuario comum recebe 403 | Admin; integração segue adiada | Usuário comum recebe 403 antes de qualquer ação externa |
| SEC-1 | RESOLVIDO NO CÓDIGO | M/20260720000001*:18–68; M/20261006120000*:61–108 revoga anon/policies; RPC pública por token | ACL/policies publicadas | Anon não enumera tokens; token específico permite resposta válida |
| SEC-2 | RESOLVIDO NO CÓDIGO | F/external-data:184–195,455–475,495–534,602–655: RLS nas leituras/RPC e ownership nas mutações | Confirmar RLS no remoto | Dois usuários reais não cruzam dados ou identidade |
| SEC-2b | RESOLVIDO NO CÓDIGO (verificado 05/12/2026) | F/external-data:504,531 encaminha selectedColumns sem validar relações embutidas | Aplicar whitelist também às relações de select | Relação fora da whitelist recusada antes da consulta |
| SEC-2c | RESOLVIDO NO CÓDIGO | F/external-data:547–575; F/_shared/tenant-guard.ts:86–105; 6 testes passaram | Regressão completa no endpoint | Colunas/métodos inválidos não alteram escopo |
| SEC-3 | RESOLVIDO NO CÓDIGO | F/bitrix24-webhook:40; evolution-webhook:20; lux-webhook:18 exigem secrets | Deploy; Bitrix/Evolution adiadas | Header ausente/errado recusado antes de mutação |
| SEC-4 | RESOLVIDO NO CÓDIGO | F/_shared/auth.ts:239–249; guards em nurturing:22, DLQ:27, validation:24 e demais crons citados | Secret/agendamentos efetivos; X-02 | Sem segredo não executa; job autorizado só uma vez |
| SEC-5 | RESOLVIDO NO CODIGO | F/_shared/auth.ts:78-89: ALLOWED_ORIGINS fechada + regex singu-v2-*-juca1.vercel.app; .lovable.app/.lovableproject.com removidos | Restringir previews ao projeto necessário | Origem Lovable arbitrária não recebe autorização CORS |
| SEC-6 | RESOLVIDO NO C?DIGO (PR #508) | F/connection-tester:71–73; reprodução local falhou em três faixas; redirects bloqueados:163–170 | CIDR uint32, IPv6/egress e ownership dos logs | `_shared/safe-http.ts` usa `ipaddr.range()` (cobre faixas especiais, mapeadas IPv4-em-IPv6, NAT64, 6to4) e pin o endereco validado; 9 testes Deno passaram com `deno test --allow-net` |
| SEC-7 | RESOLVIDO NO CÓDIGO | F/mcp-server:42–60 remove delimitadores e filtra owner | Deploy/regressão | Busca com separadores não amplia resultados além do proprietário |

## Documentos raiz e memória Lovable: matriz completa

| ID | Estado | Evidência atual | Falta | Aceite |
|---|---|---|---|---|
| PLAN-01; AUDS-01 | RESOLVIDO NO CODIGO | .lovable/plan.md:1-22 sem selo 10/10; metrics rastreaveis ao CI (tsc, rls/run.sh, error-budget) | Retirar “10/10”/“100%” sem prova | Claims rastreáveis a execução datada |
| PLAN-02; MEM-F09 | NÃO VERIFICADO NO RUNTIME | F/system-health-snapshot e R/admin/error-budget; agendamentos prometidos A:133 | Jobs, retenção e alertas reais | Janela medida, snapshot recente e alerta entregue |
| PLAN-03; MEM-A02; NV-05 | NÃO VERIFICADO NO RUNTIME | `scripts/check-backend-linter-baseline.mjs:17–23` aceita stdin vazio; não chamado pelos workflows | Linter remoto; ligar ratchet alimentado | Relatório atual; aumento bloqueia CI, vazio falha |
| PLAN-04 | RESOLVIDO NO CODIGO | .lovable/plan.md:15 declara que tsgo nunca esteve no package.json e que o gate e tsc --noEmit; tsconfig.app.json:19-21 strict/noImplicitAny/strictNullChecks ativos | Alinhar documentação e nível de checagem | Plano corresponde ao gate e suas limitações |
| IDX-01; CL-05 | RESOLVIDO NO CODIGO | .lovable/memory/index.md sem WorkspaceMode; H/useWinLoss.ts:479-485 sem any/@ts-ignore; tsconfig estrito | Conciliar regras e exceções | Docs não afirmam zero any/400 linhas universal |
| IDX-02 | DECISÃO DE PRODUTO/INTEGRAÇÃO ADIADA | `.lovable/memory/index.md:9`; `ARCHITECTURE.md:125–126` proíbem módulos | Não construir; decidir buscas IA residuais de produtos | Inventário distingue leitura ERP de módulo novo |
| MEM-F01 | RESOLVIDO em `src/components/admin/AdminQuickActions.tsx` (PR #508) | Descartava nada e só recarregava a página | Limpeza real ou rótulo honesto | Agora apaga localStorage (preservando token de sessão), sessionStorage e Cache Storage antes do reload |
| MEM-F02 | RESOLVIDO em `src/components/admin/AdminQuickActions.tsx` (PR #508) | Botão "Rodar Testes" só pinguava três dependências | Renomear diagnóstico ou ligar testes | Renomeado para "Diagnóstico de Dependências"; mensagem não anuncia suíte completa |
| MEM-F03 | RESOLVIDO em `15f47d124` (PR #508) | `supabase/functions/health/index.ts` expõe `integrations` com check por provedor; `src/pages/AdminDashboard.tsx` deriva o card de `healthData.integrations` e lista o estado de cada um | Derivar cada integração de seu check real | Banco saudável não implica integração saudável |
| MEM-F04 | RESOLVIDO NO C?DIGO (verificado 05/12/2026) | F/audit-analytics existe; busca src sem consumidor | Ligar agregação ou corrigir doc | `AuditAnalyticsPanel` + `useAuditAnalytics` consomem a edge function e estao montados em `AdminAuditTrail.tsx:191` |
| MEM-F05 | NÃO VERIFICADO NO RUNTIME | F/cs-health-recalc:7 exige cron; promessa A:129 | Agenda/alertas | Recalcular em horário comprovado e alertar queda |
| MEM-F06 | RESOLVIDO NO CODIGO | F/useEmailCampaigns.ts: deliveryConfirmed; rotulos Preparar envio; envio so apos confirmacao do provedor | Produtor de entrega | Só enviado após confirmação; erro nunca simula envio |
| MEM-F07 | RESOLVIDO NO CODIGO | H/useApplyFoundEmail.ts:46-62: is_verified false + enqueue em validation_queue; score nao conta como verificado | Confirmar trigger remoto/validação | Candidato entra na fila; score não equivale a entrega válida |
| MEM-F08 | RESOLVIDO em `7968815f6` (PR #508) | C/admin/EmailPipelineStatus.tsx:30 estava definido, sem import consumidor | Montar widget ou retirar promessa | `EmailPipelineStatus` montado no AdminDashboard, consumindo `email-pipeline-health` |
| MEM-F10 | NÃO VERIFICADO NO RUNTIME | F/forecast-snapshot-cron:8 exige cron | Agenda/publicação | Snapshot diário recente, sem duplicação |
| MEM-F11 | RESOLVIDO NO C?DIGO (verificado 05/12/2026) | H/useForecasting.ts:119–136; sem consumidor de useClosePeriod | Ação navegável | `Forecasting.tsx:22,54` usa `useClosePeriod`, que grava `status=closed` e `closed_at` |
| MEM-F12 | RESOLVIDO em `eef063dd0` (PR #508) | C/intelligence/GraphTab.tsx anunciava BFS sem algoritmo | Calcular caminho ou retirar BFS | `src/lib/graphPath.ts` (BFS, 7 testes) + `highlightPath` no NetworkVisualization; desconectado nao inventa conexao |
| MEM-F13; MEM-F16 | MEM-F16 RESOLVIDO em `5fe609851` (PR #508); MEM-F13 ja estava montado no CORE-053 | C/lead-scoring/LeadScoreCard estava sem consumidores; a ficha usava o card client-side | Montar widgets previstos; nao confundir outro LeadScoreCard | Contato/empresa exibem sinais de intencao e o score oficial do servidor |
| MEM-F14 | RESOLVIDO NO C?DIGO (verificado 05/12/2026) | Regra reposta no motor novo: fn_segmento_cliente retorna INATIVO por RODIZIO_DIAS_PROTECAO_POS_PEDIDO; rodizio_closer_executar/sdr_executar rotacionam so esse segmento; crons singu-rodizio-segmentar e execucao diaria em 20260924213115_t213_rodizio_pg_cron_jobs.sql | Referencia a EF lead-routing removida: LeadRoutingModule.tsx:62-73 documenta; QuickDistributeWidget chama rodizio_closer_executar (src/lib/rodizioRpc.ts:32). | Regra de inatividade seleciona e redistribui somente leads elegíveis |
| MEM-F15 | RESOLVIDO NO CODIGO (verificado 05/12/2026) | F/lead-score-cron:50 enfileirava e nao drenava; so o clique manual processava | Cron drena a fila | Item enfileirado termina processado uma vez |
| MEM-F17 | RESOLVIDO NO CODIGO (verificado 05/12/2026) | F/nurturing-runner e F/mql-evaluator agendados em M/20261111210500_agenda_edge_functions_cron.sql | Agenda remota | Avanco periodico e classificacao registrados |
| MEM-F18; MEM-F19 | RESOLVIDO NO CODIGO (verificado 05/12/2026) | F/nurturing-runner envia via Evolution e so avanca com id do provedor; falha pausa com error_message; F/send-transactional-email (Resend) existe e tem cron | Entrega efetiva | Nao marcar sucesso/avancar sem resultado confirmado |
| MEM-F20 | RESOLVIDO NO CODIGO (verificado 05/12/2026) | F/revops-snapshot-builder:137-141 gera alerta warning em -15% e critical em -30%; cron singu-edge-revops-snapshot-builder agendado | Agenda/alertas reais | Snapshot completo e alerta -15%/-30% comprovados |
| MEM-F21 | RESOLVIDO NO CÓDIGO (verificado 05/12/2026) | C/playbooks/PlaybookSuggestionDrawer.tsx:25 sem consumidor | Entrada contextual | Pipeline/contato abrem sugestões acionáveis |
| MEM-F22 | RESOLVIDO NO CÓDIGO (verificado 05/12/2026) | Busca src/F sem seed_playbook_defaults; M/20260924144037*:45 revoga EXECUTE | Entrada de onboarding e autorização | Usuário autorizado popula playbooks, sem duplicar |
| MEM-F23 | DECISÃO DE PRODUTO/INTEGRAÇÃO ADIADA | F/send-sms-campaign exige Twilio; decisão explícita do usuário | Nenhuma chave solicitada | Reabrir somente após decisão e teste de entrega |
| MEM-F24; MEM-F25 | RESOLVIDO NO CODIGO | Header.tsx:11,102 monta SystemHealthWidget; AppSidebar.tsx:321 monta VersionBadge; stat-card.tsx:109 usa TechTooltip | Header/tooltips/badge ou atualizar docs | Componentes visíveis com dados/versão corretos |
| MEM-F26 | RESOLVIDO NO CODIGO | F/_shared/auth.ts:359-372 requireCronSecretOrAuth: cron secret OU JWT; worker usa a guarda | Corrigir ação manual; agenda real | Autorizado processa; comum não dispara job global |
| MEM-F27 | RESOLVIDO NO CÓDIGO (verificado 05/12/2026) | C/win-loss/WinLossCaptureDialog.tsx:21 sem consumidor no Kanban | Captura ligada à conclusão | Ganho/perda gera registro, sem duplicação |
| MEM-F28 | NÃO VERIFICADO NO RUNTIME | C/win-loss/ReasonsEditor.tsx:36–51 chama seed; H/useWinLoss.ts:225 chama RPC | EXECUTE/contrato remoto | “Popular padrões” funciona e é idempotente |
| MEM-F29; MEM-F32; MEM-F38 | DECISÃO DE PRODUTO/INTEGRAÇÃO ADIADA | F/conversation-coaching-digest e connection-anomaly-detector; C/dashboard/DailyBriefingCard:82–115 é determinístico | IA/LOVABLE_API_KEY adiada; não anunciar briefing IA | Futuro aceite com chamada real; hoje informar indisponibilidade |
| MEM-F30; AUDS-02; NV-06 | NÃO VERIFICADO NO RUNTIME | `supabase/config.toml:1` só project_id; sem verify_jwt por função | Flags reais/versionamento | Função pública usa autenticação própria; privada exige JWT |
| MEM-F31 | RESOLVIDO NO CODIGO | FALSO POSITIVO: WorkspaceMode nao existe em src/ nem e prometido por nenhuma tela; referencia removida da lista de lacunas | Implementar ou retirar promessa | Alternância tem efeito persistido, não só documentação |
| MEM-F33; CT-01 | RESOLVIDO NO CODIGO | docs/incidents/ criado com README (modelo) + 2026-10-12-ask-crm-leitura-de-papeis.md; .lovable/memory/standards/code-quality-and-engineering-standards.md criado | Destinos reais/incidentes | Links resolvem; incidente relevante possui post-mortem |
| MEM-F34 | RESOLVIDO NO CÓDIGO | `src/lib/errorReporting.ts:116–149` corrigido; H/useWebVitals.ts:44–55 encaminha violações ao reporter; testes passaram | Publicação/ACL e painel RUM | Usuário autenticado envia; troca de conta não atribui erro errado |
| MEM-F35 | RESOLVIDO NO CÓDIGO (verificado 05/12/2026) | F/health-aggregate existe; consumidores src ausentes | Ligar consumidor público seguro | Status honesto sem revelar detalhes sensíveis |
| MEM-F36; CL-01 | RESOLVIDO NO CODIGO | FALSO POSITIVO: process-webhook-dlq/index.ts:23 usa requireCronSecretOrAuth, que aceita x-cron-secret OU JWT de usuario; chamada manual autenticada funciona | Autorização manual e agenda | Replay autorizado/idempotente; sem secret não executa |
| MEM-F37; CL-02 | RESOLVIDO NO CODIGO | IncomingWebhookFormDialog.tsx:64 invoca ai-suggest-mapping; drift coberto por SchemaDriftBanner.tsx + connection-anomaly-detector (schema_drift) + /admin/schema-drift | Pipeline de drift; IA segue adiada | Drift sinalizado, sem remapeamento silencioso |
| MEM-F39 | DECISÃO DE PRODUTO/INTEGRAÇÃO ADIADA | F/ask-crm:64–65 exige LOVABLE_API_KEY; hardening parcial:117–182 | Ver AUDC-01 antes de habilitar | Sem chave indisponível explícito; sem dados cruzados |
| MEM-A01 | RESOLVIDO NO CODIGO | package.json script check:providers; .github/workflows/ci.yml passo Provider order guard; scripts/lint-providers.test.mjs 3/3 (valida, ordem invertida, arvore vazia) | Integração de validação | Violação de provider bloqueia check executado |
| MEM-M01 | RESOLVIDO NO CODIGO | scripts/migration/verify/full-audit.sh --verificar-lista -> rc=0: 26 FATAL + 43 WARN + 10 FORA = 79 = todos os *.sql; --listar tambem devolve 79 linhas | Corrigir contagem/escopo | Inventário gerado corresponde aos checks executados |
| MEM-M02 | NÃO VERIFICADO NO RUNTIME | full-audit.sh:10 exige DEST_DB_URL; workflows não agendam bateria | Scheduler externo | Execução periódica datada e falha alertada |
| MEM-M03; NV-07 | NÃO VERIFICADO NO RUNTIME | Configs em monitoring; A:191,407 | Deployment/exporters/canais | Métrica coletada e alerta entregue ao canal real |
| MEM-M04; NV-09 | NÃO VERIFICADO NO RUNTIME | Revokes históricos e grants posteriores M/20261011195900*:130–133 | ACL efetiva por tabela/coluna | Cliente legítimo funciona; usuário alheio negado |
| MEM-M05 | RESOLVIDO NO CODIGO | M/20261205150000_ai_gateway_budget.sql (tabela + RPC check_ai_gateway_budget, service_role); F/_shared/aiGatewayBudget.ts consulta antes da chamada; ask-crm/index.ts:76-80 retorna 429 quando estoura | Budget/quota antes de reativar IA | Budget bloqueia antes de consumir provedor; telemetria não é limite |
| MEM-M06 | NÃO VERIFICADO NO RUNTIME | A:194 é backlog; chamadas Math.random/órfãos não equivalem todas a falha | Reexecutar inventário dirigido | Aleatoriedade sensível usa crypto; falsos órfãos separados |
| MEM-M07 | RESOLVIDO NO CODIGO | `scripts/monitoring/scan-hardcoded-secrets.sh` varre exporter + edge functions + scripts + monitoring; job secret-leak-scan do monitoring-lint.yml chama o script; fixture fora de functions/exporter e detectada (rc=1) e repo real passa (rc=0) | Scan completo com padrão PAT | Fixture redigida fora de functions/exporter é detectada |
| README-01; HO-01; AR-03 | RESOLVIDO NO CODIGO | README.md:116 conta 116 edge functions (conferido contra supabase/functions); migrations e demais paths conferidos | Gerar números/paths atuais | Docs batem com artefato do SHA |
| README-02 | RESOLVIDO NO CODIGO | Link para audit_report.pdf removido; o arquivo nao existe no repo (so audit_report.md) | Corrigir link/gerar artefato | Link abre relatório correto |
| README-03; HO-02 | DECISÃO DE PRODUTO/INTEGRAÇÃO ADIADA | F/evolution-api; integração sem chaves por decisão | WhatsApp adiado; A10 antes de reabrir | Não prometer envio/reconexão disponível |
| README-04; AUDC-05 | RESOLVIDO NO CODIGO | FALSO POSITIVO: o envio usa web-push sendNotification (_shared/push.ts:133), que cifra aes128gcm e assina VAPID; header nao e escrito a mao | VAPID/criptografia Web Push | Push entregue em navegador real; payload corretamente cifrado |
| FUNC-01 | NÃO VERIFICADO NO RUNTIME | C/contact-detail/behavioral-tab/PersonalitySubTab:32–51 permite edição manual | Produtores e dados legados | Separar perfil manual de inferência automática |
| FUNC-02 | NÃO VERIFICADO NO RUNTIME | C/contact-detail/ContactBehavioralTab:78–79 consulta histórico EQ; A:237 | Produtores/dados/contratos de cada recurso | Ausência de dado não vira métrica fabricada |
| FUNC-03 | RESOLVIDO NO CODIGO | H/useDiscProfileConfig.ts consulta disc_profile_config (seed em M/20260511185757); C/analytics/DiscDashboardWidget.tsx abre guia tatico (motor, pressao, abertura, fechamento, palavras a evitar) por perfil | Consumidor configurável | Alterar configuração modifica análise real |
| FUNC-04 | NÃO VERIFICADO NO RUNTIME | A:239 documenta recursos; sem prova end-to-end | Montagem/produtores e persistência | Fluxo completo observável com dados reais |
| FUNC-05 | RESOLVIDO NO CÓDIGO (verificado 05/12/2026) | C/feedback/FeatureSpotlight sem montagem; A:240 | Entrada da descoberta | Usuário consegue abrir/dispensar spotlight |
| FUNC-06 | OBSOLETO/DUPLICADO | `useSidebarState` ausente; C/layout/AppSidebar usa implementação atual | Atualizar nome/arquitetura | Sidebar mantém comportamento sem hook fantasma |
| FM-01 | OBSOLETO/DUPLICADO | H/useContacts usa external-data; proxy exige mesma origem:184–195 | Explicar modelo canônico atual | Front/Edge não consultam bases divergentes |
| FM-02; NV-01 | NÃO VERIFICADO NO RUNTIME | F/external-data:20–74 whitelist; M/20261008120000 restaura várias RPCs | Contratos/EXECUTE reais de todas | Chamada autenticada de cada RPC sem cruzar proprietário |
| FM-03 | RESOLVIDO NO CODIGO | H/useCompanies.ts:79 status default passa de null para ativo, igual ao DEFAULT da coluna (M/20260110000001:33); contrato do AdminFieldMapping respeitado | Atualizar defaults | Novo registro segue contrato canônico documentado |
| HO-03 | DECISÃO DE PRODUTO/INTEGRAÇÃO ADIADA | HANDOFF:10,127 promete VoIP/scraping; chaves externas adiadas | Delimitar capacidades, sem novos pedidos | Recursos indisponíveis rotulados, não vendidos como operacionais |
| CL-03 | RESOLVIDO NO CODIGO | CHANGELOG.md:6 secao [Unreleased] ativa; VersionBadge montado em AppSidebar.tsx:321 | Unificar versão/release | Badge/build/changelog concordam |
| CL-04 | NÃO VERIFICADO NO RUNTIME | F/smart-notify:11 exige cron; promessa A:283 | Agenda e transporte do digest/reminders | Lembrete/digest chega no horário correto |
| ARQ-01 | OBSOLETO/DUPLICADO | H/useInteractions.ts:115–148 chama disc-analyzer/NLP, não trio documentado | Atualizar pipeline; IA adiada | Diagrama corresponde às chamadas atuais |
| ARQ-02 | RESOLVIDO NO CODIGO | Leaflet 1.9.4 / react-leaflet 4.2.1 / leaflet.markercluster instalados e usados em CompaniesInlineMap.tsx e pages/mapa/MapMarkerCluster.tsx | Corrigir biblioteca/estado sidebar | Versões/uso Zustand verificados, sem confundir wrappers |
| AUDC-01 | RESOLVIDO NO CODIGO | M/20261205160000 (RPC agora roda como authenticated com request.jwt.claims e barra user_roles); auth.ts withAuthCaller; ask-crm/index.ts:52-54 e 197-199 repassam _user_id/_user_email | Parser/allowlist estrutural e execução user-scoped | Consulta fora do escopo rejeitada; SELECT não autoriza funções arbitrárias |
| AUDC-02 | RESOLVIDO NO CODIGO | tsconfig.app.json:19-21 ja tem strict, noImplicitAny e strictNullChecks = true; npx tsc --noEmit -p tsconfig.app.json -> rc=0 | Habilitação incremental | Erros de null/any não passam despercebidos |
| AUDC-03 | RESOLVIDO NO CODIGO | ci.yml roda deno test em 7 blocos (linhas 62-86); regressao Deno QUEBRA check | Executá-los no CI | Regressão Deno faz check falhar |
| AUDC-04 | NÃO VERIFICADO NO RUNTIME | Workflows de gates/restauração existem; deploy Edge não comprovado | Staging/aprovação/publicação | Revisão bloqueia deploy inválido e registra versão aplicada |
| AUDC-06 | RESOLVIDO NO CODIGO | PublicForm.tsx:73,80-84 campo-isca invisivel envia _hp; form-submit-handler/index.ts:29-36 descarta silenciosamente quando preenchido, somado ao rate-limit 5/min por IP | Controle antiabuso real | Bot/replay recusados sem quebrar formulário público |
| AUDC-07 | NÃO VERIFICADO NO RUNTIME | Proxy reduziu service role em leituras/RPC; mutações/jobs ainda utilizam | Autorizações específicas por função | JWT comum não inicia operação global nem grava dado alheio |
| AUDC-08 | RESOLVIDO NO CODIGO | script-src sem unsafe-inline com hash sha256 do JSON-LD em index.html, vite.config.ts e vercel.json; hash conferido no dist/index.html apos build | Política efetiva estrita/nonce | Script inline não autorizado bloqueado |
| AUDC-09 | OBSOLETO/DUPLICADO | Error reporter próprio autenticado, ver MEM-F34; nenhuma dependência Sentry/Bugsnag | Validar retenção/alerta, não exigir marca | Erro real rastreável no painel com notificação necessária |
| AUDC-10 | RESOLVIDO NO CODIGO | useAuth.tsx:337-343 value em useMemo por dependencia real; typecheck rc=0; providers.test 15/15 | Memoizar valor | Render não relacionado não altera identidade do contexto |
| AUDC-11 | RESOLVIDO NO CODIGO | FALSO POSITIVO: vite.config.ts:89 ja tem sourcemap: false e dist/assets nao tem nenhum .map | Mapas privados/observabilidade | Stack produção resolve sem publicar código sensível |
| AUDC-12 | OBSOLETO/DUPLICADO | 456 migrations; política forward-only | Não squash destrutivo; baseline futura opcional | Recriação limpa sem alterar ledger publicado |
| AUDC-13 | AINDA REPRODUZÍVEL | ci.yml:10 job build-and-test sequencial | Paralelização do job principal | Gates independentes em paralelo sem perder dependências |
| AR-01 | NÃO VERIFICADO NO RUNTIME | vitest.config.ts sem thresholds; percentual antigo não reexecutado | Medir cobertura core e definir gate | Relatório atual comprova meta, não só contagem de testes |
| AR-02 | RESOLVIDO NO CODIGO | .lovable/memory/index.md; src/pages/BIAvancado.tsx agora le a ordem/visibilidade salvas em dashboard_layouts; C/bi/BiLayoutEditor + H/useDashboardLayout salvam na conta; M/20261205170000 adiciona RLS e policy por usuario (aguardando aprovacao) | Editor drag-and-drop prometido | Layout customizado salva e restaura |
| CT-02 | AINDA REPRODUZÍVEL | lighthouserc.json:13–19 usa warn; main desprotegida | Gate conforme CONTRIBUTING | Abaixo do orçamento falha check requerido |
| TMP-01 | OBSOLETO/DUPLICADO | Script diagnóstico raiz sem integração; leak já coberto A1/HER-01 | Arquivar/remover sem executar | Build/CI não dependem de script ad-hoc |
| GR-01 | AINDA REPRODUZÍVEL | Grafo existe; package.json:12 tem graphify:update, sem workflow automático | Atualização reproduzível e vínculo SHA | Grafo/index identificam revisão corrente |
| X-01 | NÃO VERIFICADO NO RUNTIME | M/20260924213115*:39–42 agenda Rodízio; não prova outras agendas prometidas | Inventário cron.job e resultados reais | Cada agenda necessária apresenta execução recente/idempotente |
| X-02 | RESOLVIDO NO CODIGO | requireCronSecretOrAuth aceita cron secret (agenda) ou JWT (botao manual) sem abrir job global para anonimo | Autorização manual por job/owner | Usuário permitido executa; usuário comum não dispara job global |
| NV-02 | NÃO VERIFICADO NO RUNTIME | Pipeline email documentado, sem prova externa nesta unidade | Pub/Sub/webhook/transporte efetivo | Mensagem real correlacionada ponta a ponta |
| NV-04 | NÃO VERIFICADO NO RUNTIME | A:404 menciona mobile audit sem artefato disponível | Evidência de dispositivos | Fluxos prioritários testados com viewport/touch reais |
| NV-08 | NÃO VERIFICADO NO RUNTIME | Consultas comportamentais existem; não houve SQL | Dados legados/sem produtor atual | Inventário por tabela com origem/data, sem confundir vazio com ausência |

**Pendências externas deliberadas:** LOVABLE_API_KEY, Evolution/WhatsApp, Bitrix, ElevenLabs, Firecrawl e Twilio permanecem sem validação e sem pedido de segredo. Isso não dispensa corrigir controle de autorização antes de futura ativação.


---
