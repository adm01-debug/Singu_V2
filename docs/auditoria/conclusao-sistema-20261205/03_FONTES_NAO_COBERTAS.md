# Fontes que nenhuma auditoria anterior tinha lido

base `main` 7e3ca88d · banco de produção `pgxfvjmuubtbowutlide` (só leitura) · 2026-12-05.

A conferência de cobertura mostrou que estas fontes nunca tinham sido comparadas com o código: os 99 arquivos de `.lovable/` (plano e memórias do Lovable, que descrevem o que a IA disse ter implementado), 15 documentos de `docs/` sem nenhuma citação no RELATORIO, e os READMEs de `scripts/`, `e2e/` e `inventario/`. Cada grupo foi lido por um agente que extraiu todo item prometido e conferiu no código e no banco de produção. Os achados novos de gravidade crítica ou alta foram contestados por 2 revisores; os refutados foram descartados.

## Cobertura por grupo

| grupo | arquivos lidos | itens extraídos | OK | pendências |
|---|---|---|---|---|
| lovable-plano-arquitetura | 35 | 100 | 64 | 31 |
| lovable-features-1 | 75 | 152 | 104 | 41 |
| lovable-features-2 | 42 | 196 | 165 | 26 |
| lovable-features-3 | 41 | 181 | 104 | 18 |
| lovable-features-5 | 46 | 82 | 57 | 22 |
| lovable-features-4 | 63 | 138 | 98 | 29 |

Refutados na contestação e descartados: 0.

## Pendências (167)

### (já no RELATORIO) · [critico] Campanha de e-mail: 'Materializar & Enviar' não envia; status sending→sent e métricas de abertura/clique/bounce sem escritor
- **Fonte:** .lovable/memory/features/email-campaigns-detail-send.md:7-13 · grupo lovable-features-2
- **Módulo/camada:** E-mail/Campanhas · front-hook
- **Situação:** parcial
- **Evidência:** src/hooks/useEmailCampaigns.ts (sendCampaign, ~l.90-150) só insere campaign_recipients status 'pending' e atualiza total_recipients; não seta sending/sent (comentário explícito) e o toast avisa que nenhum envio foi confirmado. CampaignDetailDrawer.tsx:64-76 mantém o botão 'Materializar & Enviar' (campanha segue draft). Nenhuma edge escreve email_campaigns/campaign_recipients (total_opened/total_clicked/total_bounced sem escritor). Prod: email_campaigns=0, campaign_recipients=0. Drawer, 4 métricas, lista de 500 (useCampaignRecipients.ts:30) e integração em Campanhas.tsx:35,239 existem.
- **O que falta:** Worker de envio (Resend), tracking de abertura/clique/bounce e marcar sent só com confirmação; ou trocar o rótulo do botão para 'Preparar destinatários'.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-032
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-002 · [alto] execute_readonly_query: o bloqueio de schemas do sistema no banco nunca dispara (a regex minúscula roda sobre o texto em maiúsculas) e não há a guarda has_role('admin') prometida
- **Fonte:** .lovable/memory/architecture/security/linter-baseline.md:15; .lovable/memory/index.md:8 · grupo lovable-plano-arquitetura
- **Módulo/camada:** IA/Comportamental · banco-função
- **Situação:** implementado_com_falha
- **Evidência:** pg_get_functiondef em produção: upper_query := upper(trim(query_text)); ... IF upper_query ~ '(auth\.|pg_|information_schema|supabase_)'. O operador ~ diferencia maiúsculas de minúsculas e o texto já está em maiúsculas, então a checagem nunca casa. A função é SECURITY DEFINER, sem has_role (a memória diz que a Rodada 39 a converteu para INVOKER com guarda admin). Quem protege é só a regex /i da edge (supabase/functions/ask-crm/index.ts:141). ask-crm/index.ts:175-181 executa o SQL gerado pela LLM com SERVICE_ROLE e filtra usuário só por regex (:149-158), o que viola a regra 'Nunca raw SQL via RPC' do index.md:8.
- **O que falta:** Corrigir a comparação (~* ou upper nos padrões) como defesa em profundidade, e resolver a causa: executar com o JWT do usuário e RLS, usando allowlist de tabelas.
- **Relatório de hoje:** NOVO (bug de caixa e guarda inexistente); bypass de tenant via OR/UNION JÁ NO RELATÓRIO BANC-028 / IA_I-023 / SEGU-186
- **Verificação:** contestação pendente

### (já no RELATORIO) · [alto] Baseline do linter '0 CRITICAL/HIGH, 12 WARN (piso)' é falsa: produção tem 1 ERROR e 50 WARN, e o ratchet não roda no CI
- **Fonte:** .lovable/memory/architecture/security/linter-baseline.md:6-9,57-59; .lovable/plan.md:18 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Admin/Segurança/LGPD · CI
- **Situação:** implementado_com_falha
- **Evidência:** get_advisors(security) em 2026-12-05: 1 ERROR rls_disabled_in_public (public.zz_rt_pol), 2 WARN extension_in_public (pg_net, plpgsql_check), 12 WARN anon_security_definer_function_executable e 36 WARN authenticated_security_definer_function_executable, além de 8 INFO rls_enabled_no_policy. scripts/check-backend-linter-baseline.mjs:22 tem BASELINE = 12, mas grep em .github/workflows não acha o script em nenhum workflow.
- **O que falta:** Ligar o script com --strict no CI e alinhar o baseline ao número real. Reescrever linter-baseline.md com os 50 WARN classificados.
- **Relatório de hoje:** JÁ NO RELATÓRIO SEGU-148 / SEGU-149
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] RLS em 100% das tabelas públicas é falso: zz_rt_pol sem RLS, e o gate do CI exclui zz_%
- **Fonte:** .lovable/plan.md:19; .lovable/memory/index.md:7 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Admin/Segurança/LGPD · RLS
- **Situação:** implementado_com_falha
- **Evidência:** pg_class: única tabela public sem RLS = zz_rt_pol (18 linhas). scripts/migration/verify/rls-coverage.sql:17-20 exclui '\_%' e 'zz\_%', por isso o CI (run 47515528320) imprime 'RLS coverage 100%'.
- **O que falta:** Ativar RLS em zz_rt_pol ou dropar a tabela. Tirar a exclusão zz_% do gate, ou limpar as sondas ao fim do teste.
- **Relatório de hoje:** JÁ NO RELATÓRIO SEGU-119 / SEGU-041 / SEGU-034
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-005 · [alto] mcp-server autentica por config->>token, mas o trigger de criptografia troca o token por "***": token real nunca casa e o literal "***" passa a autenticar
- **Fonte:** .lovable/memory/features/connections-module.md:16 · grupo lovable-features-1
- **Módulo/camada:** Integrações · edge
- **Situação:** implementado_com_falha
- **Evidência:** supabase/functions/mcp-server/index.ts:152-157 faz .filter('config->>token','eq',token).maybeSingle(). Em prod, public.connection_configs_encrypt_trigger() (trg_connection_configs_encrypt) faz jsonb_set(NEW.config, ARRAY['token'], '"***"') para as chaves token/api_key/secret/password, e o token real só fica em encrypted_config. decrypt_connection_config não é usado por nenhuma edge (grep em supabase/functions: 0). Prod: connection_configs = 0 linhas, então hoje não há exposição.
- **O que falta:** Validar o X-MCP-Token contra o valor decifrado (ou contra um hash guardado em coluna própria) e recusar explicitamente o literal "***". Sem isso, quando A4-003 for corrigido, o token correto nunca autentica e qualquer chamador que mande X-MCP-Token: *** acessa contatos, empresas e deals do dono de uma conexão MCP ativa (se houver só uma).
- **Relatório de hoje:** NOVO (relacionado a A4-003 e SEGU-016)
- **Verificação:** contestação pendente

### (já no RELATORIO) · [alto] Módulo Conexões não consegue gravar conexão: trigger de criptografia chama pgp_sym_encrypt fora do search_path
- **Fonte:** .lovable/memory/features/connections-module.md:8 · grupo lovable-features-1
- **Módulo/camada:** Integrações · trigger
- **Situação:** implementado_com_falha
- **Evidência:** Prod: pgcrypto está no schema 'extensions'. A função connection_configs_encrypt_trigger tem SET search_path TO 'public','pg_temp' e chama pgp_sym_encrypt sem schema. connection_configs = 0 linhas e connection_test_logs = 0 linhas.
- **O que falta:** Qualificar extensions.pgp_sym_encrypt/pgp_sym_decrypt (ou incluir extensions no search_path) nas 3 funções e testar um INSERT real pela tela /admin/conexoes.
- **Relatório de hoje:** JÁ EM A4-003
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] Ferramentas do mcp-server usam colunas inexistentes de deals/companies
- **Fonte:** .lovable/memory/features/connections-module.md:16 · grupo lovable-features-1
- **Módulo/camada:** Integrações · edge
- **Situação:** implementado_com_falha
- **Evidência:** mcp-server/index.ts:66-71 seleciona id,title,value,stage em deals. Em prod, deals tem pipeline_stage, status, etc., e não tem stage/title/value. mcp_tool_calls = 0.
- **O que falta:** Corrigir list_deals e search_companies para as colunas reais.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-085 / VEND-247
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] Audit Trail do admin só enxerga as linhas do próprio admin (RLS de audit_log)
- **Fonte:** .lovable/memory/features/audit-trail-viewer.md:6-7 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · RLS
- **Situação:** implementado_com_falha
- **Evidência:** A policy SELECT de audit_log em prod é auth.uid() = user_id (3 policies). AdminAuditTrail.tsx:70-74 consulta direto pelo client do usuário. audit_log tem 404.837 linhas.
- **O que falta:** Policy de SELECT com has_role(auth.uid(),'admin') ou RPC SECURITY DEFINER para admin.
- **Relatório de hoje:** JÁ NO RELATÓRIO SEGU-074
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] conversation-analyzer em produção é versão antiga (coluna inexistente 'duration'); conversation_analyses = 0
- **Fonte:** .lovable/memory/features/conversation-intelligence.md:16 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · edge
- **Situação:** implementado_com_falha
- **Evidência:** Edge conversation-analyzer v24 deployada em 2026-12-01, anterior aos fixes #464/#506 de 12-04. Prod: conversation_analyses = 0. Também não há tela de detalhe: ConversationAnalysesTable navega para /interacoes/:id, rota inexistente.
- **O que falta:** Redeploy da edge e uma análise real gravada. Criar a rota de detalhe.
- **Relatório de hoje:** JÁ EM A5-011; JÁ NO RELATÓRIO IA_I-062 / FRON-183
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-024 · [alto] Forecasting nunca recebe negócios: deal_forecasts só é gravado pela IA, e a IA só analisa o que já está em deal_forecasts
- **Fonte:** .lovable/memory/features/forecasting-revenue-intelligence.md:17,22 · grupo lovable-features-2
- **Módulo/camada:** RevOps/Forecast/CS/ABM · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/pages/Forecasting.tsx:94 chama analyze.mutate com deals: summary.deals (que vem de useDealForecasts, src/hooks/useForecasting.ts:145 = select em deal_forecasts) e o botão fica disabled quando summary.deals.length===0. O único escritor de deal_forecasts é supabase/functions/forecast-analyzer/index.ts:182 (upsert). seed_forecast_period (prosrc em prod) só cria forecast_periods. grep em src/ e supabase/functions/ não acha nenhum código que leve deals do pipeline para deal_forecasts. Prod: deal_forecasts=0, forecast_snapshots=0, forecast_categories_history=0.
- **O que falta:** Ao criar/abrir o período, carregar os negócios abertos do pipeline (fechamento previsto dentro do período) e passá-los ao forecast-analyzer, ou criar deal_forecasts a partir dos deals no seed_forecast_period. Sem isso, KPIs, waterfall, kanban, risco, narrativa e snapshots ficam sempre zerados.
- **Relatório de hoje:** NOVO
- **Verificação:** contestação pendente

### (já no RELATORIO) · [alto] Error budget sem snapshot de 5 min: amostras são o heartbeat horário do MTTA e a edge multiplica cada uma por 5 min
- **Fonte:** .lovable/memory/features/error-budget-dashboard.md:7 · grupo lovable-features-2
- **Módulo/camada:** Infra/CI/DR · cron
- **Situação:** implementado_com_falha
- **Evidência:** cron.job não tem system-health-snapshot-5min (busca por system_health/system-health no command = vazio). system_health_snapshots: 570 linhas desde 2026-11-12, ~24/dia, sempre em HH:07 (coincide com mtta-sla-breach-auto-ack-hourly '7 * * * *'). error-budget/index.ts:11 SAMPLE_INTERVAL_MIN=5 e :139 calcula downtime = amostras*5 min, subestimando a indisponibilidade em ~12x; :57-58 preenche dia sem amostra com 100%. Texto 'atualizado a cada 5 min' em ErrorBudget.tsx:97.
- **O que falta:** Agendar system-health a cada 5 min com service role, excluir o heartbeat MTTA do cálculo e tratar dia sem amostra como desconhecido.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-151 (texto: FRON-273)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] Pipeline de e-mail monitorada está parada desde março (painel sempre 'offline')
- **Fonte:** .lovable/memory/features/email-pipeline-monitoring.md:3,9 · grupo lovable-features-2
- **Módulo/camada:** E-mail/Campanhas · banco-tabela
- **Situação:** implementado_com_falha
- **Evidência:** Prod: email_logs=182 linhas, max(created_at)=2026-03-21 09:00. Não há edge de ingestão Gmail/Pub-Sub no repo. email-pipeline-health (ACTIVE v23) devolve offline quando o último e-mail tem >24h (index.ts:119-132).
- **O que falta:** Implementar o webhook Pub/Sub → email_logs (credencial Google Workspace) ou retirar o painel.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-002
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] Pixel de intenção bloqueado por CORS (plano diz 'CORS aberto'); nenhum pixel criado e nenhum sinal recebido
- **Fonte:** .lovable/memory/features/intent-data-module.md:15,17 · grupo lovable-features-2
- **Módulo/camada:** Marketing/Automação · edge
- **Situação:** implementado_com_falha
- **Evidência:** intent-tracker/index.ts:39 usa scopedCorsHeaders (origem fixa do app) e o snippet (intent-pixel-snippet/index.ts:30) faz fetch com content-type application/json (preflight). Edges ACTIVE (tracker v26 e snippet v26 verify_jwt=false). Prod: intent_tracking_pixels=0, intent_signals=0, intent_scores=0.
- **O que falta:** Refletir no CORS o domínio cadastrado do pixel ou trocar o snippet para sendBeacon/text/plain.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-067 (500 pós-insert: MARK-068)
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-028 · [alto] lux_webhook_config: qualquer usuário logado pode cadastrar o webhook global do Lux (plano dizia 'apenas admin')
- **Fonte:** .lovable/memory/features/lux-webhook-configuration.md:6 · grupo lovable-features-3
- **Módulo/camada:** Integrações · RLS
- **Situação:** implementado_com_falha
- **Evidência:** Produção, pg_policies de lux_webhook_config: além das 4 policies de admin (has_role admin), existem 'Users can insert/view/update/delete own' com WITH CHECK auth.uid()=user_id para authenticated. lux-trigger/index.ts:116-121 lê a config com service role filtrando só entity_type e is_active, sem user_id, e manda os dados do contato/empresa para webhook_url (:124, :162). Não há UNIQUE em entity_type (pg_constraint só tem checks e pkey), então 2 linhas ativas fazem o maybeSingle falhar e o código cai em silêncio no env N8N_LUX_WEBHOOK_URL.
- **O que falta:** Remover as policies 'own' de lux_webhook_config, deixando só admin. Criar índice único parcial (entity_type) WHERE is_active. Tratar o erro do maybeSingle em vez de cair no fallback em silêncio.
- **Relatório de hoje:** NOVO
- **Verificação:** contestação pendente

### FNC-029 · [alto] Página pública /lm/:slug não abre para visitante anônimo (RLS de lead_magnets só para authenticated)
- **Fonte:** .lovable/memory/features/marketing-automation-suite.md:10 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · RLS
- **Situação:** implementado_com_falha
- **Evidência:** pg_policy de public.lead_magnets: lm_owner_all {authenticated} e lm_public_read {authenticated}. Não há policy para anon. A migration 20261006120000_least_privilege_canonical.sql:74 dá GRANT SELECT de colunas a anon, mas o RLS bloqueia as linhas. PublicLeadMagnet.tsx:31 faz supabase.from('lead_magnets').select(...).eq('slug').eq('is_published',true) como anon, então o visitante sem login vê 'não encontrado'. Para comparar, forms tem a policy 'Anon can view published forms' {anon,authenticated}.
- **O que falta:** Criar a policy SELECT para anon em lead_magnets USING (is_published = true), igual à de forms, e testar /lm/:slug em aba anônima.
- **Relatório de hoje:** NOVO
- **Verificação:** contestação pendente

### (já no RELATORIO) · [alto] Lead Scoring server-side nunca pontuou nenhum contato: fila sem worker e cron sem efeito
- **Fonte:** .lovable/memory/features/lead-scoring-server-side.md:13-19 · grupo lovable-features-3
- **Módulo/camada:** IA/Comportamental · cron
- **Situação:** implementado_com_falha
- **Evidência:** Produção: lead_scores=0, lead_score_history=0, lead_score_rules=0, lead_score_thresholds=0, lead_score_recompute_queue=0, com 4755 contacts. cron singu-edge-lead-score-cron ('20 5 * * *') roda (8 execuções, último 200 em 05/12), mas lead-score-cron/index.ts:20-28 só enfileira interactions dos últimos 60 dias, e max(interactions.created_at)=2026-04-12, então enfileira 0. Nenhum cron chama lead-scorer {batch:true}. lead-scorer/index.ts:170 usa só withAuth (JWT de usuário) e processa só a fila do próprio user_id (:216), então nem dá para agendar o batch via service role, ao contrário do plano ('Service role + JWT'). Regras e limiares nunca foram semeados: ensureDefaults só roda quando um usuário chama a função.
- **O que falta:** Aceitar service role no lead-scorer (withAuthOrServiceRole) com batch de todos os usuários. Agendar o worker da fila. Fazer o seed inicial de rules/thresholds e um backfill que não dependa da janela de 60 dias.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-038 (também BANC-132; o detalhe 'lead-scorer só aceita JWT, não dá para agendar' é NOVO)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] Servidor MCP v1.2.0: 5 das tools novas consultam colunas inexistentes (deals.title/value/stage, companies.name/intent_score)
- **Fonte:** .lovable/memory/features/ux-rodada-m-federacao-dx.md:21-24 · grupo lovable-features-5
- **Módulo/camada:** Integrações · edge
- **Situação:** implementado_com_falha
- **Evidência:** supabase/functions/mcp-server/index.ts:59-68 (companies 'id,name,cnpj,industry'; deals 'id,title,value,stage'), :88-89 update({stage}), :114-118 companies 'name,intent_score', :123 deals 'stage,value'. Prod (information_schema): deals = titulo,valor,pipeline_stage,...; companies sem name/intent_score (tem razao_social,nome_fantasia,industry). mcp_tool_calls = 0 linhas; edge mcp-server v26 ACTIVE verify_jwt=false.
- **O que falta:** Reescrever list_deals/update_deal_stage/get_pipeline_summary para titulo/valor/pipeline_stage e search_companies/search_companies_by_intent para nome_crm/razao_social + intent_scores; testar com token MCP real.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-085 (também VEND-247, VEND-238, VEND-013; A2 tabela de contratos)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] Undo de exclusão de contato/empresa reinsere só a linha principal após DELETE físico com cascata
- **Fonte:** .lovable/memory/features/ux-rodada-g-observabilidade.md:9-12 · grupo lovable-features-5
- **Módulo/camada:** Contatos · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/pages/Contatos.tsx:252-263 e src/pages/Empresas.tsx:189-199 usam destructive+useRestoreEntity; o relatório confirmou external-data/mutations.ts:161 com delete físico e 145 FKs ON DELETE CASCADE em contacts — o Desfazer não restaura dependentes.
- **O que falta:** Exclusão lógica (deleted_at) e Desfazer limpando o campo, ou remover o Desfazer e avisar que é definitivo.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-098
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [alto] SMS: envio depende do gateway de conectores Lovable (desativado); nenhuma mensagem pode sair
- **Fonte:** .lovable/memory/features/sms-marketing-module.md:9,12 · grupo lovable-features-4
- **Módulo/camada:** E-mail/Campanhas · edge
- **Situação:** bloqueado_dono
- **Evidência:** send-sms-campaign/index.ts:7 TWILIO_GATEWAY=connector-gateway.lovable.dev; :158-175 exige LOVABLE_API_KEY+TWILIO_API_KEY e a própria mensagem diz que o gateway não é mais usado. sms_campaigns=0, sms_campaign_recipients=0.
- **O que falta:** Migrar para API Twilio direta (ou outro provedor); depende de credencial/contrato do dono.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-037 / EDGE-016
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-001 · [medio] Drift de schema: RPCs públicas de Deal Room/Forms/Lead Magnet estão SECURITY DEFINER com search_path vazio em produção, mas o repositório as define como INVOKER
- **Fonte:** .lovable/memory/architecture/security/linter-baseline.md:11,13 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Marketing/Automação · banco-função
- **Situação:** implementado_com_falha
- **Evidência:** A última definição no Git é SECURITY INVOKER com SET search_path TO 'public','pg_temp': supabase·migrations·20260723132318_35e7a45e-...sql:60-65,134,158 (get_deal_room_by_token, record_buyer_view, get_buyer_document_path) e 20260723123740_483c5d83-...sql (increment_form_view, increment_magnet_view). As duas estão no ledger supabase_migrations.schema_migrations. Em produção, pg_proc mostra prosecdef=true e proconfig search_path="", com EXECUTE para anon e authenticated, nas 5 funções. Nenhuma migration do repo produz search_path vazio nessas funções: grep nas migrations posteriores só acha a lista de GRANT em 20261006120000_least_privilege_canonical.sql:113-126. A mudança foi feita fora do Git.
- **O que falta:** Decidir o contrato (INVOKER com RLS por share_token, como diz a memória, ou DEFINER) e registrar em migration a definição que vale em produção. Hoje um replay do Git em banco vazio produz funções diferentes das de produção.
- **Relatório de hoje:** NOVO (A4-028 lista as 12 SECDEF anon como intencionais, sem notar o drift)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Conversões DEFINER→INVOKER das Rodadas 34–41 (cerca de 25 funções) não valem em produção: foram revertidas
- **Fonte:** .lovable/memory/architecture/security/linter-baseline.md:11-27; .lovable/memory/index.md:15-16,43-44 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Admin/Segurança/LGPD · banco-função
- **Situação:** iniciado_e_parado
- **Evidência:** pg_proc em produção mostra prosecdef=true em get_score_explicability, cs_renewal_pipeline, get_marketing_funnel_stats, seed_lead_score_defaults, seed_conversation_topics, seed_forecast_period, compute_revops_kpis, compute_account_health, evaluate_mql, dismiss_revops_alert, compute_attribution, enroll_contact_in_workflow, get_connection_metrics, increment_webhook_quota, move_deal_atomic, publish_mtta_sla_breach_alert, reset_daily_lead_counts, cleanup_behavioral_regen_queue, execute_readonly_query, increment_form_view, increment_magnet_view, get_deal_room_by_token, record_buyer_view e get_buyer_document_path. As migrations de conversão (20260723120839..20260723132318) estão no ledger, mas 20261006130000_frontend_rpcs_authenticated.sql:1-16 voltou várias para DEFINER de propósito, com checagem de auth.uid(). Só as 4 search_*_unaccent/semantic da Rodada 33 seguem INVOKER (confirmado).
- **O que falta:** Atualizar linter-baseline.md e index.md para o estado real, ou retomar a conversão para INVOKER das 36 DEFINER executáveis por authenticated.
- **Relatório de hoje:** JÁ NO RELATÓRIO SEGU-146 (a evidência de SEGU-146 diz que nenhuma migration converte; na verdade converteram em 2026-07-23 e foram revertidas em 2026-10-06)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Rotação de segredos: tela é só um diário manual, nunca usado (0 registros)
- **Fonte:** .lovable/memory/architecture/security/secret-rotation.md:7-12 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** parcial
- **Evidência:** A rota existe (src/app/AppRoutes.tsx:206), assim como a página src/pages/AdminSecretsManagement.tsx e o hook src/hooks/useSecretRotation.ts:21, este com KNOWN_SECRETS fixo de 7 itens. Produção: secret_rotation_log com 0 linhas. A rotação de fato continua manual, e o doc ainda aponta para 'Lovable Cloud → Secrets'.
- **O que falta:** Integrar com a Management API ou Vault, ou renomear a tela para diário e corrigir os docs.
- **Relatório de hoje:** JÁ NO RELATÓRIO SEGU-003 / SEGU-004
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] system-health deveria ser público sem JWT, mas está publicado com verify_jwt=true e /status falha para visitante anônimo
- **Fonte:** .lovable/memory/technical/system-health-monitoring.md:6,11 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · edge
- **Situação:** implementado_com_falha
- **Evidência:** list_edge_functions: system-health v23 verify_jwt=true. supabase/config.toml não tem [functions.system-health]. O front usa a chave sb_publishable_ (.env.example:15), que não é JWT. O handler é público no código (system-health/index.ts:139-142), e StatusPage.tsx:49 faz invoke('system-health'). Os demais pontos do doc estão OK: 5 componentes, status not_configured, 503 quando não healthy (:191), widget só para admin com refetch de 60 s (SystemHealthWidget.tsx:61-73) e rota /status (AppRoutes.tsx:80).
- **O que falta:** Adicionar verify_jwt=false para system-health no config.toml, republicar e testar /status deslogado.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-154 / SEGU-141 / FRON-004
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Alertas automáticos de error budget 50/75/100% só disparam se alguém abrir a página
- **Fonte:** .lovable/memory/index.md:39 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · cron
- **Situação:** parcial
- **Evidência:** error-budget/index.ts:34-36 define error_budget_50/75/100 e faz o insert em system_alerts. cron.job não tem nenhum job com error-budget ou error_budget. public.system_alerts tem 0 linhas.
- **O que falta:** Agendar a edge error-budget em pg_cron com credencial de serviço.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-167 / INFR-152
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] SLO 99,5% 'monitorado' depende de snapshots sem medição contínua garantida
- **Fonte:** .lovable/plan.md:20; .lovable/memory/index.md:39 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · cron
- **Situação:** parcial
- **Evidência:** A rota /admin/error-budget existe e system_health_snapshots tem 563 healthy e 7 unhealthy (2026-11-12 a 2026-12-05). Não há cron com 'system-health' em cron.job; os snapshots vêm só das invocações da edge (system-health/index.ts:178-186).
- **O que falta:** Medição agendada (cron de 5 min) independente de alguém abrir a tela.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-151 / INFR-286
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Detector diário de anomalias de Conexões sem agendamento
- **Fonte:** .lovable/memory/index.md:30 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Integrações · cron
- **Situação:** parcial
- **Evidência:** A edge connection-anomaly-detector está ACTIVE (v23) e é chamada só por src/hooks/useConnectionAnomalies.ts. cron.job não tem job com 'anomaly'. connection_anomalies tem 0 linhas.
- **O que falta:** Agendar o detector diário com credencial de cron.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-009 / IA_I-066
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Self-healing por schema drift sem produtor (0 alertas)
- **Fonte:** .lovable/memory/index.md:30 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Integrações · banco-tabela
- **Situação:** parcial
- **Evidência:** schema_drift_alerts tem 0 linhas e cron.job não tem nenhum job com 'drift'. A tela e o banner existem (SchemaDriftBanner.tsx, rota em AppRoutes.tsx).
- **O que falta:** Criar o detector agendado que grava schema_drift_alerts e fechar o ciclo com ai-suggest-mapping.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-105 / BANC-020 / INFR-159
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Módulo Conexões (/admin/conexoes, Rodadas K/L/M) integrado na UI, mas sem uso em produção e com falhas conhecidas
- **Fonte:** .lovable/memory/index.md:31-34 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Integrações · banco-tabela
- **Situação:** parcial
- **Evidência:** Os componentes estão ligados: ConnectionCard.tsx usa ConnectionMetricsSparkline e SchemaDiscoveryCard, IncomingWebhookCard.tsx usa WebhookQuotaBar e WebhookSnippetsSheet, e AdminConexoes.tsx:150 usa AnomaliesWidget. incoming-webhook tem HMAC, nonce, dry_run e admin_replay (index.ts:58-121). A DLQ tem cron singu-edge-process-webhook-dlq. mcp-server declara versão 1.2.0 (index.ts:192). Produção: connection_configs, incoming_webhooks, incoming_webhook_logs, incoming_webhook_dlq, incoming_webhook_nonces, connection_quotas e connection_test_logs estão todas com 0 linhas.
- **O que falta:** Corrigir a criptografia de connection_configs (A4-003), tornar HMAC obrigatório e corrigir as colunas das tools do MCP, antes de considerar o módulo pronto.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-150 / EDGE-041 / EDGE-085; JÁ EM A4-003
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Registry de atalhos e cheatsheet anunciam atalhos sem ouvinte
- **Fonte:** .lovable/memory/index.md:35; .lovable/memory/standards/accessibility-wcag-aa.md:16 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · UI
- **Situação:** implementado_com_falha
- **Evidência:** KeyboardShortcutsCheatsheet está montado em AppLayout.tsx, e useKeyboardShortcutsEnhanced é usado em AppLayout, Contatos e Empresas. O relatório registra 11 eventos sem ouvinte e 12 'action: () => {}' no hook (não recontei).
- **O que falta:** Implementar ou remover os atalhos órfãos e gerar o cheatsheet a partir do registry.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-023 / FRON-024
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Observabilidade externa da Rodada 26 (Prometheus/Alertmanager/PagerDuty/Slack) não está em runtime
- **Fonte:** .lovable/memory/index.md:18 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** parcial
- **Evidência:** Existe .github/workflows/monitoring-lint.yml. O relatório registra o Alertmanager com REPLACE_ME e nenhuma stack em runtime. Não reverifiquei o runtime.
- **O que falta:** Subir a stack ou declarar a rodada como só documental.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-077 / INFR-076 / INFR-078
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Guards de banco das Rodadas 13–25 (full-audit.sh, ~63 guards) nunca executados periodicamente
- **Fonte:** .lovable/memory/index.md:20-29 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** iniciado_e_parado
- **Evidência:** Nenhum workflow agendado roda full-audit.sh (ls .github/workflows: só invalid-indexes-guard e rls-coverage de scripts/migration/verify entram no ci.yml:111-199).
- **O que falta:** Agendar o full-audit ou marcar os guards como manuais.
- **Relatório de hoje:** JÁ NO RELATÓRIO BANC-019 / INFR-160 / BANC-158
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-006 · [medio] Testar conexão já salva envia a config mascarada ("***") ao connection-tester
- **Fonte:** .lovable/memory/features/connections-module.md:14 · grupo lovable-features-1
- **Módulo/camada:** Integrações · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/components/admin/conexoes/ConnectionCard.tsx:60-63 chama test.mutate({ config: connection.config }), e useConnections.ts:51 lê a coluna config, que o trigger mascara. connection-tester não decifra encrypted_config (decrypt_connection_config sem uso em edges). Editar e salvar a conexão também regrava "***" como segredo.
- **O que falta:** connection-tester carregar e decifrar encrypted_config pelo connection_id quando o front não mandar segredo novo; o formulário de edição não pode reenviar "***" como valor.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Webhooks entrantes nunca configurados; alvo 'Nota' aponta para tabela inexistente
- **Fonte:** .lovable/memory/features/connections-module.md:10 · grupo lovable-features-1
- **Módulo/camada:** Integrações · edge
- **Situação:** parcial
- **Evidência:** Prod: incoming_webhooks = 0, incoming_webhook_logs = 0. incoming-webhook está deployado (v29, verify_jwt=false) e exige HMAC (index.ts:181). O alvo 'notes' não existe em public.
- **O que falta:** Remover o alvo 'notes' e fazer um teste ponta a ponta com um webhook real.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-129 / BANC-097 / EDGE-041
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Card 'Integrações' do hub admin mostra o status do banco com texto fixo
- **Fonte:** .lovable/memory/features/admin-dashboard-hub.md:7 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** implementado_com_falha
- **Evidência:** src/pages/AdminDashboard.tsx:192-197: status={dbStatus}, detail='WhatsApp, Email, Voice AI'. Nenhum check de integração.
- **O que falta:** Ligar o card a checks reais das integrações, ou removê-lo.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-201
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] AdminLayout/AdminSidebar só em 5 páginas admin; hub /admin sem link no menu principal
- **Fonte:** .lovable/memory/features/admin-dashboard-hub.md:11-12 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** parcial
- **Evidência:** AdminLayout só é usado por AdminDashboard, AdminConexoes, AdminConexoesLogs, AdminAuditTrail e DocsPage. Há cerca de 30 rotas /admin/* em AppRoutes.tsx:138-216. O AppSidebar não tem '/admin'.
- **O que falta:** Aplicar o AdminLayout na rota-pai /admin/* e incluir o hub no AppSidebar.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-033 / FRON-032
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Card Segurança: rotação de secrets é só diário manual; sem registro, CRON_SECRET aparece sempre como pendente
- **Fonte:** .lovable/memory/features/admin-dashboard-hub.md:7-9 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · banco-tabela
- **Situação:** parcial
- **Evidência:** useSecretRotation.ts:22 tem KNOWN_SECRETS fixo (CRON_SECRET critical). Prod: secret_rotation_log = 0 linhas, então AdminDashboard.tsx:123-127 marca CRON_SECRET como crítico de forma permanente.
- **O que falta:** Rotação real (Vault/Management API) e registro das rotações já feitas.
- **Relatório de hoje:** JÁ NO RELATÓRIO SEGU-003 / SEGU-004
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-008 · [medio] ai_chat_messages sem FK para ai_chat_threads: excluir conversa deixa mensagens órfãs
- **Fonte:** .lovable/memory/features/ai-conversational-assistant.md:6 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · banco-tabela
- **Situação:** implementado_com_falha
- **Evidência:** A migration 20260416183013_d2d67858...sql:18 declara thread_id REFERENCES ai_chat_threads(id) ON DELETE CASCADE. Prod: pg_constraint não tem nenhuma FK com confrelid=ai_chat_threads nem FK em ai_chat_messages. useAiAssistant.ts:180 apaga só a thread.
- **O que falta:** Migration idempotente que adiciona a FK ON DELETE CASCADE (limpando órfãos antes) e ajuste do drift entre migrations e prod.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-009 · [medio] Assistente envia à IA as 20 PRIMEIRAS mensagens da thread, não as 20 últimas
- **Fonte:** .lovable/memory/features/ai-conversational-assistant.md:7 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · edge
- **Situação:** implementado_com_falha
- **Evidência:** supabase/functions/ai-assistant/index.ts:124-129: .order('created_at',{ascending:true}).limit(20). Depois da 20ª mensagem, a pergunta nova e o contexto recente deixam de ir para o modelo.
- **O que falta:** Ordenar desc com limit 20 e inverter no código antes de montar o prompt.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-010 · [medio] Contexto de contato/empresa do Assistente nunca é vinculado pela UI
- **Fonte:** .lovable/memory/features/ai-conversational-assistant.md:3,7 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · UI
- **Situação:** parcial
- **Evidência:** useAiAssistant.ts:102-103 aceita context, mas o único chamador é Assistente.tsx:41/74 com createThread() sem argumento. Nenhuma tela de contato/empresa abre /assistente com contexto (grep '/assistente' em src: só AppSidebar). O ramo de contexto da edge (index.ts:107-118) fica sem uso, e o embed de companies usa colunas inexistentes.
- **O que falta:** Botão 'Perguntar à IA' na ficha de contato/empresa que cria thread com context_entity_type/id, e correção das colunas de companies.
- **Relatório de hoje:** NOVO (colunas de companies JÁ EM A2-007)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Assistente IA nunca usado em produção; resposta 200 não comprovada
- **Fonte:** .lovable/memory/features/ai-conversational-assistant.md:7-9 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · edge
- **Situação:** nao_verificavel
- **Evidência:** Prod: ai_chat_threads = 0, ai_chat_messages = 0. Edge ai-assistant v24 ACTIVE. Usa DEEPSEEK_API_KEY com URL do gateway Lovable, que fetchAI reescreve para OpenRouter. O secret não é legível daqui.
- **O que falta:** Fazer uma chamada autenticada real e confirmar 200 com a mensagem persistida.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-058 / IA_I-001
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-012 · [medio] Audit Trail carrega só 400 linhas e faz busca/filtros sobre esse recorte no cliente
- **Fonte:** .lovable/memory/features/audit-trail-viewer.md:7 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** parcial
- **Evidência:** AdminAuditTrail.tsx:74 .limit(400). Busca textual (:108-121) e lista de entidades (:102-105) usam só esse recorte, e não há paginação. A busca chama e.entity_type.toLowerCase() sem guarda de null. Prod tem 68 mil linhas com entity_type nulo (199 em out/2026).
- **O que falta:** Busca e filtros server-side com paginação, lista de entidades via DISTINCT e guarda de null.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Filtro EXTERNAL_SYNC do Audit Trail retorna sempre vazio (stub)
- **Fonte:** .lovable/memory/features/audit-trail-viewer.md:7 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** implementado_com_falha
- **Evidência:** AdminAuditTrail.tsx:78-79 faz return [], e :90-93 é um bloco vazio 'For now'.
- **O que falta:** Ligar a external_data_audit_log ou remover a opção.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-283
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-014 · [medio] Heatmap global de melhor horário sempre vazio: interactions sem registros desde 12/04/2026 e quase sem inbound
- **Fonte:** .lovable/memory/features/best-time-heatmap-global.md:6 · grupo lovable-features-1
- **Módulo/camada:** Interações/WhatsApp · banco-tabela
- **Situação:** implementado_com_falha
- **Evidência:** useBestTimeHeatmap.ts:65-79 lê interactions de 90 dias com initiated_by 'us'/'them'. Prod: max(interactions.created_at) = 2026-04-12, 0 linhas nos últimos 90 e 180 dias, e initiated_by = 'us' 10.457 contra 'them' 4. O card (IntelligenceTab.tsx:113) só mostra empty state.
- **O que falta:** Restabelecer a ingestão de interactions (WhatsApp/e-mail) gravando o inbound com initiated_by='them'. Sem isso o card não tem utilidade.
- **Relatório de hoje:** NOVO (ingestão parada citada em A3 tabela: evolution-webhook/bitrix24-webhook 'interactions sem registro desde 12/04')
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-015 · [medio] Matriz canal x estágio sempre vazia (sem interactions em 180d; deals = 3)
- **Fonte:** .lovable/memory/features/channel-performance-matrix.md:6 · grupo lovable-features-1
- **Módulo/camada:** Pipeline/Deals · banco-tabela
- **Situação:** implementado_com_falha
- **Evidência:** useChannelPerformanceMatrix.ts:76-90 lê interactions de 180d e deals via external-data. Prod: 0 interactions em 180d, deals = 3. O card (IntelligenceTab.tsx:127) cai no empty state (<30 interações).
- **O que falta:** Depende da retomada da ingestão de interactions e de deals reais.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Detecção de churn local nunca executada (churn_risk_scores = 0) e não alimenta o CS
- **Fonte:** .lovable/memory/features/churn-risk-detection.md:6-13 · grupo lovable-features-1
- **Módulo/camada:** RevOps/Forecast/CS/ABM · banco-tabela
- **Situação:** parcial
- **Evidência:** Prod: churn_risk_scores = 0 linhas. detect-churn-risk v22 ACTIVE, só sob demanda (useChurnRisk.ts:122), sem cron. O insert é bestEffortWrite (falha silenciosa, index.ts:161-162). CustomerSuccess.tsx não consome churn.
- **O que falta:** Agendar ou disparar a análise, checar erro de insert e cruzar com cs_accounts.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-208 / VEND-143 / IA_I-077
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-016 · [medio] useContactIntelligence espera campos que a RPC não devolve; widget fica vazio e quebraria com DISC
- **Fonte:** .lovable/memory/features/contact-intelligence-hooks.md:10 · grupo lovable-features-1
- **Módulo/camada:** Contatos · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** A RPC get_contact_intelligence em prod devolve {disc_profile(objeto), eq_profile, cognitive_biases, metaprograms, emotional_state, hidden_objections, active_insights, values, decision_criteria}. O hook useContactIntelligence.ts:4-22 e o ContactIntelligenceWidget.tsx:31-59 leem relationship_score, engagement_score, total_interactions, days_without_contact, sentiment e eq_level, que são sempre undefined, e renderizam {data.disc_profile} como texto (objeto: erro de React quando houver DISC). Hoje disc_analysis_history = 0.
- **O que falta:** Alinhar o contrato: mudar a RPC para devolver o 360 prometido (score, churn, canal, próxima ação) ou adaptar o widget aos campos reais.
- **Relatório de hoje:** NOVO (VEND-091 só confirma que a RPC existe)
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-017 · [medio] useBestContactTime lê day_of_week/hour_of_day/success_rate, mas a RPC devolve best_day/best_hour/positive_rate
- **Fonte:** .lovable/memory/features/contact-intelligence-hooks.md:11 · grupo lovable-features-1
- **Módulo/camada:** Contatos · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** Prod: get_best_contact_time(id) retornou {best_day:3,best_hour:12,positive_rate:0,best_day_label,best_hour_label,recommendation}. BestContactTimeWidget.tsx:34-38 e ProximaAcaoCTA.tsx:96-97,234 usam day_of_week/hour_of_day/success_rate/suggested_channel, então nada aparece. A RPC também não é 'heatmap dia/hora'.
- **O que falta:** Mapear os campos reais no hook e mostrar a recomendação.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-020 · [medio] conversation_analyses sem FK para interactions (ON DELETE CASCADE prometido)
- **Fonte:** .lovable/memory/features/conversation-intelligence.md:10 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · banco-tabela
- **Situação:** implementado_com_falha
- **Evidência:** A migration 20260417000551_4e28ff77...sql:5 declara interaction_id REFERENCES interactions(id) ON DELETE CASCADE. Prod: conversation_analyses só tem UNIQUE(user_id,interaction_id), sem nenhuma FK. O trigger de auditoria trg_conv_analyses_audit existe.
- **O que falta:** Migration idempotente que adiciona a FK com CASCADE.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-022 · [medio] Relatórios customizáveis aplicam filtros no cliente depois do limite de 1000 linhas: resultados incorretos
- **Fonte:** .lovable/memory/features/custom-reports-engine.md:6,12 · grupo lovable-features-1
- **Módulo/camada:** RevOps/Forecast/CS/ABM · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/lib/reports/reportEngine.ts:201-212: a query traz até config.limit (CustomReports.tsx:41 = 1000) e só depois applyFilters roda no cliente. Prod: contacts = 4.755, então filtros, totais e agrupamentos consideram só ~1000 linhas arbitrárias, e o CSV 'com todos' também fica truncado.
- **O que falta:** Empurrar filtros e ordenação para o PostgREST (ou RPC) e paginar o export.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Customer Success sem dados: todas as tabelas cs_* com 0 linhas
- **Fonte:** .lovable/memory/features/customer-success-suite.md:8-13 · grupo lovable-features-1
- **Módulo/camada:** RevOps/Forecast/CS/ABM · banco-tabela
- **Situação:** parcial
- **Evidência:** Prod: cs_accounts, cs_health_signals, cs_nps_responses, cs_qbrs e cs_renewals = 0. As RPCs compute_account_health/cs_renewal_pipeline existem (SECURITY DEFINER), e as páginas, abas e hooks estão ligados.
- **O que falta:** Carga inicial de contas (a partir de empresas/clientes) e uso real.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-188
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] cs-health-recalc: upsert sem account_name (NOT NULL); cron 05:40 em vez de 05:00
- **Fonte:** .lovable/memory/features/customer-success-suite.md:19-20 · grupo lovable-features-1
- **Módulo/camada:** RevOps/Forecast/CS/ABM · edge
- **Situação:** implementado_com_falha
- **Evidência:** cs-health-recalc/index.ts:103-106 faz upsert parcial em cs_accounts. Cron singu-edge-cs-health-recalc '40 5 * * *' com 7 execuções em 7d (net.http_post aceito; roda sobre tabela vazia).
- **O que falta:** Trocar por update por id e validar a geração de alerts com dados reais.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-035 / EDGE-033
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Customer Success fora da sidebar (só Ctrl+K)
- **Fonte:** .lovable/memory/features/customer-success-suite.md:28 · grupo lovable-features-1
- **Módulo/camada:** RevOps/Forecast/CS/ABM · UI
- **Situação:** parcial
- **Evidência:** AppSidebar.tsx não tem /customer-success (nem RevOps/Win-Loss). Só aparece em commandRegistry.ts:46.
- **O que falta:** Item 'Customer Success' (Heart) na seção Operacional.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-192
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-025 · [medio] Valor ganho do período (actual_won_amount) nunca é calculado: atingimento de quota e gap ficam errados
- **Fonte:** .lovable/memory/features/forecasting-revenue-intelligence.md:8,22 · grupo lovable-features-2
- **Módulo/camada:** RevOps/Forecast/CS/ABM · banco-coluna
- **Situação:** nao_iniciado
- **Evidência:** forecast_periods.actual_won_amount existe em prod, mas só é lido: src/hooks/useForecasting.ts:222-223 e src/pages/Forecasting.tsx:88-89. Nenhuma função/trigger em prod grava a coluna (pg_proc com 'actual_won_amount' só retorna compute_revops_kpis, que lê). useClosePeriod (useForecasting.ts:125-128) fecha o período sem calcular o ganho.
- **O que falta:** Somar os negócios ganhos no intervalo do período (trigger em deals ou no fechamento/snapshot) e gravar em actual_won_amount.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Forecast sem nenhum período criado em produção (tabelas vazias)
- **Fonte:** .lovable/memory/features/forecasting-revenue-intelligence.md:8-13 · grupo lovable-features-2
- **Módulo/camada:** RevOps/Forecast/CS/ABM · banco-tabela
- **Situação:** parcial
- **Evidência:** Prod (count(*)): forecast_periods=0, deal_forecasts=0, forecast_snapshots=0, forecast_categories_history=0, forecast_quota_settings=0. Tabelas, RLS (2-4 policies), UNIQUE(deal_id,period_id), UNIQUE(user_id,period_type,period_start), triggers trg_deal_forecasts_audit e trg_deal_forecasts_cat_history e RPC seed_forecast_period (EXECUTE para authenticated) existem.
- **O que falta:** Criar o primeiro período e quotas; depende do achado de alimentação de deal_forecasts.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-172
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Item 'Forecasting' (ícone LineChart) ausente da sidebar
- **Fonte:** .lovable/memory/features/forecasting-revenue-intelligence.md:29-30 · grupo lovable-features-2
- **Módulo/camada:** RevOps/Forecast/CS/ABM · UI
- **Situação:** parcial
- **Evidência:** src/components/layout/AppSidebar.tsx não tem /forecasting (abaixo de Conversation Intel, linha 74, não há nada); só src/components/command/commandRegistry.ts:42 (Ctrl+K). Rotas existem em src/app/AppRoutes.tsx:174-175.
- **O que falta:** Adicionar o item na seção Operacional/Análise da sidebar.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-189
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Alertas automáticos 50/75/100% só disparam quando um admin abre a página; system_alerts sem alerta de budget
- **Fonte:** .lovable/memory/features/error-budget-dashboard.md:9-10 · grupo lovable-features-2
- **Módulo/camada:** Infra/CI/DR · edge
- **Situação:** parcial
- **Evidência:** error-budget/index.ts:69-98 insere error_budget_50/75/100 com dedup 24h, mas só roda quando chamada por useErrorBudget (ao abrir /admin/error-budget). Prod: system_alerts=0 linhas, nenhum cron com 'budget'. Severidades warning/high/critical conferem (index.ts:33-37).
- **O que falta:** Cron chamando a edge (com service role/cron secret) e canal de notificação para os alertas.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-167 / INFR-152
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] E-mail aplicado pelo EmailFinder só é validado se virar o principal; is_verified marcado só pelo score; fluxo nunca usado
- **Fonte:** .lovable/memory/features/email-finder-apply-to-contact.md:9,16 · grupo lovable-features-2
- **Módulo/camada:** Contatos · trigger
- **Situação:** parcial
- **Evidência:** useApplyFoundEmail.ts:46-55 insere em contact_emails com is_verified = score>=70 e não enfileira validação. Em prod, contact_emails não tem trigger de validação; o enfileiramento é indireto: trg_singu_sync_contact_email atualiza contacts.email só se o e-mail virar o principal, e então trg_enqueue_contact_validation (em contacts) grava validation_queue. Prod: contact_emails com fonte='email_finder' = 0.
- **O que falta:** Enfileirar a validação explicitamente para qualquer e-mail aplicado e não marcar is_verified só pelo score.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-118
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Heatmap de atividade inbound consulta coluna 'tipo' que não existe em interactions
- **Fonte:** .lovable/memory/features/inbound-activity-heatmap.md:6 · grupo lovable-features-2
- **Módulo/camada:** Interações/WhatsApp · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/hooks/useInboundActivityHeatmap.ts:75 .select('id, tipo, created_at'); prod interactions tem type/channel, sem tipo → a query falha sempre. Card montado em src/components/dashboard/tabs/IntelligenceTab.tsx.
- **O que falta:** Trocar tipo por type/channel no select, interface e normalizeChannel.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-159 / BANC-121 / VEND-025
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Heatmap inbound sem dados possíveis: interactions parada desde 12/04/2026 e só 4 registros initiated_by='them'
- **Fonte:** .lovable/memory/features/inbound-activity-heatmap.md:6 · grupo lovable-features-2
- **Módulo/camada:** Interações/WhatsApp · banco-tabela
- **Situação:** implementado_com_falha
- **Evidência:** Prod: interactions max(created_at)=2026-04-12 15:26; 0 linhas nos últimos 90 dias; initiated_by='them' = 4 de 10.461. O card sempre cai no empty state (<10). Os produtores que gravam initiated_by='them' são evolution-webhook (messages.ts:196, events.ts:100) e bitrix24-webhook (index.ts:154).
- **O que falta:** Religar a ingestão de WhatsApp (evolution-webhook) para voltar a gerar interações inbound.
- **Relatório de hoje:** JÁ EM A3-008
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Intelligence Hub: Visão 360 e Cross-Reference usam colunas inexistentes (occurred_at, name, title/value/stage)
- **Fonte:** .lovable/memory/features/intelligence-hub.md:27,46-47 · grupo lovable-features-2
- **Módulo/camada:** IA/Comportamental · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/hooks/useEntity360.ts:104 (interactions.occurred_at), :128/:204 (companies.name), :153 (deals title/stage/value); src/hooks/useCrossReference.ts:41-43,92; seletor em Entity360Tab.tsx:93-98 e CrossRefTab.tsx:84-89. Prod usa created_at/data_interacao, nome_crm, titulo/valor/pipeline_stage.
- **O que falta:** Mapear para as colunas reais e tratar o error das queries.
- **Relatório de hoje:** JÁ EM A2-008 (occurred_at do CrossRef: JÁ NO RELATÓRIO VEND-025/BANC-121)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] intent-tracker forjável (só pixel_key público, Origin opcional)
- **Fonte:** .lovable/memory/features/intent-data-module.md:15 · grupo lovable-features-2
- **Módulo/camada:** Marketing/Automação · edge
- **Situação:** implementado_com_falha
- **Evidência:** intent-tracker/index.ts:82-93: checagem de origem só bloqueia se houver Origin/Referer; pixel_key vai no HTML público.
- **O que falta:** Allowlist de domínio obrigatória e assinatura/limite por pixel.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-066 / SEGU-129
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Score de intenção só é recalculado por botão (intent-aggregator sem cron)
- **Fonte:** .lovable/memory/features/intent-data-module.md:16 · grupo lovable-features-2
- **Módulo/camada:** Marketing/Automação · cron
- **Situação:** parcial
- **Evidência:** Único chamador: src/hooks/useIntent.ts:189 (useRefreshIntent). cron.job sem nenhum job de intent. Edge ACTIVE v23 verify_jwt=true; fórmula min(100,totalWeight/80*100), tendência 0-15 vs 15-30d e top 5 conferem (intent-aggregator/index.ts:83-99).
- **O que falta:** pg_cron chamando intent-aggregator com cron secret.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-069 / VEND-141
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Automações por limiar de score (lead-score-threshold-runner) nunca dispararam
- **Fonte:** .lovable/memory/features/lead-score-threshold-automations.md:14-20 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · edge
- **Situação:** implementado_com_falha
- **Evidência:** O código existe: lead-score-threshold-runner/index.ts (withAuthOrServiceRole :66, cooldown :119, safeFetch com timeout de 5s :222-234, X-Webhook-Secret :219, create_task grava em tasks :186), e o lead-scorer invoca o runner (lead-scorer/index.ts:145-158). Produção: lead_score_threshold_automations=0, lead_score_threshold_log=0, tasks=0. O único acionador é o lead-scorer, que nunca rodou (ver VEND-038).
- **O que falta:** Depende de destravar o lead-scorer. Depois, provar um disparo real (linha em lead_score_threshold_log).
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-039
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Widget LeadScoreCard server-side (A/B/C/D, radar, sparkline) não é montado na ficha do contato
- **Fonte:** .lovable/memory/features/lead-scoring-server-side.md:27,33 · grupo lovable-features-3
- **Módulo/camada:** Contatos · UI
- **Situação:** codigo_morto
- **Evidência:** src/components/lead-scoring/LeadScoreCard.tsx não é importado em lugar nenhum (o grep 'LeadScoreCard' só acha src/components/lead-score/LeadScoreWidget.tsx:5, que importa a versão client-side antiga). LeadScoreBreakdown e LeadScoreSparkline só são importados por esse card morto. ContactIntelligenceTab.tsx:28 usa LeadScoreWidget (client-side).
- **O que falta:** Montar o card server-side em ContatoDetalhe, ou remover a subárvore morta.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-196 / FRON-200
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Arquitetura de rodízio do Lovable (5 tabelas, edge lead-routing, 20 hooks, menu admin) substituída; objetos legados ficaram mortos no banco
- **Fonte:** .lovable/memory/features/lead-routing-portfolio-rotation.md:9-40 · grupo lovable-features-3
- **Módulo/camada:** Pipeline/Deals · banco-tabela
- **Situação:** codigo_morto
- **Evidência:** A edge lead-routing não existe em supabase/functions nem entre as 156 deployadas (list_edge_functions). Hooks useSalesTeam/useRoutingRules/useHandoffQueue/useServerDistribute/useServerRedistribute/useResetDailyCounts etc.: nenhuma definição em src/. LeadRoutingModule.tsx:62-74 registra que o menu 'Redistribuir inativos/Resetar contadores' foi removido e /rodizio usa vw_rodizio_* e rpc rodizio_* (useRodizioEquipe.ts:29-30). Produção: sales_team_members, lead_routing_rules, lead_assignments, handoff_requests e redistribution_log com 0 linhas, 5 a 9 policies cada. As funções reset_daily_lead_counts() e o trigger trg_auto_reset_leads_daily (auto_reset_leads_on_update) seguem ativos sem uso.
- **O que falta:** Decisão do dono: dropar por migration as 5 tabelas legadas, as funções e o trigger, ou reintegrá-los. Atualizar a memória do Lovable para refletir o motor novo (ondas/rodizio_*).
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-209 / VEND-041 / VEND-254 / VEND-255 / VEND-256
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Painel de equipe do Dashboard e a edge territory-optimization ainda leem sales_team_members (0 linhas)
- **Fonte:** .lovable/memory/features/lead-routing-portfolio-rotation.md:10 · grupo lovable-features-3
- **Módulo/camada:** RevOps/Forecast/CS/ABM · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/hooks/useTeamDashboard.ts:26 faz .from('sales_team_members'), consumido por TeamDashboardPanel, que é montado em src/pages/Index.tsx:2. supabase/functions/territory-optimization/index.ts:224 também lê sales_team_members. Produção: count(*) de sales_team_members = 0, então ambos ficam sempre vazios.
- **O que falta:** Migrar os dois consumidores para a fonte do motor novo (users / vw_rodizio_carga_*) ou remover o painel.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-014 / VEND-209 (o consumo pela territory-optimization é NOVO)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] landing_pages.submission_count nunca incrementa e o lead da LP não vira contato
- **Fonte:** .lovable/memory/features/landing-pages-module.md:6,9 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · trigger
- **Situação:** parcial
- **Evidência:** Não há trigger em landing_page_submissions (pg_trigger só lista triggers de updated_at em landing_pages). Nenhuma função ou código incrementa submission_count (grep em src/, migrations e functions só acha leitura em useLandingPages.ts:55 e LandingPages.tsx:37,141). PublicLandingPage.tsx:106 faz insert direto, sem RPC. Por isso o card 'leads' da tela admin fica sempre 0. Produção: landing_pages=0, submissions=0.
- **O que falta:** Criar trigger AFTER INSERT (ou RPC SECURITY DEFINER) que incremente submission_count e, se for o caso, crie/vincule o contato.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-043
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-030 · [medio] Slug de landing page é único por usuário, mas /lp/:slug busca sem usuário (colisão quebra a página pública)
- **Fonte:** .lovable/memory/features/landing-pages-module.md:6,10 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · banco-coluna
- **Situação:** implementado_com_falha
- **Evidência:** pg_constraint: landing_pages tem 'unique_slug_lp UNIQUE (user_id, slug)', e não UNIQUE(slug) como diz o plano ('slug único'). PublicLandingPage.tsx:63-68 faz .eq('slug', slug).eq('is_published', true).maybeSingle(). Se dois usuários publicarem o mesmo slug, o maybeSingle retorna erro e a página mostra 'Não foi possível carregar' (:70-71). Para comparar, forms tem forms_slug_key UNIQUE(slug).
- **O que falta:** Trocar para UNIQUE(slug) global (checar duplicatas antes; a tabela está vazia) ou incluir o dono na URL pública.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-031 · [medio] Next-Best-Action: sinais prometidos não são agregados, signals_snapshot não é gravado e 429/402 não são tratados
- **Fonte:** .lovable/memory/features/next-best-action.md:18-24,38-48 · grupo lovable-features-3
- **Módulo/camada:** IA/Comportamental · edge
- **Situação:** parcial
- **Evidência:** next-best-action/index.ts:43-47 agrega interactions, neuro_behavioral_history, contact_analytical_profiles e whatsapp_messages. Não lê lead_scores, não calcula sentiment_trend (recent5 x prev5), days_since_last_interaction nem relationship_score (grep vazio). 'signals_snapshot' não aparece na edge, embora a coluna exista. :121 faz throw genérico em !aiResp.ok, então 429/402 viram 500 sem a mensagem clara prometida. O modelo é 'google/gemini-2.0-flash-exp' (:94), e não 2.5-flash. Rate limit de 20/min (:7), e não 30. O card fica no header (ContactDetailHeader.tsx:285), e não no topo da aba Resumo. Produção: contact_next_actions=0, nunca gerou.
- **O que falta:** Incluir lead_score, a tendência de sentimento, os dias sem interação e o relationship_score no prompt. Gravar signals_snapshot. Mapear 429/402 para respostas específicas. Executar em produção e confirmar uma linha gravada.
- **Relatório de hoje:** NOVO (a persistência zero já está em IA_I-061)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Lux Intelligence nunca executou em produção (config e histórico vazios)
- **Fonte:** .lovable/memory/features/lux-webhook-configuration.md:6-13 · grupo lovable-features-3
- **Módulo/camada:** Integrações · edge
- **Situação:** nao_verificavel
- **Evidência:** O código existe: lux-trigger/index.ts (retry com backoff :33-58, 422 not_configured :127-135, fallback de env :124), useLuxIntelligence.ts:148-154 trata not_configured e webhookStatus failed, AdminLuxConfig com Switch/Testar/histórico. Produção: lux_webhook_config=0, lux_intelligence=0, e nenhum log de lux-trigger nas últimas 24h. Não é possível confirmar se o secret N8N_LUX_WEBHOOK_URL está definido (secrets não listados).
- **O que falta:** Configurar o webhook n8n (via admin ou secret) e executar um scan real ponta a ponta.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-098 / EDGE-120
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Suíte de marketing (forms, iscas, MQL, attribution, touchpoints, landing) sem nenhum uso em produção
- **Fonte:** .lovable/memory/features/marketing-automation-suite.md:6-15 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · banco-tabela
- **Situação:** nao_verificavel
- **Evidência:** count(*) em produção = 0 para forms, form_submissions, lead_magnets, lead_magnet_downloads, mql_criteria, mql_classifications, attribution_touchpoints, attribution_models_cache, nurturing_executions, nurturing_workflows, landing_pages e landing_page_submissions. RPCs, edges, rotas (AppRoutes.tsx:75-77,133,187-189) e hooks existem, mas nenhum fluxo ponta a ponta (submit público, touchpoint, MQL, atribuição) foi exercido.
- **O que falta:** Fazer um teste de fumaça em produção: criar um form publicado, submeter anonimamente em /f/:slug e conferir form_submissions, attribution_touchpoints e o round-robin.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-034 / MARK-062 (parcial)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Schema Discovery (connection-introspect) lê information_schema via PostgREST e devolve sempre 0 tabelas; limite de 80 colunas/tabela não existe
- **Fonte:** .lovable/memory/features/ux-rodada-m-federacao-dx.md:7-10 · grupo lovable-features-5
- **Módulo/camada:** Integrações · edge
- **Situação:** implementado_com_falha
- **Evidência:** supabase/functions/connection-introspect/index.ts:97-101 e :109-114 fazem externalClient.from('information_schema.tables'/'columns'); o erro é ignorado (:103-105) e grava discovered_schema vazio com success:true (:132-138). Só há .limit(4000) global, sem corte de 80 colunas. Prod: connection_configs 0 linhas, discovered_schema nunca preenchido.
- **O que falta:** Usar RPC no banco externo (ou pg-meta) para listar tabelas/colunas, tratar erro e aplicar o limite 80/tabela.
- **Relatório de hoje:** JÁ EM A2-013 (e RELATORIO EDGE-096 dá como ok — divergente)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Self-healing por schema drift (incoming-webhook → ai-suggest-mapping → smart_notification mapping_drift) não existe
- **Fonte:** .lovable/memory/features/ux-rodada-n-ia-self-healing.md:11 · grupo lovable-features-5
- **Módulo/camada:** Integrações · edge
- **Situação:** nao_iniciado
- **Evidência:** grep 'mapping_drift' em src/, supabase/, scripts/ = 0; incoming-webhook/index.ts não invoca ai-suggest-mapping (único chamador: IncomingWebhookFormDialog.tsx:64). Em erro de insert só enfileira na DLQ (:330-340).
- **O que falta:** Disparar ai-suggest-mapping em background no erro de schema e gravar smart_notification mapping_drift (confiança ≥0,8) com aceite manual.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-105
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Detecção de anomalias 'diária' sem cron: connection-anomaly-detector só roda manualmente
- **Fonte:** .lovable/memory/features/ux-rodada-n-ia-self-healing.md:10 · grupo lovable-features-5
- **Módulo/camada:** Integrações · cron
- **Situação:** parcial
- **Evidência:** cron.job sem nenhum job contendo 'anomaly' (query em prod). Migration 20261111210500_agenda_edge_functions_cron.sql:7 deixa o detector de fora de propósito. Único disparo: src/hooks/useConnectionAnomalies.ts:73 (botão do AnomaliesWidget). connection_anomalies = 0 linhas.
- **O que falta:** Agendar job diário com x-cron-secret (e migrar a edge para requireCronSecret/withAuthOrServiceRole).
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-009 / IA_I-066
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Módulo Conexões/Webhooks (DLQ, quotas, métricas, alertas, auditoria, MCP) nunca usado em produção: todas as tabelas vazias
- **Fonte:** .lovable/memory/features/ux-rodada-k-observabilidade-integracoes.md:9-35; ux-rodada-l-governanca-compliance.md:7-21 · grupo lovable-features-5
- **Módulo/camada:** Integrações · banco-tabela
- **Situação:** parcial
- **Evidência:** Prod: connection_configs 0, incoming_webhooks 0, incoming_webhook_logs 0, incoming_webhook_dlq 0, connection_quotas 0, connection_test_logs 0, connection_anomalies 0, mcp_tool_calls 0, smart_notifications 0, audit_log de connection_configs/incoming_webhooks 0. Código e objetos existem (triggers trg_notify_connection_failures, trg_notify_webhook_errors, trg_audit_connection_configs, trg_audit_incoming_webhooks; RPCs get_connection_metrics/increment_webhook_quota SECURITY DEFINER; cron singu-edge-process-webhook-dlq 576 execuções OK em 2 dias processando fila vazia).
- **O que falta:** Decidir com o dono: cadastrar as integrações reais em connection_configs/incoming_webhooks (e testar ponta a ponta) ou tratar o módulo como dormente; o critério '10/10 atingido' e o SLO não têm base empírica.
- **Relatório de hoje:** JÁ EM A3 (tabela de edges: incoming-webhook/mcp-server/connection-introspect 'nunca rodou') e A4 (connection_configs, mcp_tool_calls com 0); RELATORIO INFR-074 cita connection_configs vazio
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] SLO 99,5% de sucesso de webhooks em 7 dias declarado mas não medido
- **Fonte:** .lovable/memory/features/ux-rodada-k-observabilidade-integracoes.md:32; ux-rodada-l-governanca-compliance.md:20 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · banco-função
- **Situação:** nao_iniciado
- **Evidência:** Nenhuma função/cron calcula taxa de sucesso de incoming_webhook_logs; incoming_webhook_logs = 0 linhas.
- **O que falta:** Função + cron calculando a taxa de 7 dias e gerando alerta abaixo de 99,5%.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-133
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] /status público chama system-health deployada com verify_jwt=true: visitante anônimo vê 'indisponível'
- **Fonte:** .lovable/memory/features/ux-rodada-k-observabilidade-integracoes.md:25-27; ux-rodada-h-accessibility.md:13 · grupo lovable-features-5
- **Módulo/camada:** Admin/Segurança/LGPD · edge
- **Situação:** implementado_com_falha
- **Evidência:** src/app/AppRoutes.tsx:80 rota /status sem Protected; src/pages/StatusPage.tsx:49 invoke('system-health'); supabase/config.toml não lista system-health; list_edge_functions: system-health v23 verify_jwt=true. A edge em si funciona (system_health_snapshots: 168 healthy + 6 unhealthy em 7 dias). O plano diz que /status usa health-aggregate, mas usa system-health.
- **O que falta:** [functions.system-health] verify_jwt=false no config.toml, redeploy e teste deslogado (a edge já tem rate limit por IP).
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-154 / SEGU-141 / FRON-004
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-034 · [medio] Suíte Vitest da Rodada F não existe (useTasks.test, usePipeline.useMoveDeal.test, useActionToast.test)
- **Fonte:** .lovable/memory/features/ux-rodada-f-hardening.md:9-12 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** nao_iniciado
- **Evidência:** src/hooks/__tests__/useTasks.test.tsx, usePipeline.useMoveDeal.test.tsx e useActionToast.test.tsx não existem. Nenhum *.test.* referencia useCompleteTask/useReopenTask; useActionToast só aparece mockado (Empresas.novo.test.tsx:28 etc.). usePipeline.contract.test.tsx:100-116 testa useMoveDeal só no caminho feliz (sem snapshot/rollback).
- **O que falta:** Testes de optimistic update + rollback de useCompleteTask/useMoveDeal, fallback de useReopenTask e Undo do useActionToast.destructive.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-035 · [medio] e2e/smoke.spec.ts: jornadas B e C usam seletores que não existem no app
- **Fonte:** .lovable/memory/features/ux-rodada-f-hardening.md:13 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** implementado_com_falha
- **Evidência:** e2e/smoke.spec.ts:48 '[data-testid="deal-card"]' e :51 '[data-stage]' — grep em src/ = 0 ocorrências; :59 getByRole('checkbox') no /inbox, mas Inbox.tsx conclui tarefa por handler (:150) sem checkbox. CI roda Playwright com secrets TEST_USER_EMAIL/PASSWORD (ci.yml:155-162), então as jornadas falham ou só passam se pularem.
- **O que falta:** Adicionar data-testid/data-stage no Kanban e alinhar a jornada C ao controle real do Inbox; confirmar no último run de CI se estão falhando.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Undo de concluir tarefa depende de reopen_task fora da allowlist do proxy (cai sempre no fallback)
- **Fonte:** .lovable/memory/features/ux-rodada-e-confiabilidade.md:8-9 · grupo lovable-features-5
- **Módulo/camada:** Tarefas · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** src/hooks/useTasks.ts:311 callExternalRpc('reopen_task'); relatório confirma external-data/tables.ts:71 sem reopen_task; fallback :313-316 faz updateExternalData('tasks', {status:'pending', completed_at:null}). Wire-up em Tarefas.tsx:26-31 e Inbox.tsx:150-156 está OK.
- **O que falta:** Pôr reopen_task na allowlist (ou CANONICAL_RPCS) e remover o fallback.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-023 / EDGE-114
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] RevOps: cron diário roda mas nunca grava snapshot nem alerta (fonte de usuários vazia)
- **Fonte:** .lovable/memory/features/revops-dashboard.md:15 · grupo lovable-features-4
- **Módulo/camada:** RevOps/Forecast/CS/ABM · edge
- **Situação:** implementado_com_falha
- **Evidência:** cron.job singu-edge-revops-snapshot-builder '0 4 * * *' ativo, 7 execuções 'succeeded' em 14d (última 2026-12-05 04:00); revops_snapshots=0 e revops_alerts=0. revops-snapshot-builder/index.ts:40-57 só busca usuários em mql_classifications (0 linhas) e deal_forecasts (0 linhas) e retorna processed:0.
- **O que falta:** Ampliar a fonte de usuários ativos (ex.: contacts/deals/interactions) ou alimentar MQL/forecasts; só então os alertas -15%/-30% passam a existir.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-035
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-039 · [medio] RevOps: estágios visitor e customer sempre 0, total_value 0 e avg_velocity_days nulo
- **Fonte:** .lovable/memory/features/revops-dashboard.md:8 · grupo lovable-features-4
- **Módulo/camada:** RevOps/Forecast/CS/ABM · edge
- **Situação:** parcial
- **Evidência:** supabase/functions/revops-snapshot-builder/index.ts:105-126: visitor: 0 e customer: 0 fixos, avg_velocity_days: null e total_value: 0 em todas as linhas; conversão visitor->lead e opportunity->customer nunca é calculada.
- **O que falta:** Calcular visitor, customer (deals ganhos), valor total e velocidade média por estágio a partir de dados reais.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] compute_revops_kpis conta ganhos/perdidos via audit_log de deal_forecasts e ignora deals; avg_cycle_days sempre 0
- **Fonte:** .lovable/memory/features/revops-dashboard.md:11 · grupo lovable-features-4
- **Módulo/camada:** RevOps/Forecast/CS/ABM · banco-função
- **Situação:** implementado_com_falha
- **Evidência:** pg_get_functiondef(compute_revops_kpis) em produção: _won_count/_lost_count vêm de audit_log entity_type='deal_forecasts' com new_data->>'category' won/lost; _avg_cycle := 0 nunca é atualizado; deal_forecasts=0 linhas. win_rate, sql_to_won_rate, quota_attainment e pipeline_coverage ficam 0.
- **O que falta:** Derivar won/lost/ciclo da tabela deals (status/closed_at) e preencher avg_cycle_days.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-220
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Botão 'Atualizar snapshot' do RevOps aceita user_id do corpo
- **Fonte:** .lovable/memory/features/revops-dashboard.md:18 · grupo lovable-features-4
- **Módulo/camada:** RevOps/Forecast/CS/ABM · edge
- **Situação:** implementado_com_falha
- **Evidência:** src/hooks/useRevOps.ts:193-194 envia body {user_id}; revops-snapshot-builder/index.ts:31-34 usa o user_id do corpo e ignora guard.userId, rodando com service_role.
- **O que falta:** Forçar targetUserId = guard.userId quando a chamada vier por JWT de usuário.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-003 / SEGU-176
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] RevOps fica em skeleton para sempre quando a RPC de KPIs falha
- **Fonte:** .lovable/memory/features/revops-dashboard.md:21 · grupo lovable-features-4
- **Módulo/camada:** RevOps/Forecast/CS/ABM · UI
- **Situação:** implementado_com_falha
- **Evidência:** src/pages/RevOps.tsx:59,67 renderiza Skeleton quando isLoading || !kpis, sem ler isError.
- **O que falta:** Estado de erro com 'Tentar novamente'.
- **Relatório de hoje:** JÁ EM A1-004
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] RevOps, Playbooks e SMS Marketing fora da sidebar (só Ctrl+K)
- **Fonte:** .lovable/memory/features/revops-dashboard.md:25; sales-playbooks-battle-cards.md:31; sms-marketing-module.md:11 · grupo lovable-features-4
- **Módulo/camada:** RevOps/Forecast/CS/ABM · UI
- **Situação:** parcial
- **Evidência:** src/components/layout/AppSidebar.tsx:30-113 não tem /revops, /playbooks nem /sms-marketing; só src/components/command/commandRegistry.ts:45,60,72 os lista.
- **O que falta:** Adicionar as 3 entradas na sidebar (e no drawer mobile) com filtro de permissão.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-190 / FRON-194 / FRON-205
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Playbooks: botões 'Novo manual' e 'Novo battle card' levam a 'não encontrado'; sem formulário de criação/edição
- **Fonte:** .lovable/memory/features/sales-playbooks-battle-cards.md:21-22 · grupo lovable-features-4
- **Módulo/camada:** Pipeline/Deals · UI
- **Situação:** implementado_com_falha
- **Evidência:** src/pages/Playbooks.tsx:46 Link '/playbooks/new' e :93 '/playbooks/battle-cards/new' caem nas rotas :id (AppRoutes.tsx:182-183); PlaybookDetail.tsx:16,55 busca id='new' e mostra 'Playbook não encontrado'. useUpsertPlaybook, useUpsertBattleCard e useDeleteBattleCard sem importador.
- **O que falta:** Telas de criação/edição usando os hooks de upsert e botão de excluir battle card.
- **Relatório de hoje:** JÁ EM A1-003 (complemento: botões existentes levam a 'não encontrado')
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] SMS: opt-out LGPD nunca gravado; segment_filter e scheduled_at ignorados
- **Fonte:** .lovable/memory/features/sms-marketing-module.md:6 · grupo lovable-features-4
- **Módulo/camada:** E-mail/Campanhas · banco-tabela
- **Situação:** parcial
- **Evidência:** sms_opt_outs=0 linhas; nenhum código em src/ grava sms_opt_outs (só leitura em send-sms-campaign/index.ts:83). Colunas segment_filter/scheduled_at existem em sms_campaigns e não são usadas.
- **O que falta:** Webhook inbound SAIR/STOP + tela de opt-out; aplicar segmento e agendamento.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-040
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] system-health deployado com verify_jwt=true: /status pública devolve 401 ao visitante
- **Fonte:** .lovable/memory/features/system-health-check.md:10 · grupo lovable-features-4
- **Módulo/camada:** Admin/Segurança/LGPD · edge
- **Situação:** implementado_com_falha
- **Evidência:** list_edge_functions: system-health v23 verify_jwt=true; supabase/config.toml sem [functions.system-health]. StatusPage.tsx:49 invoca sem sessão.
- **O que falta:** [functions.system-health] verify_jwt=false e redeploy; testar /status deslogado.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-154 / SEGU-141
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-040 · [medio] /status permanentemente 'unhealthy': e-mail parado desde 21/03 e WhatsApp/Voice AI não configurados
- **Fonte:** .lovable/memory/features/system-health-check.md:6-7 · grupo lovable-features-4
- **Módulo/camada:** Admin/Segurança/LGPD · edge
- **Situação:** implementado_com_falha
- **Evidência:** system_health_snapshots (7d): 6 linhas 'unhealthy' de system-health; última com email_pipeline=down ('Último email há 6211h', last_activity 2026-03-21), whatsapp e voice_ai=not_configured. email_logs max(created_at)=2026-03-21. system-health/index.ts:162-168 trata not_configured como degraded e :191 devolve 503 para tudo que não é healthy.
- **O que falta:** Decidir quais componentes entram no status público; tratar not_configured como neutro; religar ingestão de e-mail ou tirar o check.
- **Relatório de hoje:** NOVO (causa do e-mail em EDGE-002; semântica 503 em INFR-253)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] system_health_snapshots misturado com heartbeat do MTTA gravado como 'healthy'
- **Fonte:** .lovable/memory/features/system-health-check.md:6 · grupo lovable-features-4
- **Módulo/camada:** Admin/Segurança/LGPD · banco-tabela
- **Situação:** implementado_com_falha
- **Evidência:** system_health_snapshots (7d): 168 linhas status='healthy' com components={source:'cron_mtta_auto_ack'}, contra 6 linhas reais 'unhealthy'; nenhum cron chama system-health.
- **O que falta:** Separar heartbeat do MTTA, agendar system-health e calcular SLO só com amostras reais.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-151
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [medio] Onboarding de 7 marcos nunca chega a 100% (celebração final nunca dispara)
- **Fonte:** .lovable/memory/features/ux-rodada-a-quick-wins.md:11-16 · grupo lovable-features-4
- **Módulo/camada:** Contatos · UI
- **Situação:** implementado_com_falha
- **Evidência:** src/pages/Index.tsx:115-120 passa só 4 flags; OnboardingChecklist.tsx:53-55 deixa hasDeals/hasLeadScore/hasSequence=false; a celebração de 7/7 (:148) é inalcançável.
- **O que falta:** Calcular e passar as 3 flags faltantes em Index.tsx.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-216
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Tabela de endpoints públicos lista 4 funções anon DEFINER; produção tem 12
- **Fonte:** .lovable/memory/architecture/security/linter-baseline.md:36-44 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Admin/Segurança/LGPD · doc
- **Situação:** implementado_com_falha
- **Evidência:** get_advisors lint 0028: além de buyer_add_comment, buyer_toggle_milestone, submit_public_form e track_magnet_download, também get_buyer_document_path, get_deal_room_by_token, record_buyer_view, increment_form_view, increment_magnet_view, get_public_csat_survey, submit_public_csat_survey e increment_landing_page_view.
- **O que falta:** Documentar as 12, com vetor de autenticação e justificativa.
- **Relatório de hoje:** JÁ EM A4-028 / JÁ NO RELATÓRIO SEGU-125
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Infra do linter: plpgsql_check também está em public e há 3 buckets públicos, não 2
- **Fonte:** .lovable/memory/architecture/security/linter-baseline.md:29-34 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · banco-tabela
- **Situação:** parcial
- **Evidência:** get_advisors: extension_in_public para pg_net e plpgsql_check. storage.buckets public=true: logos, contact-avatars, company-logos. Os lints 0025 de bucket listados no doc não aparecem mais.
- **O que falta:** Mover plpgsql_check para o schema extensions e revogar as funções dele para anon (A4-008). Atualizar a lista de buckets.
- **Relatório de hoje:** JÁ NO RELATÓRIO BANC-041 / SEGU-150 / SEGU-151; JÁ EM A4-008 / A4-027
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-003 · [baixo] secret_rotation_log declarada imutável (sem UPDATE), mas a policy é FOR ALL e authenticated tem grant de UPDATE
- **Fonte:** .lovable/memory/architecture/security/secret-rotation.md:6 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Admin/Segurança/LGPD · RLS
- **Situação:** implementado_com_falha
- **Evidência:** pg_policy em produção: só existe secret_rotation_admin_mfa_all (polcmd='*', has_role admin + aal2). has_table_privilege('authenticated','public.secret_rotation_log','UPDATE')=true. Não há trigger que bloqueie UPDATE ou DELETE. A tabela tem 0 linhas.
- **O que falta:** Separar as policies em SELECT e INSERT (admin+aal2) e revogar UPDATE/DELETE, ou criar trigger de imutabilidade.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] withProviderCheck sem uso e lint-providers fora do CI e de pre-commit
- **Fonte:** .lovable/memory/architecture/provider-hierarchy-and-context.md:8-9 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** codigo_morto
- **Evidência:** grep 'withProviderCheck' em src/ só acha o próprio arquivo src/components/hoc/withProviderCheck.tsx. Não existe .husky/. Nenhum workflow chama scripts/lint-providers.cjs, e scripts/automation.config.json:982 diz 'O dispatcher não executa esta operação'. Rodado localmente, o script passa: 'Ordem de providers... correta'.
- **O que falta:** Ligar o script ao CI ou remover script, teste e HOC.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-163 / FRON-002
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-004 · [baixo] assertProviderOrder valida uma lista literal fixa, não a árvore real de providers
- **Fonte:** .lovable/memory/architecture/provider-hierarchy-and-context.md:11 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · UI
- **Situação:** implementado_com_falha
- **Evidência:** src/app/AppProviders.tsx:39-51 chama assertProviderOrder(['HelmetProvider',...,'NavigationStackProvider']) com array hardcoded. Se a árvore JSX das linhas 53-80 mudar de ordem, a checagem continua passando. A proteção real seria o lint-providers.cjs, que não roda (INFR-163).
- **O que falta:** Derivar a ordem da árvore ou remover a asserção tautológica e depender só do lint no CI.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Edge legada /health, declarada deprecated, continua chamada pelo painel admin
- **Fonte:** .lovable/memory/technical/system-health-monitoring.md:12 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · front-hook
- **Situação:** parcial
- **Evidência:** src/pages/AdminDashboard.tsx:110 faz supabase.functions.invoke('health'). A edge 'health' está ACTIVE v22 em produção, e scripts/migration/monitoring/post-cutover-watch.sh:79 também a usa.
- **O que falta:** Migrar AdminDashboard para system-health e aposentar 'health', ou tirar 'deprecated' do doc.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-149 / INFR-155 (a contradição 'deprecated' x uso não está registrada)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Retenção de 60 dias dos snapshots de saúde sem cron
- **Fonte:** .lovable/memory/index.md:39 (RUNBOOK v2.2.0) · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · cron
- **Situação:** parcial
- **Evidência:** A função cleanup_old_health_snapshots existe (migration 20260420211439:39), mas cron.job não tem job que a chame nem 'system-health-snapshots-cleanup' (citado em docs/RUNBOOK.md:11). system_health_snapshots: 570 linhas desde 2026-11-12.
- **O que falta:** Agendar a limpeza semanal ou corrigir o RUNBOOK.
- **Relatório de hoje:** JÁ NO RELATÓRIO BANC-102 / INFR-190 / INFR-195
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Presets Bitrix24 no módulo Conexões (template de webhook e tipo de conexão) a descomissionar
- **Fonte:** .lovable/memory/index.md:31,34 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Integrações · UI
- **Situação:** codigo_morto · ligado ao Bitrix (descomissionar)
- **Evidência:** src/components/admin/conexoes/webhookTemplates.ts:13,21-24 tem o preset 'bitrix24-lead' (ONCRMLEADADD), e ConnectionFormDialog.tsx:31-32 tem o tipo de conexão bitrix24 (portal_url). Nenhum webhook ou conexão foi cadastrado em produção (0 linhas).
- **O que falta:** Remover os presets e o tipo Bitrix24 dentro do descomissionamento do Bitrix.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-097 (presets); descomissionamento NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] health-aggregate (Rodada I) publicado sem chamador
- **Fonte:** .lovable/memory/index.md:35 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · edge
- **Situação:** codigo_morto
- **Evidência:** A edge health-aggregate está ACTIVE (v22). grep em src, supabase/functions e supabase/migrations não acha nenhum chamador.
- **O que falta:** Ligar a um monitor externo ou aposentar.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-014 / INFR-093
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Migration Completion 10/11/12 (CDC RPO=0, dual-write bake, chaos drill etc.) não reverificado
- **Fonte:** .lovable/memory/index.md:40-42 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · doc
- **Situação:** nao_verificavel
- **Evidência:** Não reexecutei os scripts de migração (são runbooks manuais de cutover). O relatório já cobre o dual-write e o CDC como aposentado ou só manual.
- **O que falta:** Marcar essas memórias como históricas (o cutover já ocorreu) e aposentar o dual-write-proxy.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-247 / INFR-248 / EDGE-025 / INFR-215
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] plan.md '10/10 sustentado' com auditoria de 2026-07-12: estado obsoleto
- **Fonte:** .lovable/plan.md:1-3,18-20 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · doc
- **Situação:** implementado_com_falha
- **Evidência:** O linter tem 1 ERROR e 50 WARN (não '0 CRITICAL'), e a RLS não está em 100% (zz_rt_pol). Itens que conferem: tracedLogger nas 3 edges (check-notifications/index.ts:3,8; generate-insights:6,18; check-health-alerts:7,102), trigger contacts_increment_version ativo e testado (CI run 47515528320: 'admin.sql OK'), GlobalSyncIndicator em src/app/AppChrome.tsx:50, bundle de 350/500 KB no CI e 7.236 testes verdes.
- **O que falta:** Reescrever plan.md com o estado real ou marcá-lo como histórico.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-064 / INFR-220
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Regra 'máx. 400 linhas por arquivo' descumprida em 99 arquivos de src/
- **Fonte:** .lovable/memory/index.md:5 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** nao_iniciado
- **Evidência:** find src -name '*.ts*' sem testes: 99 arquivos acima de 400 linhas, entre eles ObjectionExamplesModal.tsx com 972 e InteracoesPresetsMenu.tsx com 926. Não há regra max-lines no ESLint.
- **O que falta:** Criar regra com ratchet ou ajustar a norma.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-104 / INFR-056
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] 'Sem any': restam 2 usos reais no frontend
- **Fonte:** .lovable/memory/index.md:5 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Infra/CI/DR · UI
- **Situação:** parcial
- **Evidência:** src/components/dashboard/tabs/OverviewTab.tsx:69 (contacts: any[] etc.) e src/components/forms/contact-form/ContactFormTabs.tsx:33 (UseFormReturn<any>). Os demais matches são comentários.
- **O que falta:** Tipar os dois pontos.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-125 / FRON-126
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Optimistic locking em contacts com dois triggers de version duplicados
- **Fonte:** .lovable/plan.md:10 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Contatos · trigger
- **Situação:** implementado_com_falha
- **Evidência:** pg_trigger em contacts: contacts_increment_version (increment_version_column) e tr_increment_contact_version (increment_contact_version), ambos ativos (tgenabled=O).
- **O que falta:** Remover o trigger duplicado.
- **Relatório de hoje:** JÁ NO RELATÓRIO BANC-096
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Revogação da Rodada 47/10 em cleanup_behavioral_regen_queue foi desfeita (authenticated executa de novo)
- **Fonte:** .lovable/memory/index.md:46 · grupo lovable-plano-arquitetura
- **Módulo/camada:** Admin/Segurança/LGPD · banco-função
- **Situação:** implementado_com_falha
- **Evidência:** has_function_privilege('authenticated', cleanup_behavioral_regen_queue)=true em produção. O GRANT veio de 20261006130000_frontend_rpcs_authenticated.sql:4-5, com guarda de admin. As demais revogações da 47/10 e da 32/10 conferem (tg_set_updated_at, touch_system_config, execute_readonly_query, reset_daily_lead_counts, increment_webhook_quota e as 7 behavioral sem EXECUTE para anon e authenticated).
- **O que falta:** Atualizar a memória: o GRANT é intencional e o guard está no corpo.
- **Relatório de hoje:** JÁ NO RELATÓRIO SEGU-082
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] meeting-summary autentica com getUser manual em vez de withAuth
- **Fonte:** .lovable/memory/architecture/edge-functions/security.md:13 · grupo lovable-plano-arquitetura
- **Módulo/camada:** IA/Comportamental · edge
- **Situação:** parcial
- **Evidência:** supabase/functions/meeting-summary/index.ts:41 usa supabase.auth.getUser(). O rate limit de 10/min (:8) e o requestId (:16,225) conferem. external-data (100/min, withAuthOrServiceRole) e ask-crm (20/min, withAuth, scoped) conferem.
- **O que falta:** Padronizar com withAuth, como manda o AGENTS.md.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-137
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Teste de conexão do tipo MCP Claude exige server_url, que o formulário não tem
- **Fonte:** .lovable/memory/features/connections-module.md:20 · grupo lovable-features-1
- **Módulo/camada:** Integrações · edge
- **Situação:** implementado_com_falha
- **Evidência:** connection-tester/index.ts:67-68 lança 'server_url obrigatório'; não há server_url em src.
- **O que falta:** Alinhar o tester ao mcp-server de entrada ou incluir server_url no formulário.
- **Relatório de hoje:** JÁ NO RELATÓRIO EDGE-021
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-007 · [baixo] Aba Bitrix24 e testBitrix no módulo Conexões
- **Fonte:** .lovable/memory/features/connections-module.md:3 · grupo lovable-features-1
- **Módulo/camada:** Integrações · UI
- **Situação:** parcial · ligado ao Bitrix (descomissionar)
- **Evidência:** src/pages/AdminConexoes.tsx:76 (TabsTrigger bitrix24); connection-tester/index.ts:194 case 'bitrix24'; CHECK connection_configs_connection_type_check inclui bitrix24.
- **O que falta:** Descomissionar: retirar a aba, o case do tester e o valor do CHECK quando o Bitrix24 sair.
- **Relatório de hoje:** NOVO (descomissionamento)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Quick actions 'Limpar Cache' e 'Rodar Testes' não fazem o que o nome diz
- **Fonte:** .lovable/memory/features/admin-dashboard-hub.md:8 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** implementado_com_falha
- **Evidência:** AdminQuickActions.tsx:36-39: clearCache só faz reload. runTests (:71-79) só pinga health, profiles e external-data.
- **O que falta:** Limpar de fato o queryClient/caches, e renomear 'Rodar Testes' para 'Diagnóstico rápido' ou implementar testes.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-277 / FRON-278
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Contador de alertas ativos vira 0 quando a consulta falha
- **Fonte:** .lovable/memory/features/admin-dashboard-hub.md:9 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** implementado_com_falha
- **Evidência:** AdminDashboard.tsx:137: if (error) return 0. Prod: alerts tem 3 linhas.
- **O que falta:** Propagar o erro e mostrar estado de erro.
- **Relatório de hoje:** JÁ EM A1-006
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] ai_chat_threads com colunas duplicadas (archived/is_archived, context_type/context_entity_type, context_id/context_entity_id)
- **Fonte:** .lovable/memory/features/ai-conversational-assistant.md:6 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · banco-coluna
- **Situação:** implementado_com_falha
- **Evidência:** Prod information_schema: ai_chat_threads tem archived e is_archived, context_type e context_entity_type, context_id e context_entity_id. O hook usa archived/context_entity_*.
- **O que falta:** Consolidar em um conjunto de colunas.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-146
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-011 · [baixo] 'Sem auto-confirm de email' (decisão de Auth) não verificável
- **Fonte:** .lovable/memory/features/ai-conversational-assistant.md:10 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · doc
- **Situação:** nao_verificavel
- **Evidência:** A configuração de Auth (mailer_autoconfirm) não está acessível via SQL. supabase/config.toml não foi conferido para esse campo nesta sessão.
- **O que falta:** Conferir no painel ou na Management API de Auth.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-013 · [baixo] audit-analytics agrega só as ações do próprio admin; nunca executado
- **Fonte:** .lovable/memory/features/audit-trail-viewer.md:10 · grupo lovable-features-1
- **Módulo/camada:** Admin/Segurança/LGPD · edge
- **Situação:** parcial
- **Evidência:** supabase/functions/audit-analytics/index.ts:32-38: .eq('user_id', userId) (comentário 'for this user'). Por isso os gráficos de 'top entidades' do painel admin não refletem o sistema. A3 aponta 0 chamadas.
- **O que falta:** Para admin, agregar todas as linhas (service role com has_role) ou via RPC.
- **Relatório de hoje:** NOVO (nunca rodou JÁ EM A3 tabela linha audit-analytics; EDGE-015)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Revalidação em massa: fila não cresce desde 25/11 e preview usa staleTime 60s (plano: 10s)
- **Fonte:** .lovable/memory/features/bulk-revalidation-flow.md:12,21 · grupo lovable-features-1
- **Módulo/camada:** Contatos · edge
- **Situação:** parcial
- **Evidência:** Prod: validation_queue = 4 linhas (2 done, 2 error, última em 2026-11-25). O cron do worker roda a cada 5 min (2016 execuções em 7d). useBulkRevalidate.ts:31 staleTime 60_000.
- **O que falta:** Investigar os 2 itens em error e confirmar um enfileiramento real (dryRun=false).
- **Relatório de hoje:** JÁ EM A3-011
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-018 · [baixo] Contatos órfãos aparecem todos como 'Contato' (RPC devolve 'nome', widget lê full_name/first_name)
- **Fonte:** .lovable/memory/features/contact-intelligence-hooks.md:14 · grupo lovable-features-1
- **Módulo/camada:** Contatos · front-hook
- **Situação:** implementado_com_falha
- **Evidência:** Prod: get_orphan_contacts retorna TABLE(contact_id, nome, created_at) e 100 linhas. OrphanContactsWidget.tsx:45 usa c.full_name || first_name/last_name || 'Contato'.
- **O que falta:** Usar c.nome no widget/hook.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-019 · [baixo] Convenções dos hooks de inteligência divergem do declarado (staleTime e janela de aniversários)
- **Fonte:** .lovable/memory/features/contact-intelligence-hooks.md:18 · grupo lovable-features-1
- **Módulo/camada:** Contatos · front-hook
- **Situação:** parcial
- **Evidência:** useDuplicateContacts.ts:33 staleTime 30min (doc 5min). useOrphanContacts.ts:30 15min (doc 5min). useBirthdayContacts.ts:29 p_days_ahead 365 (doc default 30) e :50 30min (doc 1h). O erro vira lista vazia (useBirthdayContacts.ts:31).
- **O que falta:** Atualizar o doc ou os hooks e tratar o erro com estado próprio.
- **Relatório de hoje:** NOVO (erro→vazio JÁ EM A1-006)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] TopicsChart (donut por categoria) é componente órfão
- **Fonte:** .lovable/memory/features/conversation-intelligence.md:25 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · UI
- **Situação:** codigo_morto
- **Evidência:** src/components/conversation-intel/TopicsChart.tsx: 0 importadores em src.
- **O que falta:** Montar na aba Tópicos ou apagar.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-334
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Catálogo de tópicos e scorecards vazios (seed nunca executado)
- **Fonte:** .lovable/memory/features/conversation-intelligence.md:11-12 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · banco-tabela
- **Situação:** parcial
- **Evidência:** Prod: conversation_topics_catalog = 0, coaching_scorecards = 0. A RPC seed_conversation_topics(_user_id) existe (SECURITY DEFINER) e é chamada por useSeedTopics (TopicsEditor).
- **O que falta:** Rodar o seed por usuário ou automaticamente no primeiro acesso.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-063
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-021 · [baixo] verify_jwt=false declarado para conversation-analyzer/digest não está no config.toml (deploy usa verify_jwt=true)
- **Fonte:** .lovable/memory/features/conversation-intelligence.md:15 · grupo lovable-features-1
- **Módulo/camada:** IA/Comportamental · doc
- **Situação:** parcial
- **Evidência:** supabase/config.toml não tem entradas para conversation-analyzer nem conversation-coaching-digest. list_edge_functions: as duas com verify_jwt=true. As duas usam withAuth no código.
- **O que falta:** Corrigir o doc. O comportamento atual é mais seguro.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Relatórios salvos só em localStorage e rota só via Ctrl+K
- **Fonte:** .lovable/memory/features/custom-reports-engine.md:7,10 · grupo lovable-features-1
- **Módulo/camada:** RevOps/Forecast/CS/ABM · front-hook
- **Situação:** parcial
- **Evidência:** useSavedReports.ts:16,25,38 usa localStorage 'singu-custom-reports-${userId}' (não sincroniza entre dispositivos). /relatorios-customizaveis só aparece em commandRegistry.ts:74.
- **O que falta:** Persistir no banco (ou aceitar a limitação) e criar item de menu.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-185 / VEND-030 / FRON-210
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-023 · [baixo] NPS gera health_signal por dois inserts no cliente, não atômicos (sem trigger)
- **Fonte:** .lovable/memory/features/customer-success-suite.md:11 · grupo lovable-features-1
- **Módulo/camada:** RevOps/Forecast/CS/ABM · front-hook
- **Situação:** parcial
- **Evidência:** useCustomerSuccess.ts:247-255 insere em cs_nps_responses e depois em cs_health_signals. Prod: não existe trigger em cs_nps_responses. Falha no segundo insert deixa NPS sem sinal.
- **O que falta:** Trigger AFTER INSERT em cs_nps_responses ou RPC SECURITY DEFINER única.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] forecast-snapshot-cron roda todo dia sem gerar snapshot
- **Fonte:** .lovable/memory/features/forecasting-revenue-intelligence.md:18 · grupo lovable-features-2
- **Módulo/camada:** RevOps/Forecast/CS/ABM · cron
- **Situação:** parcial
- **Evidência:** cron.job 2454 singu-edge-forecast-snapshot-cron '10 6 * * *' ativo; edge ACTIVE v25 verify_jwt=false com requireCronSecret; forecast_snapshots=0 porque não há período aberto.
- **O que falta:** Nada no cron; depende de haver período e deal_forecasts.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-033 / JÁ EM A3-008
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Cron semanal de limpeza de snapshots/alertas inexistente
- **Fonte:** .lovable/memory/features/error-budget-dashboard.md:8 · grupo lovable-features-2
- **Módulo/camada:** Infra/CI/DR · cron
- **Situação:** parcial
- **Evidência:** Função public.cleanup_old_health_snapshots() existe (SECURITY DEFINER, sem EXECUTE para authenticated), mas cron.job não tem system-health-snapshots-cleanup nem nenhum job que a chame.
- **O que falta:** Agendar '0 3 * * 0' chamando cleanup_old_health_snapshots() ou corrigir o doc.
- **Relatório de hoje:** JÁ NO RELATÓRIO BANC-102 / INFR-190
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] RUNBOOK v2.2.0 descreve observabilidade ativa (crons e alertas) que não existe
- **Fonte:** .lovable/memory/features/error-budget-dashboard.md:15 · grupo lovable-features-2
- **Módulo/camada:** Infra/CI/DR · doc
- **Situação:** implementado_com_falha
- **Evidência:** docs/RUNBOOK.md:5,11 e seções :480 'Alertas automáticos' e :492 'Retenção e cleanup' citam system-health-snapshot-5min e system-health-snapshots-cleanup; nenhum dos dois existe em cron.job.
- **O que falta:** Corrigir o RUNBOOK ou criar os agendamentos.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-195 / INFR-190
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-026 · [baixo] Edges error-budget e email-pipeline-health aceitam qualquer usuário logado (sem checagem de admin)
- **Fonte:** .lovable/memory/features/error-budget-dashboard.md:7,14; .lovable/memory/features/email-pipeline-monitoring.md:12 · grupo lovable-features-2
- **Módulo/camada:** Admin/Segurança/LGPD · edge
- **Situação:** implementado_com_falha
- **Evidência:** error-budget/index.ts:105-107 usa só withAuth e depois cliente service role (:113-116) para ler system_health_snapshots e system_alerts e inserir alertas; as policies de prod dessas tabelas são admin-only (has_role admin). email-pipeline-health também usa withAuth sem has_role (grep admin/has_role vazio) e devolve contagem de e-mails por remetente. A guarda <Admin> existe só no front (AppRoutes.tsx:203,214).
- **O que falta:** Checar has_role(admin) dentro das duas edges antes de usar o service role.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Widget EmailPipelineStatus órfão (não montado em nenhum dashboard admin)
- **Fonte:** .lovable/memory/features/email-pipeline-monitoring.md:11 · grupo lovable-features-2
- **Módulo/camada:** E-mail/Campanhas · UI
- **Situação:** codigo_morto
- **Evidência:** grep EmailPipelineStatus em src só acha src/components/admin/EmailPipelineStatus.tsx:30 (definição). AdminDashboard.tsx:94 tem apenas um card-link para /admin/email-diagnostics.
- **O que falta:** Montar no AdminDashboard ou apagar o arquivo.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-272 / MARK-089
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] RPC get_email_pipeline_stats inexistente: edge sempre cai no fallback de 1.000 linhas
- **Fonte:** .lovable/memory/features/email-pipeline-monitoring.md:9 · grupo lovable-features-2
- **Módulo/camada:** E-mail/Campanhas · banco-função
- **Situação:** parcial
- **Evidência:** email-pipeline-health/index.ts:63-64 pede a RPC get_email_pipeline_stats via external-data; fallback em :75-115 com range 0..999.
- **O que falta:** Criar a RPC ou assumir o fallback.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-090
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-027 · [baixo] Alerta vermelho 'vendedor com 0 e-mails nas últimas 24h' nunca dispara
- **Fonte:** .lovable/memory/features/email-pipeline-monitoring.md:22-24 · grupo lovable-features-2
- **Módulo/camada:** E-mail/Campanhas · edge
- **Situação:** implementado_com_falha
- **Evidência:** email-pipeline-health/index.ts:103-113 monta by_seller só a partir dos e-mails das últimas 24h, então todo vendedor listado tem count>=1. src/pages/AdminEmailDiagnostics.tsx:105 filtra count===0 (inactive), que nunca é verdadeiro; vendedor que parou de enviar some da lista em vez de aparecer em vermelho.
- **O que falta:** Partir da lista de vendedores (perfis/remetentes conhecidos) e preencher 0 para quem não enviou nas 24h.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] PATH 'BFS shortest-path' do Intelligence Hub não existe (src/lib/graphPath.ts ausente)
- **Fonte:** .lovable/memory/features/intelligence-hub.md:42,45 · grupo lovable-features-2
- **Módulo/camada:** IA/Comportamental · UI
- **Situação:** parcial
- **Evidência:** src/lib/graphPath.ts não existe. GraphTab.tsx:41-53 só grava ?path=id1,id2 e mostra toast; :215 rótulo 'BFS entre...' sem algoritmo nem destaque do caminho.
- **O que falta:** Implementar o BFS e destacar o caminho no grafo, ou remover o rótulo.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-113
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Intelligence Hub viola a própria restrição de 400 linhas por arquivo
- **Fonte:** .lovable/memory/features/intelligence-hub.md:73 · grupo lovable-features-2
- **Módulo/camada:** IA/Comportamental · UI
- **Situação:** implementado_com_falha
- **Evidência:** wc -l: src/components/intelligence/CrossRefTab.tsx 495, Entity360Tab.tsx 457 (WhyScoreDrawer.tsx 542 no mesmo diretório).
- **O que falta:** Quebrar os arquivos.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-104
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Item 'Intent Data' (ícone Radar) ausente da sidebar Operacional
- **Fonte:** .lovable/memory/features/intent-data-module.md:27-28 · grupo lovable-features-2
- **Módulo/camada:** Marketing/Automação · UI
- **Situação:** parcial
- **Evidência:** AppSidebar.tsx seção Operacional (l.64-85) tem ABM mas não /intent; só commandRegistry.ts:50 (Ctrl+K). Rotas em AppRoutes.tsx:120-121.
- **O que falta:** Adicionar o item abaixo de ABM.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-195
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] forecast-analyzer/forecast-narrative não usam gemini-3-flash-preview: chamada é reescrita para OpenRouter (OPENROUTER_MODEL)
- **Fonte:** .lovable/memory/features/forecasting-revenue-intelligence.md:17 · grupo lovable-features-2
- **Módulo/camada:** IA/Comportamental · doc
- **Situação:** implementado_com_falha
- **Evidência:** forecast-analyzer/index.ts:89-112 envia DEEPSEEK_API_KEY para ai.gateway.lovable.dev com model gemini-3-flash-preview; _shared/fetch-utils.ts:97-144 reescreve para openrouter.ai e troca o modelo por OPENROUTER_MODEL (padrão google/gemini-2.5-flash).
- **O que falta:** Atualizar a memória/ADR para o provedor real.
- **Relatório de hoje:** JÁ NO RELATÓRIO IA_I-001
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] landing_pages com policies, triggers e colunas duplicadas (dois esquemas convivendo)
- **Fonte:** .lovable/memory/features/landing-pages-module.md:6-7 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · banco-tabela
- **Situação:** parcial
- **Evidência:** Produção: landing_pages tem 7 policies, entre elas duplicatas funcionais ('owners manage landing pages' ALL + 'Users can ... own'; 'Anon can view published landing pages' + 'public can read published landing pages'). Há 2 triggers de updated_at (set_landing_pages_updated_at e update_landing_pages_updated_at), e lead_scores também tem 2 (tg_lead_scores_updated e update_lead_scores_updated_at). Colunas paralelas: builder_blocks/blocks, total_views/view_count, total_submissions/submission_count, status/is_published/is_public.
- **O que falta:** Consolidar: remover as policies e triggers redundantes e as colunas do esquema não usado pelo front (blocks/view_count/submission_count/is_published são as usadas).
- **Relatório de hoje:** JÁ EM A4-018 (policies duplicadas, genérico); triggers e colunas duplicadas são NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-032 · [baixo] Crons de marketing com agenda e nome diferentes do plano (nurturing a cada 15 min, MQL de hora em hora)
- **Fonte:** .lovable/memory/features/marketing-automation-suite.md:8 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · cron
- **Situação:** parcial
- **Evidência:** cron.job: singu-edge-nurturing-runner '4-59/15 * * * *' (plano: '*/5', job marketing-nurturing-runner), 703 execuções. singu-edge-mql-evaluator '27 * * * *' (plano: diário '0 3 * * *', job marketing-mql-evaluator), 176 execuções. Logs de 24h: nurturing-runner 95x200 e 6x401. Não há trabalho real: nurturing_executions=0, mql_criteria=0, mql_classifications=0.
- **O que falta:** Decidir a cadência oficial e alinhar a doc/memória, ou o cron. Investigar os 6 retornos 401 do nurturing-runner.
- **Relatório de hoje:** NOVO (crons existentes já em VEND-145; os 401 do botão em MARK-022)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Edge attribution-calculator deployada sem nenhum chamador
- **Fonte:** .lovable/memory/features/marketing-automation-suite.md:8 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · edge
- **Situação:** codigo_morto
- **Evidência:** attribution-calculator v22 ACTIVE (list_edge_functions). grep 'attribution-calculator' em src/ e supabase/functions (fora dela) = 0. useAttribution.ts:61 chama a RPC compute_attribution direto.
- **O que falta:** Remover a edge ou passar o front a usá-la.
- **Relatório de hoje:** JÁ NO RELATÓRIO MARK-065 / EDGE-075
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Colunas do lead scoring prometidas não existem (decay_applied_at, computed_at, breakdown); a constraint só aceita o vocabulário antigo
- **Fonte:** .lovable/memory/features/lead-scoring-server-side.md:9-10,33 · grupo lovable-features-3
- **Módulo/camada:** IA/Comportamental · banco-coluna
- **Situação:** parcial
- **Evidência:** information_schema: lead_scores não tem computed_at nem decay_applied_at (tem calculated_at e last_calculated_at), e lead_score_history não tem breakdown (tem factors). useLeadScoring.ts:64,136 usa aliases (computed_at:calculated_at, breakdown:factors). lead_scores_grade_check aceita só cold/warm/hot/on_fire. A conversão A-D é feita em _shared/lead-score-contract.ts:4-12, e não pelo CHECK aceitando os dois esquemas, como diz o plano. Nenhum lugar registra quando o decay foi aplicado.
- **O que falta:** Atualizar a memória/doc para o contrato real. Se a auditoria de decay importar, gravar o timestamp do decay em factors ou numa coluna.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-037 / MARK-105 (a ausência de decay_applied_at é NOVO)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Knowledge Export: 3 das 10 categorias vazias e conteúdo estático desatualizado (inclui HANDOFF.md)
- **Fonte:** .lovable/memory/features/knowledge-export-system.md:7,12-14 · grupo lovable-features-3
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** parcial
- **Evidência:** AdminKnowledgeExport.tsx:23-34 declara 10 categorias, mas as 22 seções (:54-180) usam só 7: ux, integration e auth têm 0 seções. O conteúdo é literal no arquivo (423 linhas, acima do limite de 400 do AGENTS.md). HANDOFF.md:3-4 diz 'Última atualização: 2026-04-15', 'Edge Functions: 30' e 'Vite 5'; a produção tem 156 edges deployadas e a stack é Vite 6.
- **O que falta:** Gerar as seções a partir de fonte viva ou remover as categorias vazias. Atualizar ou aposentar o HANDOFF.md.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-268 / INFR-158 (categorias vazias e HANDOFF desatualizado são NOVO)
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-033 · [baixo] Páginas públicas (/lp, /f, /lm) buscam dados com useEffect em vez de TanStack Query
- **Fonte:** .lovable/memory/features/landing-pages-module.md:10 · grupo lovable-features-3
- **Módulo/camada:** Marketing/Automação · UI
- **Situação:** parcial
- **Evidência:** PublicLandingPage.tsx:56-90 (async dentro de useEffect com supabase.from('landing_pages')), PublicForm.tsx:18-27 e PublicLeadMagnet.tsx:26-35, o que fere a regra do AGENTS.md ('TanStack Query para dados, sem useEffect para fetch').
- **O que falta:** Migrar para useQuery (com estado de erro/loading) nas 3 páginas públicas.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Edge health-aggregate órfã (sem chamador) e protegida por JWT, ao contrário do 'endpoint público' declarado
- **Fonte:** .lovable/memory/features/ux-rodada-i-polimento-profundo.md:9; ux-rodada-k-observabilidade-integracoes.md:27 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · edge
- **Situação:** codigo_morto
- **Evidência:** grep 'health-aggregate' em src/, supabase/ (fora da própria pasta), scripts/, e2e/, .github = 0. health-aggregate/index.ts:173 exige withAuth; deploy v22 verify_jwt=true. Sem cron.
- **O que falta:** Remover a edge ou ligá-la a um consumidor (monitoramento externo).
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-093 / EDGE-014
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] /admin/error-logs sem o filtro de fonte 'Todos / Erros / Performance'
- **Fonte:** .lovable/memory/features/ux-rodada-g-observabilidade.md:16-19 · grupo lovable-features-5
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** parcial
- **Evidência:** src/pages/admin/ErrorLogs.tsx:26-34 filtra só por severidade e texto; nenhuma referência a 'Performance'/web-vitals. Prod: error_logs 25.235 linhas, 7.350 com '[Web Vital]' (último 2026-12-01) — o envio (useWebVitals.ts:44-57, montado em AppRoutes.tsx:62) funciona.
- **O que falta:** Filtro por fonte (web-vitals vs erros) no painel e, idealmente, amostras agregadas fora de error_logs.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-228
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Memória mem://standards/performance-budget citada mas inexistente
- **Fonte:** .lovable/memory/features/ux-rodada-e-confiabilidade.md:12 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · doc
- **Situação:** nao_iniciado
- **Evidência:** ls .lovable/memory/standards/ = só accessibility-wcag-aa.md. O script scripts/check-bundle-size.mjs:24-25 (350/500 KB) existe e roda no CI (ci.yml:201-202).
- **O que falta:** Criar a memória ou corrigir a referência.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-227
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-036 · [baixo] Atalhos contextuais prometidos (Pipeline J/K, Inbox R) não registrados no registry
- **Fonte:** .lovable/memory/features/ux-rodada-i-polimento-profundo.md:7 · grupo lovable-features-5
- **Módulo/camada:** Pipeline/Deals · UI
- **Situação:** parcial
- **Evidência:** src/lib/keyboardShortcutRegistry.ts existe e é usado em useFicha360FilterShortcuts.ts e SentimentDistributionChart.tsx; grep 'Shortcut' em src/pages/Pipeline.tsx e src/pages/Inbox.tsx = 0 (J/K só aparece no comentário de exemplo :8 do registry).
- **O que falta:** Registrar J/K no Pipeline e R no Inbox via useScopedShortcut, ou retirar a promessa.
- **Relatório de hoje:** NOVO (FRON-025 dá o registry como implementado sem checar J/K/R)
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-037 · [baixo] Validação Zod 'por tool' no mcp-server não existe (só o envelope JSON-RPC)
- **Fonte:** .lovable/memory/features/ux-rodada-m-federacao-dx.md:24 · grupo lovable-features-5
- **Módulo/camada:** Integrações · edge
- **Situação:** parcial
- **Evidência:** mcp-server/index.ts:15-22 tem JsonRpcSchema e ToolsCallSchema; os argumentos de cada tool são coeridos com String()/Number() em :40-130 (ex.: :88 String(args.stage), :89 String(args.deal_id)), sem schema Zod por tool.
- **O que falta:** Schemas Zod por tool (deal_id uuid, stage enum, etc.) com erro 400 JSON-RPC.
- **Relatório de hoje:** NOVO (EDGE-189 cobre só o Zod JSON-RPC)
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-038 · [baixo] Template de webhook Bitrix24 (ONCRMLEADADD) e snippet 'Bitrix24 outbound' na UI de Conexões
- **Fonte:** .lovable/memory/features/ux-rodada-m-federacao-dx.md:12-19 · grupo lovable-features-5
- **Módulo/camada:** Integrações · UI
- **Situação:** codigo_morto · ligado ao Bitrix (descomissionar)
- **Evidência:** src/components/admin/conexoes/webhookTemplates.ts:21 id 'bitrix24-lead'; WebhookSnippetsSheet.tsx:16 e :91 snippet Bitrix24 Outbound. Bitrix24 está saindo do ecossistema (decisão do dono 28/11/2026).
- **O que falta:** Descomissionar: remover o preset e o snippet Bitrix24 (não é pendência de implementação).
- **Relatório de hoje:** NOVO (EDGE-022 cita 'Bitrix24 outbound' entre integrações sem código)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Auditoria WCAG AA restrita: teste axe cobre só 4 primitivas, sem páginas, sem jsx-a11y
- **Fonte:** .lovable/memory/features/ux-rodada-h-accessibility.md:9-10; ux-rodada-i-polimento-profundo.md:6 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** parcial
- **Evidência:** src/test/a11y/critical-components.test.tsx (Button/Badge/EmptyState/Form) entra no vitest (vitest.config.ts:19-24) e no CI; SkipNav e RouteAnnouncer montados (src/components/navigation/*). Sem axe em e2e nem regras jsx-a11y.
- **O que falta:** axe nas páginas principais via Playwright e jsx-a11y no ESLint.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-090 (gate: INFR-134)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Component Gallery /admin/component-gallery sem entrada na navegação
- **Fonte:** .lovable/memory/features/ux-rodada-h-accessibility.md:11; ux-rodada-i-polimento-profundo.md:8 · grupo lovable-features-5
- **Módulo/camada:** Admin/Segurança/LGPD · UI
- **Situação:** parcial
- **Evidência:** Rota em src/app/AppRoutes.tsx:150 e abas external/bulk em src/pages/admin/ComponentGallery.tsx:51-52; nenhum link no AdminSidebar.
- **O que falta:** Adicionar o link no menu admin (ou assumir acesso só por URL).
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-141
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Política 'novos CRITICAL/HIGH do linter corrigidos imediatamente' sem gate no CI
- **Fonte:** .lovable/memory/features/ux-rodada-f-hardening.md:8 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** parcial
- **Evidência:** .lovable/memory/architecture/security/linter-baseline.md existe; nenhum workflow roda o linter de banco (relatório: grep em .github/workflows vazio; scripts/check-backend-linter-baseline.mjs não é chamado).
- **O que falta:** Rodar o linter Supabase no CI contra o baseline.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-055 / SEGU-148
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] ADR-010 com número duplicado (010-excellence-sustained-rodada-g e 010-zod-validation-strategy)
- **Fonte:** .lovable/memory/features/ux-rodada-g-observabilidade.md:22-23 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · doc
- **Situação:** implementado_com_falha
- **Evidência:** ls docs/adr: 010-excellence-sustained-rodada-g.md e 010-zod-validation-strategy.md.
- **O que falta:** Renumerar e atualizar o índice de ADRs.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-095
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] docs/ARCHITECTURE.md desatualizado quanto a error-logs/telemetria
- **Fonte:** .lovable/memory/features/ux-rodada-g-observabilidade.md:22 · grupo lovable-features-5
- **Módulo/camada:** Infra/CI/DR · doc
- **Situação:** implementado_com_falha
- **Evidência:** Arquivo existe; relatório confirma docs/ARCHITECTURE.md:62,77 descrevendo /admin/error-logs como painel de telemetria e sem /admin/telemetria.
- **O que falta:** Atualizar a tabela de rotas e a seção de observabilidade.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-086
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Benchmarks de RevOps sem exclusão
- **Fonte:** .lovable/memory/features/revops-dashboard.md:9 · grupo lovable-features-4
- **Módulo/camada:** RevOps/Forecast/CS/ABM · front-hook
- **Situação:** parcial
- **Evidência:** src/hooks/useRevOps.ts só exporta useRevOpsBenchmarks/useUpsertBenchmark; revops_benchmarks tem policy DELETE e 0 linhas.
- **O que falta:** Mutation de delete e botão em BenchmarkConfigForm.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-175
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] seed_playbook_defaults sem chamador: biblioteca nasce vazia
- **Fonte:** .lovable/memory/features/sales-playbooks-battle-cards.md:14 · grupo lovable-features-4
- **Módulo/camada:** Pipeline/Deals · banco-função
- **Situação:** codigo_morto
- **Evidência:** Função existe em produção (SECURITY DEFINER, sem EXECUTE para authenticated); nenhuma função/trigger do banco nem código em src/ ou supabase/functions a chama. sales_playbooks=0 e battle_cards=0.
- **O que falta:** Chamar o seed no primeiro acesso do usuário ou removê-la.
- **Relatório de hoje:** JÁ EM A4_banco Apêndice B (funções sem chamador)
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Playbooks nunca usados em produção (geração IA e recomendação sem registros)
- **Fonte:** .lovable/memory/features/sales-playbooks-battle-cards.md:17-18 · grupo lovable-features-4
- **Módulo/camada:** Pipeline/Deals · edge
- **Situação:** nao_verificavel
- **Evidência:** playbook-generator v23 e playbook-recommender v23 ACTIVE; sales_playbooks=0, battle_cards=0, playbook_usage_log=0. playbook-generator/index.ts:80-98 lê DEEPSEEK_API_KEY e chama ai.gateway.lovable.dev com model google/gemini-3-flash-preview (reescrito para OpenRouter em _shared/fetch-utils); sem invocação real não dá para confirmar a geração.
- **O que falta:** Executar uma geração real e confirmar gravação em sales_playbooks; validar chave/modelo.
- **Relatório de hoje:** JÁ EM A3_edges (playbook-generator 'nunca rodou')
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] PlaybookSuggestionDrawer só no DealDetailDrawer, não na ficha do contato
- **Fonte:** .lovable/memory/features/sales-playbooks-battle-cards.md:28 · grupo lovable-features-4
- **Módulo/camada:** Pipeline/Deals · UI
- **Situação:** parcial
- **Evidência:** grep PlaybookSuggestionDrawer: só src/components/pipeline/DealDetailDrawer.tsx; ausente em ContatoDetalhe.
- **O que falta:** Montar o drawer na ficha do contato.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-042
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Pesquisa NPS: canais sms e in_app prometidos não existem
- **Fonte:** .lovable/memory/features/nps-csat-module.md:10 · grupo lovable-features-4
- **Módulo/camada:** Marketing/Automação · UI
- **Situação:** parcial
- **Evidência:** src/components/nps/SendSurveyDialog.tsx:127-128 só oferece Email e WhatsApp; send-survey trata só e-mail e WhatsApp.
- **O que falta:** Canal SMS (depende do provedor) e in_app, ou retirar a promessa.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-053 / MARK-084
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] NPS/CSAT nunca usado em produção (csat_surveys vazia)
- **Fonte:** .lovable/memory/features/nps-csat-module.md:6 · grupo lovable-features-4
- **Módulo/camada:** Marketing/Automação · banco-tabela
- **Situação:** nao_verificavel
- **Evidência:** SELECT count(*) FROM csat_surveys = 0 (produção, 2026-12-05); send-survey v4 ACTIVE sem uso. Código, rota /nps (AppRoutes.tsx:129) e sidebar (AppSidebar.tsx:58) estão ligados; link público via RPCs get_public_csat_survey/submit_public_csat_survey (anon EXECUTE).
- **O que falta:** Envio real ponta a ponta (criar, link /survey/:token, resposta) e E2E dedicada.
- **Relatório de hoje:** JÁ EM A3_edges (send-survey 'nunca rodou') / JÁ NO RELATÓRIO INFR-303
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] TechTooltip e VersionBadge órfãos
- **Fonte:** .lovable/memory/features/technical-documentation-system.md:8,10 · grupo lovable-features-4
- **Módulo/camada:** Infra/CI/DR · UI
- **Situação:** codigo_morto
- **Evidência:** grep TechTooltip/VersionBadge em src: só os próprios arquivos em src/components/docs/; nenhum import.
- **O que falta:** Usar ou apagar.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-279
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] /admin/docs com conteúdo estático e exemplos que contrariam o AGENTS.md
- **Fonte:** .lovable/memory/features/technical-documentation-system.md:7 · grupo lovable-features-4
- **Módulo/camada:** Infra/CI/DR · UI
- **Situação:** implementado_com_falha
- **Evidência:** src/pages/DocsPage.tsx:23 CATEGORIES fixas; :96-101 ensina import de esm.sh e corsHeaders manual. Rota AppRoutes.tsx:212 com <Admin>.
- **O que falta:** Corrigir exemplos (npm:, withAuth, CORS scoped) e derivar de docs/.
- **Relatório de hoje:** JÁ NO RELATÓRIO FRON-269 / INFR-158
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] ARCHITECTURE.md duplicado (raiz e docs/) e desatualizado
- **Fonte:** .lovable/memory/features/technical-documentation-system.md:6 · grupo lovable-features-4
- **Módulo/camada:** Infra/CI/DR · doc
- **Situação:** implementado_com_falha
- **Evidência:** ARCHITECTURE.md:13 'Vite 5'; :18 'Lovable Cloud (Supabase)'; também existe docs/ARCHITECTURE.md. Projeto usa Vite 6.
- **O que falta:** Eleger um único arquivo e atualizar stack e diagrama.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-083 / INFR-084
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Alertas Prometheus de plano de RPC fora da pasta de regras; exporter sem evidência de execução
- **Fonte:** .lovable/memory/features/rpc-plan-snapshots.md:17-19; rpc-plan-diff-visual.md:11 · grupo lovable-features-4
- **Módulo/camada:** Infra/CI/DR · CI
- **Situação:** nao_verificavel
- **Evidência:** RpcPlanRegression/RpcPlanExporterMissing/RpcPlanChurn só em scripts/monitoring/rpc-perf-alerts.yml:71,86,101; monitoring/prometheus/rules/ tem só db-guards.yml e slo-burn-rate.yml. Não dá para confirmar daqui que rpc-plan-exporter.sh roda em algum host.
- **O que falta:** Mover as regras para monitoring/prometheus/rules e confirmar o exporter rodando.
- **Relatório de hoje:** JÁ NO RELATÓRIO INFR-284
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Captura de plano por degradação nunca disparou
- **Fonte:** .lovable/memory/features/rpc-plan-snapshots.md:10 · grupo lovable-features-4
- **Módulo/camada:** Infra/CI/DR · cron
- **Situação:** parcial
- **Evidência:** cron capture-degraded-rpc-plans */15 com 704 execuções OK em 14d, mas rpc_plan_snapshots tem 5 linhas e nenhuma com reason 'degradation' (só 'scheduled'/'baseline'); depende de get_slow_rpc_trend(is_degraded).
- **O que falta:** Garantir amostras em rpc_perf_samples para o ramo de degradação funcionar.
- **Relatório de hoje:** JÁ NO RELATÓRIO BANC-161
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Centro de notificações: 2 das 3 fontes vazias e NPS 'pending' incluído
- **Fonte:** .lovable/memory/features/unified-notifications-center.md:6 · grupo lovable-features-4
- **Módulo/camada:** Admin/Segurança/LGPD · front-hook
- **Situação:** parcial
- **Evidência:** src/hooks/useUnifiedNotifications.ts:31-47 lê alerts, churn_risk_scores e csat_surveys; produção: alerts=3, churn_risk_scores=0, csat_surveys=0. :46-47 inclui status 'pending' além de 'sent'.
- **O que falta:** Gerador servidor de alerts/churn e alinhar filtro de NPS.
- **Relatório de hoje:** JÁ NO RELATÓRIO VEND-077 / MARK-107
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-041 · [baixo] Touchpoint Sequence Analysis sem dados para operar (card sempre em empty state)
- **Fonte:** .lovable/memory/features/touchpoint-sequence-analysis.md:6 · grupo lovable-features-4
- **Módulo/camada:** IA/Comportamental · front-hook
- **Situação:** nao_verificavel
- **Evidência:** Card montado em src/components/dashboard/tabs/IntelligenceTab.tsx e hook conforme plano (useTouchpointSequences.ts:68-190). Mas interactions nos últimos 180d = 0 para todos os usuários e deals locais fechados = 0; os deals vêm do banco externo via queryExternalData (não consultável daqui).
- **O que falta:** Confirmar deals fechados no banco externo; sem interações recentes o recurso não produz resultado.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-042 · [baixo] Densidade global quase sem efeito: só 2 componentes marcados e as classes não batem com o CSS
- **Fonte:** .lovable/memory/features/ux-rodada-a-quick-wins.md:26-31 · grupo lovable-features-4
- **Módulo/camada:** Infra/CI/DR · UI
- **Situação:** implementado_com_falha
- **Evidência:** src/index.css:1205-1212 só atua em [data-density-aware] com p-3/p-4/gap-3/gap-4/space-y-*; data-density-aware só em SavedViewsBar.tsx:66 (classe gap-2, sem regra) e DailyBriefingCard.tsx:155 (sem p-/gap- no nó). O toggle do Header (Header.tsx:101) troca a classe no html mas nada visível muda.
- **O que falta:** Marcar contêineres principais com data-density-aware ou ligar a densidade a tokens globais.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### FNC-043 · [baixo] lib/celebrate: tipos deal-won, goal-reached, streak e level-up nunca acionados
- **Fonte:** .lovable/memory/features/ux-rodada-a-quick-wins.md:23-24 · grupo lovable-features-4
- **Módulo/camada:** Pipeline/Deals · UI
- **Situação:** parcial
- **Evidência:** src/lib/celebrate.ts:7,18-22 define 5 tipos; único importador é OnboardingChecklist.tsx:23 (milestone). Nenhum ponto do pipeline/metas chama celebrate com 'deal-won' ou 'goal-reached'.
- **O que falta:** Acionar 'deal-won' ao ganhar deal e 'goal-reached' ao bater meta, ou retirar os tipos.
- **Relatório de hoje:** NOVO
- **Verificação:** verificado pelo extrator (sem contestação)

### (já no RELATORIO) · [baixo] Policies e CHECKs duplicados em csat_surveys e sms_campaign_recipients
- **Fonte:** .lovable/memory/features/nps-public-survey-link.md:7; sms-marketing-module.md:7 · grupo lovable-features-4
- **Módulo/camada:** Admin/Segurança/LGPD · RLS
- **Situação:** implementado_com_falha
- **Evidência:** pg_policy: csat_surveys tem 6 policies (2 ALL owner + 4 por comando sobrepostas); sms_campaign_recipients tem 8 (4 por user_id e 4 via subquery na campanha). pg_constraint csat_surveys: nps_contract_check=nps_score_check, ces_contract_check=ces_score_check, type_contract_check=survey_type_check.
- **O que falta:** Remover policies/CHECKs redundantes.
- **Relatório de hoje:** JÁ EM A4-018 (SEGU-111/SEGU-112)
- **Verificação:** verificado pelo extrator (sem contestação)

