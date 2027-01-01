# 11 · GLOSSÁRIO, DADOS DE REFERÊNCIA E LACUNAS

> Gerado automaticamente por AI Context Sync v1.3.2 · commit `e2a36c1d87` · branch `main` · 2027-01-01 12:47 UTC
> Não edite à mão — regras humanas vão em `manual/`.

## Glossário do domínio (entidades do sistema)

| Termo | Significado / valores | Tamanho | Origem |
|---|---|---|---|
| `_dormant.alertas_inativacao` | _(sem COMMENT ON TABLE — significado não documentado)_ | 21 colunas | migration |
| `_dormant.deals` | _(sem COMMENT ON TABLE — significado não documentado)_ | 37 colunas | migration |
| `_dormant.inactivity_alerts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 22 colunas | migration |
| `_dormant.notifications` | _(sem COMMENT ON TABLE — significado não documentado)_ | 30 colunas | migration |
| `_fk_orphans` | _(sem COMMENT ON TABLE — significado não documentado)_ | 4 colunas | migration |
| `_migration_cdc_checkpoint` | _(sem COMMENT ON TABLE — significado não documentado)_ | 2 colunas | migration |
| `_migration_schema_snapshot` | _(sem COMMENT ON TABLE — significado não documentado)_ | 3 colunas | migration |
| `_seq_gap_report` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `_stg_pac_nums` | Staging de carga de numeros PAC. RLS ligada sem policy (nega tudo) e sem grant para anon/authenticated (SEGU-034). | 2 colunas | migration |
| `abm_account_plans` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `abm_accounts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `abm_buying_committee` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `abm_campaigns` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `abm_whitespace_opportunities` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `access_blocked_log` | SINGU: Log append-only de bloqueios de acesso (brute force, IP, geo, device). Base para dashboards de segurança. | 16 colunas | migration |
| `access_denied_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `access_security_settings` | SINGU: Config de segurança por usuário (MFA, IP whitelist, device trust, password policy, brute force thresholds). | 19 colunas | migration |
| `acesso_auditoria` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `acesso_delegacao` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `acesso_papeis` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `acesso_usuario` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `achievements` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `active_power_ups` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `active_sessions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `activities` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `activity_feed` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `activity_goals` | Meta diaria de atividade por canal; os canais sao os valores do enum activity_type. | 9 colunas | migration |
| `ai_chat_messages` | SINGU: Mensagens do Ask CRM Chat. Role user/assistant/system/tool. Mensagens assistant podem carregar generated_sql + query_result para auditoria. | 13 colunas | migration |
| `ai_chat_threads` | SINGU: Threads do Ask CRM Chat (IA flutuante para consultar dados em linguagem natural via SQL gerado). Cada thread mantém contexto. | 14 colunas | migration |
| `ai_gateway_budget` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `ai_gateway_metrics` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `ai_recommendation_audit_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `ai_recommendation_audit_logs_v2` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `ai_recommendation_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `ai_tone_preferences` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `alert_rules` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `alerts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `applied_objection_responses` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `asia_upload_mapping` | Rastreia requisições pg_net para upload de imagens Asia Import ao Cloudflare Images | 8 colunas | migration |
| `attribution_models_cache` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `attribution_touchpoints` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `audit_log` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `automation_executions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `automation_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `automation_rules` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `automations` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `available_spins` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `badges` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `battle_cards` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `battle_participants` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `behavioral_insight_feedback` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `behavioral_profile_regen_queue` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `bitrix24_sync_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `blocked_ips` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `brain_dominance_analysis` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `cadastro_triagem` | Funil de entrada: papel e empresa de cada contato que chegou sozinho pelo Zapp ou Hello. | 17 colunas | migration |
| `cadence_enrollments` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `cadence_steps` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `cadence_tasks` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `cadences` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `calendar_events` | _(sem COMMENT ON TABLE — significado não documentado)_ | 18 colunas | migration |
| `call_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `campaign_members` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `campaign_recipients` | SINGU: Destinatários individuais de email_campaigns com tracking granular (opens, clicks, bounces). | 19 colunas | migration |
| `campaigns` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `canned_responses` | SINGU: Respostas prontas/templates curtos acessíveis por shortcut (/ola, /encerrar, etc). is_shared=true para disponibilizar ao time. | 12 colunas | migration |
| `carrier_evaluations` | Avaliações de transportadoras (append-only). 5 critérios: pontualidade, conservação, preço_frete, rastreamento, cobertura. Notas 1-5. | 13 colunas | migration |
| `carrier_homologations` | Histórico de homologação de transportadoras. Homologador: Logística (Thiago id=80). Status via enum carrier_homologation_status. | 12 colunas | migration |
| `carrier_pracas` | Pracas (cidades atendidas) da transportadora. Fonte da verdade: carriers.cidades_atendidas e  | 14 colunas | migration |
| `carrier_qualification_config` | Segmentos de classificação de transportadoras (Excelente a Crítico) com faixas de score e ações recomendadas | 13 colunas | migration |
| `carrier_score_history` | Histórico de evolução do score de transportadoras. Append-only, 1 registro por recálculo. | 17 colunas | migration |
| `carrier_scores` | Score consolidado de transportadoras (1 registro por carrier). Recalculado via trigger após cada avaliação. | 17 colunas | migration |
| `carriers` | Transportadoras vinculadas a companies (1:1 via company_id UNIQUE). 112 registros. Campos de qualificação: homologado, data_homologacao, score_geral (caches atualizados por triggers). Homologação: Logística (Thiago id=80). 5 critérios: pontualidade(30%), conservação(25%), preço_frete(20%), cobertura(15%), rastreamento(10%). | 19 colunas | migration |
| `carteira_alertas` | Marcos de alerta já emitidos por cliente: SAIDA (90/60/30/15 dias, referencia = data de saída) e  | 9 colunas | migration |
| `carteira_pesquisas_existencia` | Auditoria da pesquisa de existência de empresa (quem, quando, termo, veredito). Escrita só pela RPC  | 8 colunas | migration |
| `carteira_protecoes` | 20 empresas protegidas por vendedor (dono, 06/12/2026). Proteção de 6 meses; uma vez por ciclo de compra.  | 11 colunas | migration |
| `category_metrics` | Participacao percentual de cada categoria de public.sales por dia. | 5 colunas | migration |
| `challenge_progress` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `chat_conversations` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `chat_messages` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `chave_mestra_alvo` | Declaração deste sistema (E039): qual tabela local é qual entidade do ecossistema. Só esta tabela muda de repo para repo. | 3 colunas | migration |
| `chave_mestra_registro` | Catálogo das chaves do dono (E039). Uma linha por entidade do ecossistema: qual coluna leva a chave, de que tipo e de qual sistema-dono. | 6 colunas | migration |
| `churn_predictions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 18 colunas | migration |
| `churn_risk_factors` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `churn_risk_scores` | SINGU: Histórico de scores de risco de churn (análise local, 5 fatores). Espelha feature churn-risk-detection das memories. is_current=true para score atual. | 15 colunas | migration |
| `cidades` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `circuit_breaker_events` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `city_whitelist` | SINGU: Cidades permitidas (mais granular que country). Para ambientes corporativos restritos. | 8 colunas | migration |
| `client_portfolio` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `client_values` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `clients` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `closing_moment_analysis` | _(sem COMMENT ON TABLE — significado não documentado)_ | 26 colunas | migration |
| `closing_score_config` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `cnaes` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `cnpj_cache` | _(sem COMMENT ON TABLE — significado não documentado)_ | 22 colunas | migration |
| `coaching_scorecards` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `cognitive_bias_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `collectible_badges` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `commission_rules` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `commissions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `communication_preferences` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `companies` | _(sem COMMENT ON TABLE — significado não documentado)_ | 35 colunas | migration |
| `company_addresses` | _(sem COMMENT ON TABLE — significado não documentado)_ | 24 colunas | migration |
| `company_cadences` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `company_cnaes` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `company_emails` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `company_phones` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `company_regime_tributario` | Regime tributario da empresa por ANO-BASE (MEI, Simples Nacional, Lucro Presumido, Lucro Real,  | 12 colunas | migration |
| `company_rfm_scores` | _(sem COMMENT ON TABLE — significado não documentado)_ | 18 colunas | migration |
| `company_roles` | Papéis da empresa por período. Uma empresa pode ter vários abertos ao mesmo tempo. Encerrar grava encerrado_em; não se apaga. | 9 colunas | migration |
| `company_social_media` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `company_stakeholder_map` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `company_territories` | _(sem COMMENT ON TABLE — significado não documentado)_ | 4 colunas | migration |
| `compatibility_alerts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `compatibility_settings` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `competitive_chat_messages` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `competitive_losses` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `competitive_seasons` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `competitors` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `config_regras_negocio` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `connection_anomalies` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `connection_configs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `connection_quotas` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `connection_test_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `connector_log` | Log de cada chamada do evolution-bitrix-connector. Preexistia como referência sem tabela criada — agora existe e dispara trigger que popula zapp_history. | 13 colunas | migration |
| `contact_addresses` | _(sem COMMENT ON TABLE — significado não documentado)_ | 25 colunas | migration |
| `contact_analytical_profile_versions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `contact_analytical_profiles` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_automation_settings` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `contact_behavior` | _(sem COMMENT ON TABLE — significado não documentado)_ | 20 colunas | migration |
| `contact_business_context` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_cadence` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `contact_cadence_audit` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_communication_style` | _(sem COMMENT ON TABLE — significado não documentado)_ | 20 colunas | migration |
| `contact_decision_making` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_education` | Formacao academica do contato (multipla). Guarda a fonte e a data do dado (linkedin/importacao/manual). | 15 colunas | migration |
| `contact_emails` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `contact_eq_scores` | Scores de Inteligência Emocional (EQ) dos contatos - 4 pilares de Goleman | 25 colunas | migration |
| `contact_family_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `contact_influence` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `contact_metaprograms` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `contact_next_actions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `contact_notes` | ZAPP WEB: Notas rápidas de contato. Criadas pelo painel Contact 360° durante atendimento. FK contacts(id). | 9 colunas | migration |
| `contact_objection_scripts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_personality` | _(sem COMMENT ON TABLE — significado não documentado)_ | 21 colunas | migration |
| `contact_phones` | _(sem COMMENT ON TABLE — significado não documentado)_ | 18 colunas | migration |
| `contact_predictive_roadmap` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_preferences` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `contact_preferences_audit` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_professional_history` | Historico profissional do contato (multiplas empresas/cargos). Guarda a fonte e a data do dado. | 15 colunas | migration |
| `contact_rapport_strategy` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `contact_relatives` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `contact_relatives_audit` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_report_overrides` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `contact_sensitive_personal_data` | Dado pessoal sensivel do contato (LGPD art. 11). Hoje: religiao. Tabela separada de contacts para nao  | 12 colunas | migration |
| `contact_social_media` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `contact_time_analysis` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_time_analysis_audit` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `contact_trigger_preferences` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `contact_values` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `contacts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 41 colunas | migration |
| `contato_fusoes` | Junção de cadastro pendente: quem ficou, quem foi arquivado, o que mudou de lugar (tabela, coluna, chave, ids), o que não pôde mudar, como estavam os leads e o que se decidiu sobre o pedido de saída. Só o banco escreve. | 19 colunas | migration |
| `contato_nao_contatar` | Pedidos para não receber contato comercial, com data e origem. "valendo" e "a_confirmar" seguram o envio automático. Mensagem de pedido em andamento continua. Nada se apaga. | 9 colunas | migration |
| `contratos_produzidos` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `conversation_analyses` | _(sem COMMENT ON TABLE — significado não documentado)_ | 23 colunas | migration |
| `conversation_topics_catalog` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `conversational_search_cache` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `coop_sistemas` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `cooperativa_indicadores_ifdata` | Bureau de cooperativas: numeros oficiais do Banco Central (IF.data) por data-base trimestral.  | 19 colunas | migration |
| `crm_alerts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `crm_automation_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `crm_automation_reprocess_queue` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `crm_cadence_rules` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `crm_consent_audit_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `crm_metric_overrides` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `crm_objection_intelligence` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `crm_relationship_audit_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `cron_secrets` | _(sem COMMENT ON TABLE — significado não documentado)_ | 4 colunas | migration |
| `cs_accounts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `cs_health_signals` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `cs_nps_responses` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `cs_qbrs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `cs_renewals` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `csat_surveys` | SINGU: Pesquisas de satisfação (CSAT 1-5, NPS 0-10, CES 1-7). Vinculadas opcionalmente a ticket/contact/company. | 16 colunas | migration |
| `custom_field_values` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `custom_fields` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `custom_reports` | Relatórios personalizados (save_custom_report / get_available_reports / run_custom_report). user_id NULL só por service_role (visível só a admin). | 12 colunas | migration |
| `customer_events` | Todos os eventos do ciclo de vida do cliente | 13 colunas | migration |
| `customer_health_scores` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `customer_ownership_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `customer_purchases` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `customer_quotes` | Resumo de orçamento enviado ao cliente. O documento (itens, PDF) é do Promo Gifts; aqui fica só o vínculo com empresa/contato e o marco, para o histórico de relacionamento. | 15 colunas | migration |
| `customer_rotation_state` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `customer_sdr_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 21 colunas | migration |
| `customer_surveys` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `customers` | _(sem COMMENT ON TABLE — significado não documentado)_ | 38 colunas | migration |
| `daily_challenge_progress` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `daily_challenges` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `daily_metrics` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `daily_streak_achievements` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `dashboard_layouts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `data_quality_audits` | Registro permanente de auditorias de qualidade de dados por sistema cooperativo | 15 colunas | migration |
| `data_retention_policies` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `deal_chat_history` | Perguntas e respostas registradas sobre a venda. | 6 colunas | migration |
| `deal_competitors` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `deal_forecasts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 21 colunas | migration |
| `deal_items` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `deal_outcomes` | Desfecho da venda (won/lost) com motivo. Uma linha por venda. | 7 colunas | migration |
| `deal_room_activities` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `deal_room_comments` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `deal_room_documents` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `deal_room_milestones` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `deal_room_stakeholders` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `deal_rooms` | _(sem COMMENT ON TABLE — significado não documentado)_ | 20 colunas | migration |
| `deal_stage_history` | Trilha de estagio da venda: uma linha por status, com entrada e saida. | 5 colunas | migration |
| `deal_velocity_analysis` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `deals` | _(sem COMMENT ON TABLE — significado não documentado)_ | 26 colunas | migration |
| `decision_criteria` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `demand_forecasts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `device_login_notifications` | SINGU: Notificações enviadas em eventos de login anômalos. Trackeia resposta do usuário (trusted/reported_fraud). | 12 colunas | migration |
| `digest_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 21 colunas | migration |
| `digital_signatures` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `disc_analysis_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 24 colunas | migration |
| `disc_analysis_history_audit` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `disc_approach_recommendations` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `disc_assessments` | SINGU: Avaliações DISC realizadas para contatos | 20 colunas | migration |
| `disc_communication_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `disc_conversion_metrics` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `disc_profile_config` | _(sem COMMENT ON TABLE — significado não documentado)_ | 51 colunas | migration |
| `disc_templates` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `document_signatures` | SINGU: Assinaturas eletrônicas de documentos com multi-signer, ordering, tracking completo (IP, device, location) e métodos variados. | 26 colunas | migration |
| `document_signers` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `document_templates` | SINGU: Templates reutilizáveis de documentos (contratos, propostas, NDAs) com variáveis substituíveis. | 14 colunas | migration |
| `document_views` | SINGU: Rastreamento granular de visualizações de documentos (páginas vistas, duração, downloads, geo). | 17 colunas | migration |
| `documents` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `duplicate_candidates` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `economic_group_members` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `economic_groups` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `email_campaigns` | SINGU: Campanhas de email marketing com Email Builder Visual (blocos), A/B test, agendamento e métricas full-funnel. | 33 colunas | migration |
| `email_finder_results` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `email_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `email_thread_summaries` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `email_tracking_events` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `email_verifications` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `embedding_configs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `emotional_anchors` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `emotional_states_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `emotional_trend_snapshots` | _(sem COMMENT ON TABLE — significado não documentado)_ | 21 colunas | migration |
| `empresa_fusoes` | Junção de cadastros repetidos: quem ficou, quem foi arquivada, retrato das duas antes, o que mudou de lugar (tabela, coluna, chave, ids), os papéis que a junção abriu na que fica e o que não pôde mudar. | 18 colunas | migration |
| `entity_change_logs` | Histórico de alterações por entidade (log_entity_change / get_entity_history / compare_entity_versions). Append-only; escrita só service_role; leitura só admin. user_id sem FK de propósito. | 9 colunas | migration |
| `entity_relationships` | Relacionamentos polimórficos entre Empresa/Pessoa com papel (comprador, gerente, proprietário, ...). | 14 colunas | migration |
| `entity_versions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `eq_analysis_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `eq_assessment_questions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `error_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `estados` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `evento_destinos` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `evento_inbox` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `evento_inbox_erros` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `evento_publicacao_falha` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `evolution_webhook_dlq` | EDGE-190: eventos da Evolution que falharam no processamento, para reexecucao idempotente. | 17 colunas | migration |
| `external_data_audit_log` | _(sem COMMENT ON TABLE — significado não documentado)_ | 7 colunas | migration |
| `favorite_templates` | _(sem COMMENT ON TABLE — significado não documentado)_ | 4 colunas | migration |
| `favorites` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `feature_flags` | _(sem COMMENT ON TABLE — significado não documentado)_ | 6 colunas | migration |
| `feed_comments` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `feed_reactions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 5 colunas | migration |
| `ficha360_conversation_summaries` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `fila_revisao` | Fila genérica de casos duvidosos para a equipe aprovar ou recusar (dono, 25/12/2026). Aprovar NÃO aplica a proposta: só registra a decisão. Ninguém apaga linha. | 10 colunas | migration |
| `follow_up_approvals` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `follow_up_approvals_v2` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `forecast_categories_history` | _(sem COMMENT ON TABLE — significado não documentado)_ | 8 colunas | migration |
| `forecast_periods` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `forecast_quota_settings` | _(sem COMMENT ON TABLE — significado não documentado)_ | 12 colunas | migration |
| `forecast_snapshots` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `form_submissions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `forms` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `geo_allowed_countries` | SINGU: Países permitidos por usuário (ISO 3166-1 alpha-2). Usado se access_security_settings.geo_restriction_enabled=true. | 6 colunas | migration |
| `grupos_economicos` | _(sem COMMENT ON TABLE — significado não documentado)_ | 9 colunas | migration |
| `guardrail_ml_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `handoff_requests` | SINGU: Fila de handoff SDR→Closer com qualificação BANT (Budget/Authority/Need/Timing), SLA de aceite de 4h (configurável) e tracking completo. Estados: pending → accepted/rejected/expired. | 26 colunas | migration |
| `health_alert_settings` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `health_alerts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `hidden_objections` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `icp_data` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `import_jobs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 17 colunas | migration |
| `inactivity_alerts` | _(sem COMMENT ON TABLE — significado não documentado)_ | 16 colunas | migration |
| `incoming_webhook_dlq` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `incoming_webhook_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `incoming_webhook_nonces` | _(sem COMMENT ON TABLE — significado não documentado)_ | 4 colunas | migration |
| `incoming_webhooks` | _(sem COMMENT ON TABLE — significado não documentado)_ | 15 colunas | migration |
| `insights` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `integration_logs` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `integrations` | _(sem COMMENT ON TABLE — significado não documentado)_ | 13 colunas | migration |
| `intent_scores` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `intent_signals` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `intent_tracking_pixels` | _(sem COMMENT ON TABLE — significado não documentado)_ | 10 colunas | migration |
| `interaction_summaries` | _(sem COMMENT ON TABLE — significado não documentado)_ | 11 colunas | migration |
| `interaction_templates` | _(sem COMMENT ON TABLE — significado não documentado)_ | 14 colunas | migration |
| `interactions` | _(sem COMMENT ON TABLE — significado não documentado)_ | 27 colunas | migration |
| … +742 linhas — lista completa em `context.json` | | | |

## Dados de referência (seed — planos, categorias, perfis fixos)

| Tabela | Colunas | Valores | Origem |
|---|---|---|---|
| `feature_flags` | `name, enabled, description, roles` | `( 'dual_write_enabled', false, 'Kill-switch do dual-write-proxy: liga o espelhamento para o banco legado durante o bake. Desligada automaticamente quando a divergencia passa do limite.', '{}' ) on conflict (name) do nothing` | `supabase/migrations/20261204003000_seed_flag_killswitch_dual_write.sql` |
| `sales_playbooks` | `user_id, name, description, scenario, stage_target, content, tags` | `( _user_id, 'Discovery Inicial — SPIN', 'Roteiro estruturado para primeira conversa de descoberta usando framework SPIN (Situation, Problem, Implication, Need-payoff).', 'discovery', 'qualified', jsonb_build_object('sections', jsonb_build_array( jsonb_build_object( 'title', 'Abertura (2 min)', 'type', 'talktrack', 'body', 'Agradeça o tempo, confirme duração da call, defina objetivo conjunto: "Hoje …` | `supabase/migrations/20261205120000_seed_playbooks_no_onboarding.sql` |
| `sales_playbooks` | `user_id, name, description, scenario, stage_target, content, tags` | `( _user_id, 'Demo Personalizada de Alto Impacto', 'Estrutura de demo focada em casos do cliente, não em features.', 'demo', 'demo', jsonb_build_object('sections', jsonb_build_array( jsonb_build_object( 'title', 'Pré-Demo (preparação)', 'type', 'next_steps', 'body', 'Faça lição de casa antes.', 'items', jsonb_build_array( 'Reler notas do discovery', 'Preparar 2-3 cenários espelhando dores citadas', …` | `supabase/migrations/20261205120000_seed_playbooks_no_onboarding.sql` |
| `sales_playbooks` | `user_id, name, description, scenario, content, tags` | `( _user_id, 'Objeção: "Está caro"', 'Roteiro para tratar objeção de preço sem dar desconto reflexo.', 'objection', jsonb_build_object('sections', jsonb_build_array( jsonb_build_object( 'title', 'Não reaja com desconto', 'type', 'talktrack', 'body', 'Antes de qualquer coisa, valide e investigue: "Quando você diz caro, caro comparado a quê?"', 'items', jsonb_build_array() ), jsonb_build_object( 'tit …` | `supabase/migrations/20261205120000_seed_playbooks_no_onboarding.sql` |
| `sales_playbooks` | `user_id, name, description, scenario, stage_target, content, tags` | `( _user_id, 'Fechamento Assumptivo', 'Como conduzir o fechamento assumindo o sim, com técnicas de closing.', 'closing', 'negotiation', jsonb_build_object('sections', jsonb_build_array( jsonb_build_object( 'title', 'Sinais de compra', 'type', 'talktrack', 'body', 'Reconheça quando o cliente já decidiu.', 'items', jsonb_build_array( 'Pergunta sobre implementação ou onboarding', 'Pergunta sobre trein …` | `supabase/migrations/20261205120000_seed_playbooks_no_onboarding.sql` |
| `battle_cards` | `user_id, competitor_name, summary, our_strengths, their_strengths, weaknesses, pricing_comparison, win_themes, landmines, proof_points` | `( _user_id, 'Concorrente Genérico A', 'Player tradicional, foco em grandes contas, processo de venda lento.', jsonb_build_array( jsonb_build_object('title','Implementação rápida','detail','Onboarding em 2 semanas vs 3+ meses deles'), jsonb_build_object('title','Suporte humano','detail','Atendimento dedicado em português 24/7'), jsonb_build_object('title','Preço transparente','detail','Sem custos o …` | `supabase/migrations/20261205120000_seed_playbooks_no_onboarding.sql` |
| `battle_cards` | `user_id, competitor_name, summary, our_strengths, their_strengths, weaknesses, pricing_comparison, win_themes, landmines, proof_points` | `( _user_id, 'Concorrente Low-Cost B', 'Solução barata, foco em SMB, pouca profundidade.', jsonb_build_array( jsonb_build_object('title','Profundidade funcional','detail','Recursos avançados que escalam com a empresa'), jsonb_build_object('title','Confiabilidade enterprise','detail','SLA 99.9%, ISO 27001'), jsonb_build_object('title','Customer Success','detail','CSM dedicado a partir do plano Pro') …` | `supabase/migrations/20261205120000_seed_playbooks_no_onboarding.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(12, 'AC', 'Acre', 'N ', 'Norte', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(27, 'AL', 'Alagoas', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(16, 'AP', 'Amapá', 'N ', 'Norte', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(13, 'AM', 'Amazonas', 'N ', 'Norte', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(29, 'BA', 'Bahia', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(23, 'CE', 'Ceará', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(53, 'DF', 'Distrito Federal', 'CO', 'Centro-Oeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(32, 'ES', 'Espírito Santo', 'SE', 'Sudeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(52, 'GO', 'Goiás', 'CO', 'Centro-Oeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(21, 'MA', 'Maranhão', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(51, 'MT', 'Mato Grosso', 'CO', 'Centro-Oeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(50, 'MS', 'Mato Grosso do Sul', 'CO', 'Centro-Oeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(31, 'MG', 'Minas Gerais', 'SE', 'Sudeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(15, 'PA', 'Pará', 'N ', 'Norte', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(25, 'PB', 'Paraíba', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(41, 'PR', 'Paraná', 'S ', 'Sul', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(26, 'PE', 'Pernambuco', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(22, 'PI', 'Piauí', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(33, 'RJ', 'Rio de Janeiro', 'SE', 'Sudeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(24, 'RN', 'Rio Grande do Norte', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(43, 'RS', 'Rio Grande do Sul', 'S ', 'Sul', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(11, 'RO', 'Rondônia', 'N ', 'Norte', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(14, 'RR', 'Roraima', 'N ', 'Norte', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(42, 'SC', 'Santa Catarina', 'S ', 'Sul', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(35, 'SP', 'São Paulo', 'SE', 'Sudeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(28, 'SE', 'Sergipe', 'NE', 'Nordeste', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `estados` | `ibge_code, uf, nome, regiao_sigla, regiao_nome, created_at` | `(17, 'TO', 'Tocantins', 'N ', 'Norte', '2026-02-14 15:02:49.930784+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200013, 'Acrelândia', 12, 'AC', 'Vale do Acre', 'Rio Branco', 'Rio Branco', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200054, 'Assis Brasil', 12, 'AC', 'Vale do Acre', 'Brasiléia', 'Brasiléia', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200104, 'Brasiléia', 12, 'AC', 'Vale do Acre', 'Brasiléia', 'Brasiléia', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200138, 'Bujari', 12, 'AC', 'Vale do Acre', 'Rio Branco', 'Rio Branco', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200179, 'Capixaba', 12, 'AC', 'Vale do Acre', 'Rio Branco', 'Rio Branco', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200203, 'Cruzeiro do Sul', 12, 'AC', 'Vale do Juruá', 'Cruzeiro do Sul', 'Cruzeiro do Sul', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200252, 'Epitaciolândia', 12, 'AC', 'Vale do Acre', 'Brasiléia', 'Brasiléia', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200302, 'Feijó', 12, 'AC', 'Vale do Juruá', 'Tarauacá', 'Tarauacá', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200328, 'Jordão', 12, 'AC', 'Vale do Juruá', 'Tarauacá', 'Tarauacá', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200336, 'Mâncio Lima', 12, 'AC', 'Vale do Juruá', 'Cruzeiro do Sul', 'Cruzeiro do Sul', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200344, 'Manoel Urbano', 12, 'AC', 'Vale do Acre', 'Sena Madureira', 'Sena Madureira', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200351, 'Marechal Thaumaturgo', 12, 'AC', 'Vale do Juruá', 'Cruzeiro do Sul', 'Cruzeiro do Sul', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200385, 'Plácido de Castro', 12, 'AC', 'Vale do Acre', 'Rio Branco', 'Rio Branco', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200393, 'Porto Walter', 12, 'AC', 'Vale do Juruá', 'Cruzeiro do Sul', 'Cruzeiro do Sul', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200401, 'Rio Branco', 12, 'AC', 'Vale do Acre', 'Rio Branco', 'Rio Branco', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200427, 'Rodrigues Alves', 12, 'AC', 'Vale do Juruá', 'Cruzeiro do Sul', 'Cruzeiro do Sul', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200435, 'Santa Rosa do Purus', 12, 'AC', 'Vale do Acre', 'Sena Madureira', 'Sena Madureira', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200450, 'Senador Guiomard', 12, 'AC', 'Vale do Acre', 'Rio Branco', 'Rio Branco', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200500, 'Sena Madureira', 12, 'AC', 'Vale do Acre', 'Sena Madureira', 'Sena Madureira', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200609, 'Tarauacá', 12, 'AC', 'Vale do Juruá', 'Tarauacá', 'Tarauacá', 'Cruzeiro do Sul', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200708, 'Xapuri', 12, 'AC', 'Vale do Acre', 'Brasiléia', 'Brasiléia', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1200807, 'Porto Acre', 12, 'AC', 'Vale do Acre', 'Rio Branco', 'Rio Branco', 'Rio Branco', NULL, NULL, '2026-02-14 15:03:02.287991+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300029, 'Alvarães', 13, 'AM', 'Centro Amazonense', 'Tefé', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300060, 'Amaturá', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tabatinga', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300086, 'Anamã', 13, 'AM', 'Centro Amazonense', 'Coari', 'Manacapuru', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300102, 'Anori', 13, 'AM', 'Centro Amazonense', 'Coari', 'Coari', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300144, 'Apuí', 13, 'AM', 'Sul Amazonense', 'Madeira', 'Manicoré', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300201, 'Atalaia do Norte', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tabatinga', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300300, 'Autazes', 13, 'AM', 'Centro Amazonense', 'Manaus', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300409, 'Barcelos', 13, 'AM', 'Norte Amazonense', 'Rio Negro', 'São Gabriel da Cachoeira', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300508, 'Barreirinha', 13, 'AM', 'Centro Amazonense', 'Parintins', 'Parintins', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300607, 'Benjamin Constant', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tabatinga', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300631, 'Beruri', 13, 'AM', 'Centro Amazonense', 'Coari', 'Coari', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300680, 'Boa Vista do Ramos', 13, 'AM', 'Centro Amazonense', 'Parintins', 'Parintins', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300706, 'Boca do Acre', 13, 'AM', 'Sul Amazonense', 'Boca do Acre', 'Lábrea', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300805, 'Borba', 13, 'AM', 'Sul Amazonense', 'Madeira', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300839, 'Caapiranga', 13, 'AM', 'Centro Amazonense', 'Coari', 'Manacapuru', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1300904, 'Canutama', 13, 'AM', 'Sul Amazonense', 'Purus', 'Lábrea', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301001, 'Carauari', 13, 'AM', 'Sudoeste Amazonense', 'Juruá', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301100, 'Careiro', 13, 'AM', 'Centro Amazonense', 'Manaus', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301159, 'Careiro da Várzea', 13, 'AM', 'Centro Amazonense', 'Manaus', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301209, 'Coari', 13, 'AM', 'Centro Amazonense', 'Coari', 'Coari', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301308, 'Codajás', 13, 'AM', 'Centro Amazonense', 'Coari', 'Coari', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301407, 'Eirunepé', 13, 'AM', 'Sudoeste Amazonense', 'Juruá', 'Eirunepé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301506, 'Envira', 13, 'AM', 'Sudoeste Amazonense', 'Juruá', 'Eirunepé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301605, 'Fonte Boa', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301654, 'Guajará', 13, 'AM', 'Sudoeste Amazonense', 'Juruá', 'Eirunepé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301704, 'Humaitá', 13, 'AM', 'Sul Amazonense', 'Madeira', 'Manicoré', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301803, 'Ipixuna', 13, 'AM', 'Sudoeste Amazonense', 'Juruá', 'Eirunepé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301852, 'Iranduba', 13, 'AM', 'Centro Amazonense', 'Manaus', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301902, 'Itacoatiara', 13, 'AM', 'Centro Amazonense', 'Itacoatiara', 'Itacoatiara', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1301951, 'Itamarati', 13, 'AM', 'Sudoeste Amazonense', 'Juruá', 'Eirunepé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302009, 'Itapiranga', 13, 'AM', 'Centro Amazonense', 'Itacoatiara', 'Itacoatiara', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302108, 'Japurá', 13, 'AM', 'Norte Amazonense', 'Japurá', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302207, 'Juruá', 13, 'AM', 'Sudoeste Amazonense', 'Juruá', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302306, 'Jutaí', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302405, 'Lábrea', 13, 'AM', 'Sul Amazonense', 'Purus', 'Lábrea', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302504, 'Manacapuru', 13, 'AM', 'Centro Amazonense', 'Manaus', 'Manacapuru', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302553, 'Manaquiri', 13, 'AM', 'Centro Amazonense', 'Manaus', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302603, 'Manaus', 13, 'AM', 'Centro Amazonense', 'Manaus', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302702, 'Manicoré', 13, 'AM', 'Sul Amazonense', 'Madeira', 'Manicoré', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302801, 'Maraã', 13, 'AM', 'Norte Amazonense', 'Japurá', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1302900, 'Maués', 13, 'AM', 'Centro Amazonense', 'Parintins', 'Parintins', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303007, 'Nhamundá', 13, 'AM', 'Centro Amazonense', 'Parintins', 'Parintins', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303106, 'Nova Olinda do Norte', 13, 'AM', 'Centro Amazonense', 'Itacoatiara', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303205, 'Novo Airão', 13, 'AM', 'Norte Amazonense', 'Rio Negro', 'Manacapuru', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303304, 'Novo Aripuanã', 13, 'AM', 'Sul Amazonense', 'Madeira', 'Manicoré', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303403, 'Parintins', 13, 'AM', 'Centro Amazonense', 'Parintins', 'Parintins', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303502, 'Pauini', 13, 'AM', 'Sul Amazonense', 'Boca do Acre', 'Lábrea', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303536, 'Presidente Figueiredo', 13, 'AM', 'Centro Amazonense', 'Rio Preto da Eva', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303569, 'Rio Preto da Eva', 13, 'AM', 'Centro Amazonense', 'Rio Preto da Eva', 'Manaus', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303601, 'Santa Isabel do Rio Negro', 13, 'AM', 'Norte Amazonense', 'Rio Negro', 'São Gabriel da Cachoeira', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303700, 'Santo Antônio do Içá', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tabatinga', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303809, 'São Gabriel da Cachoeira', 13, 'AM', 'Norte Amazonense', 'Rio Negro', 'São Gabriel da Cachoeira', 'Manaus', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303908, 'São Paulo de Olivença', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tabatinga', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1303957, 'São Sebastião do Uatumã', 13, 'AM', 'Centro Amazonense', 'Parintins', 'Itacoatiara', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304005, 'Silves', 13, 'AM', 'Centro Amazonense', 'Itacoatiara', 'Itacoatiara', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304062, 'Tabatinga', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tabatinga', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304104, 'Tapauá', 13, 'AM', 'Sul Amazonense', 'Purus', 'Lábrea', 'Lábrea', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304203, 'Tefé', 13, 'AM', 'Centro Amazonense', 'Tefé', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304237, 'Tonantins', 13, 'AM', 'Sudoeste Amazonense', 'Alto Solimões', 'Tabatinga', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304260, 'Uarini', 13, 'AM', 'Centro Amazonense', 'Tefé', 'Tefé', 'Tefé', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304302, 'Urucará', 13, 'AM', 'Centro Amazonense', 'Parintins', 'Itacoatiara', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1304401, 'Urucurituba', 13, 'AM', 'Centro Amazonense', 'Itacoatiara', 'Itacoatiara', 'Parintins', NULL, NULL, '2026-02-14 15:03:03.665939+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600055, 'Serra do Navio', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Porto Grande', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600105, 'Amapá', 16, 'AP', 'Norte do Amapá', 'Amapá', 'Oiapoque', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600154, 'Pedra Branca do Amapari', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Porto Grande', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600204, 'Calçoene', 16, 'AP', 'Norte do Amapá', 'Oiapoque', 'Oiapoque', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600212, 'Cutias', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Oiapoque', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600238, 'Ferreira Gomes', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Porto Grande', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600253, 'Itaubal', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Macapá', 'Macapá', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600279, 'Laranjal do Jari', 16, 'AP', 'Sul do Amapá', 'Mazagão', 'Laranjal do Jari', 'Macapá', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600303, 'Macapá', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Macapá', 'Macapá', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600402, 'Mazagão', 16, 'AP', 'Sul do Amapá', 'Mazagão', 'Macapá', 'Macapá', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600501, 'Oiapoque', 16, 'AP', 'Norte do Amapá', 'Oiapoque', 'Oiapoque', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600535, 'Porto Grande', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Porto Grande', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600550, 'Pracuúba', 16, 'AP', 'Norte do Amapá', 'Amapá', 'Oiapoque', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600600, 'Santana', 16, 'AP', 'Sul do Amapá', 'Macapá', 'Macapá', 'Macapá', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600709, 'Tartarugalzinho', 16, 'AP', 'Norte do Amapá', 'Amapá', 'Oiapoque', 'Oiapoque - Porto Grande', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1600808, 'Vitória do Jari', 16, 'AP', 'Sul do Amapá', 'Mazagão', 'Laranjal do Jari', 'Macapá', NULL, NULL, '2026-02-14 15:03:05.235638+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500107, 'Abaetetuba', 15, 'PA', 'Nordeste Paraense', 'Cametá', 'Abaetetuba', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500131, 'Abel Figueiredo', 15, 'PA', 'Sudeste Paraense', 'Paragominas', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500206, 'Acará', 15, 'PA', 'Nordeste Paraense', 'Tomé-Açu', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500305, 'Afuá', 15, 'PA', 'Marajó', 'Furos de Breves', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500347, 'Água Azul do Norte', 15, 'PA', 'Sudeste Paraense', 'Parauapebas', 'Xinguara', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500404, 'Alenquer', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Santarém', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500503, 'Almeirim', 15, 'PA', 'Baixo Amazonas', 'Almeirim', 'Almeirim - Porto de Moz', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500602, 'Altamira', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Altamira', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500701, 'Anajás', 15, 'PA', 'Marajó', 'Furos de Breves', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500800, 'Ananindeua', 15, 'PA', 'Metropolitana de Belém', 'Belém', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500859, 'Anapu', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Altamira', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500909, 'Augusto Corrêa', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Bragança', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1500958, 'Aurora do Pará', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Paragominas', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501006, 'Aveiro', 15, 'PA', 'Sudoeste Paraense', 'Itaituba', 'Itaituba', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501105, 'Bagre', 15, 'PA', 'Marajó', 'Portel', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501204, 'Baião', 15, 'PA', 'Nordeste Paraense', 'Cametá', 'Tucuruí', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501253, 'Bannach', 15, 'PA', 'Sudeste Paraense', 'São Félix do Xingu', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501303, 'Barcarena', 15, 'PA', 'Metropolitana de Belém', 'Belém', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501402, 'Belém', 15, 'PA', 'Metropolitana de Belém', 'Belém', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501451, 'Belterra', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Santarém', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501501, 'Benevides', 15, 'PA', 'Metropolitana de Belém', 'Belém', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501576, 'Bom Jesus do Tocantins', 15, 'PA', 'Sudeste Paraense', 'Paragominas', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501600, 'Bonito', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501709, 'Bragança', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Bragança', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501725, 'Brasil Novo', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Altamira', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501758, 'Brejo Grande do Araguaia', 15, 'PA', 'Sudeste Paraense', 'Marabá', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501782, 'Breu Branco', 15, 'PA', 'Sudeste Paraense', 'Tucuruí', 'Tucuruí', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501808, 'Breves', 15, 'PA', 'Marajó', 'Furos de Breves', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501907, 'Bujaru', 15, 'PA', 'Metropolitana de Belém', 'Castanhal', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1501956, 'Cachoeira do Piriá', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Bragança', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502004, 'Cachoeira do Arari', 15, 'PA', 'Marajó', 'Arari', 'Soure-Salvaterra', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502103, 'Cametá', 15, 'PA', 'Nordeste Paraense', 'Cametá', 'Cametá', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502152, 'Canaã dos Carajás', 15, 'PA', 'Sudeste Paraense', 'Parauapebas', 'Parauapebas', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502202, 'Capanema', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502301, 'Capitão Poço', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Capitão Poço', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502400, 'Castanhal', 15, 'PA', 'Metropolitana de Belém', 'Castanhal', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502509, 'Chaves', 15, 'PA', 'Marajó', 'Arari', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502608, 'Colares', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502707, 'Conceição do Araguaia', 15, 'PA', 'Sudeste Paraense', 'Conceição do Araguaia', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502756, 'Concórdia do Pará', 15, 'PA', 'Nordeste Paraense', 'Tomé-Açu', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502764, 'Cumaru do Norte', 15, 'PA', 'Sudeste Paraense', 'São Félix do Xingu', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502772, 'Curionópolis', 15, 'PA', 'Sudeste Paraense', 'Parauapebas', 'Parauapebas', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502806, 'Curralinho', 15, 'PA', 'Marajó', 'Furos de Breves', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502855, 'Curuá', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Oriximiná', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502905, 'Curuçá', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502939, 'Dom Eliseu', 15, 'PA', 'Sudeste Paraense', 'Paragominas', 'Paragominas', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1502954, 'Eldorado do Carajás', 15, 'PA', 'Sudeste Paraense', 'Parauapebas', 'Parauapebas', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503002, 'Faro', 15, 'PA', 'Baixo Amazonas', 'Óbidos', 'Oriximiná', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503044, 'Floresta do Araguaia', 15, 'PA', 'Sudeste Paraense', 'Conceição do Araguaia', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503077, 'Garrafão do Norte', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Capitão Poço', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503093, 'Goianésia do Pará', 15, 'PA', 'Sudeste Paraense', 'Paragominas', 'Tucuruí', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503101, 'Gurupá', 15, 'PA', 'Marajó', 'Portel', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503200, 'Igarapé-Açu', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503309, 'Igarapé-Miri', 15, 'PA', 'Nordeste Paraense', 'Cametá', 'Abaetetuba', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503408, 'Inhangapi', 15, 'PA', 'Metropolitana de Belém', 'Castanhal', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503457, 'Ipixuna do Pará', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Paragominas', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503507, 'Irituia', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503606, 'Itaituba', 15, 'PA', 'Sudoeste Paraense', 'Itaituba', 'Itaituba', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503705, 'Itupiranga', 15, 'PA', 'Sudeste Paraense', 'Tucuruí', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503754, 'Jacareacanga', 15, 'PA', 'Sudoeste Paraense', 'Itaituba', 'Itaituba', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503804, 'Jacundá', 15, 'PA', 'Sudeste Paraense', 'Tucuruí', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1503903, 'Juruti', 15, 'PA', 'Baixo Amazonas', 'Óbidos', 'Oriximiná', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504000, 'Limoeiro do Ajuru', 15, 'PA', 'Nordeste Paraense', 'Cametá', 'Cametá', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504059, 'Mãe do Rio', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Paragominas', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504109, 'Magalhães Barata', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504208, 'Marabá', 15, 'PA', 'Sudeste Paraense', 'Marabá', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504307, 'Maracanã', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504406, 'Marapanim', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504422, 'Marituba', 15, 'PA', 'Metropolitana de Belém', 'Belém', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504455, 'Medicilândia', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Altamira', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504505, 'Melgaço', 15, 'PA', 'Marajó', 'Portel', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504604, 'Mocajuba', 15, 'PA', 'Nordeste Paraense', 'Cametá', 'Cametá', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504703, 'Moju', 15, 'PA', 'Nordeste Paraense', 'Tomé-Açu', 'Abaetetuba', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504752, 'Mojuí dos Campos', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Santarém', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504802, 'Monte Alegre', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Santarém', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504901, 'Muaná', 15, 'PA', 'Marajó', 'Arari', 'Soure-Salvaterra', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504950, 'Nova Esperança do Piriá', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Capitão Poço', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1504976, 'Nova Ipixuna', 15, 'PA', 'Sudeste Paraense', 'Tucuruí', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505007, 'Nova Timboteua', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505031, 'Novo Progresso', 15, 'PA', 'Sudoeste Paraense', 'Itaituba', 'Itaituba', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505064, 'Novo Repartimento', 15, 'PA', 'Sudeste Paraense', 'Tucuruí', 'Tucuruí', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505106, 'Óbidos', 15, 'PA', 'Baixo Amazonas', 'Óbidos', 'Oriximiná', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505205, 'Oeiras do Pará', 15, 'PA', 'Nordeste Paraense', 'Cametá', 'Cametá', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505304, 'Oriximiná', 15, 'PA', 'Baixo Amazonas', 'Óbidos', 'Oriximiná', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505403, 'Ourém', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Capitão Poço', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505437, 'Ourilândia do Norte', 15, 'PA', 'Sudeste Paraense', 'São Félix do Xingu', 'Tucumã - São Félix do Xingu', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505486, 'Pacajá', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Tucuruí', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505494, 'Palestina do Pará', 15, 'PA', 'Sudeste Paraense', 'Marabá', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505502, 'Paragominas', 15, 'PA', 'Sudeste Paraense', 'Paragominas', 'Paragominas', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505536, 'Parauapebas', 15, 'PA', 'Sudeste Paraense', 'Parauapebas', 'Parauapebas', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505551, 'Pau D''Arco', 15, 'PA', 'Sudeste Paraense', 'Redenção', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505601, 'Peixe-Boi', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505635, 'Piçarra', 15, 'PA', 'Sudeste Paraense', 'Redenção', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505650, 'Placas', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Itaituba', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505700, 'Ponta de Pedras', 15, 'PA', 'Marajó', 'Arari', 'Soure-Salvaterra', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505809, 'Portel', 15, 'PA', 'Marajó', 'Portel', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1505908, 'Porto de Moz', 15, 'PA', 'Baixo Amazonas', 'Almeirim', 'Almeirim - Porto de Moz', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506005, 'Prainha', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Santarém', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506104, 'Primavera', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506112, 'Quatipuru', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506138, 'Redenção', 15, 'PA', 'Sudeste Paraense', 'Redenção', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506161, 'Rio Maria', 15, 'PA', 'Sudeste Paraense', 'Redenção', 'Xinguara', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506187, 'Rondon do Pará', 15, 'PA', 'Sudeste Paraense', 'Paragominas', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506195, 'Rurópolis', 15, 'PA', 'Sudoeste Paraense', 'Itaituba', 'Itaituba', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506203, 'Salinópolis', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506302, 'Salvaterra', 15, 'PA', 'Marajó', 'Arari', 'Soure-Salvaterra', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506351, 'Santa Bárbara do Pará', 15, 'PA', 'Metropolitana de Belém', 'Belém', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506401, 'Santa Cruz do Arari', 15, 'PA', 'Marajó', 'Arari', 'Soure-Salvaterra', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506500, 'Santa Izabel do Pará', 15, 'PA', 'Metropolitana de Belém', 'Castanhal', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506559, 'Santa Luzia do Pará', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Bragança', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506583, 'Santa Maria das Barreiras', 15, 'PA', 'Sudeste Paraense', 'Conceição do Araguaia', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506609, 'Santa Maria do Pará', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506708, 'Santana do Araguaia', 15, 'PA', 'Sudeste Paraense', 'Conceição do Araguaia', 'Redenção', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506807, 'Santarém', 15, 'PA', 'Baixo Amazonas', 'Santarém', 'Santarém', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1506906, 'Santarém Novo', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507003, 'Santo Antônio do Tauá', 15, 'PA', 'Metropolitana de Belém', 'Castanhal', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507102, 'São Caetano de Odivelas', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507151, 'São Domingos do Araguaia', 15, 'PA', 'Sudeste Paraense', 'Marabá', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507201, 'São Domingos do Capim', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507300, 'São Félix do Xingu', 15, 'PA', 'Sudeste Paraense', 'São Félix do Xingu', 'Tucumã - São Félix do Xingu', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507409, 'São Francisco do Pará', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507458, 'São Geraldo do Araguaia', 15, 'PA', 'Sudeste Paraense', 'Redenção', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507466, 'São João da Ponta', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507474, 'São João de Pirabas', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Capanema', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507508, 'São João do Araguaia', 15, 'PA', 'Sudeste Paraense', 'Marabá', 'Marabá', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507607, 'São Miguel do Guamá', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507706, 'São Sebastião da Boa Vista', 15, 'PA', 'Marajó', 'Furos de Breves', 'Breves', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507755, 'Sapucaia', 15, 'PA', 'Sudeste Paraense', 'Redenção', 'Xinguara', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507805, 'Senador José Porfírio', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Altamira', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507904, 'Soure', 15, 'PA', 'Marajó', 'Arari', 'Soure-Salvaterra', 'Breves', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507953, 'Tailândia', 15, 'PA', 'Nordeste Paraense', 'Tomé-Açu', 'Abaetetuba', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507961, 'Terra Alta', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Castanhal', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1507979, 'Terra Santa', 15, 'PA', 'Baixo Amazonas', 'Óbidos', 'Oriximiná', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508001, 'Tomé-Açu', 15, 'PA', 'Nordeste Paraense', 'Tomé-Açu', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508035, 'Tracuateua', 15, 'PA', 'Nordeste Paraense', 'Bragantina', 'Bragança', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508050, 'Trairão', 15, 'PA', 'Sudoeste Paraense', 'Itaituba', 'Itaituba', 'Santarém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508084, 'Tucumã', 15, 'PA', 'Sudeste Paraense', 'São Félix do Xingu', 'Tucumã - São Félix do Xingu', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508100, 'Tucuruí', 15, 'PA', 'Sudeste Paraense', 'Tucuruí', 'Tucuruí', 'Marabá', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508126, 'Ulianópolis', 15, 'PA', 'Sudeste Paraense', 'Paragominas', 'Paragominas', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508159, 'Uruará', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Altamira', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508209, 'Vigia', 15, 'PA', 'Nordeste Paraense', 'Salgado', 'Belém', 'Belém', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508308, 'Viseu', 15, 'PA', 'Nordeste Paraense', 'Guamá', 'Bragança', 'Castanhal', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508357, 'Vitória do Xingu', 15, 'PA', 'Sudoeste Paraense', 'Altamira', 'Altamira', 'Altamira', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1508407, 'Xinguara', 15, 'PA', 'Sudeste Paraense', 'Redenção', 'Xinguara', 'Redenção', NULL, NULL, '2026-02-14 15:03:06.563842+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100015, 'Alta Floresta D''Oeste', 11, 'RO', 'Leste Rondoniense', 'Cacoal', 'Cacoal', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100023, 'Ariquemes', 11, 'RO', 'Leste Rondoniense', 'Ariquemes', 'Ariquemes', 'Porto Velho', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100031, 'Cabixi', 11, 'RO', 'Leste Rondoniense', 'Colorado do Oeste', 'Vilhena', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100049, 'Cacoal', 11, 'RO', 'Leste Rondoniense', 'Cacoal', 'Cacoal', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100056, 'Cerejeiras', 11, 'RO', 'Leste Rondoniense', 'Colorado do Oeste', 'Vilhena', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100064, 'Colorado do Oeste', 11, 'RO', 'Leste Rondoniense', 'Colorado do Oeste', 'Vilhena', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100072, 'Corumbiara', 11, 'RO', 'Leste Rondoniense', 'Colorado do Oeste', 'Vilhena', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100080, 'Costa Marques', 11, 'RO', 'Madeira-Guaporé', 'Guajará-Mirim', 'Ji-Paraná', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100098, 'Espigão D''Oeste', 11, 'RO', 'Leste Rondoniense', 'Cacoal', 'Cacoal', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100106, 'Guajará-Mirim', 11, 'RO', 'Madeira-Guaporé', 'Guajará-Mirim', 'Porto Velho', 'Porto Velho', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100114, 'Jaru', 11, 'RO', 'Leste Rondoniense', 'Ji-Paraná', 'Jaru', 'Porto Velho', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100122, 'Ji-Paraná', 11, 'RO', 'Leste Rondoniense', 'Ji-Paraná', 'Ji-Paraná', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100130, 'Machadinho D''Oeste', 11, 'RO', 'Leste Rondoniense', 'Ariquemes', 'Jaru', 'Porto Velho', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100148, 'Nova Brasilândia D''Oeste', 11, 'RO', 'Leste Rondoniense', 'Alvorada D''Oeste', 'Cacoal', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100155, 'Ouro Preto do Oeste', 11, 'RO', 'Leste Rondoniense', 'Ji-Paraná', 'Ji-Paraná', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100189, 'Pimenta Bueno', 11, 'RO', 'Leste Rondoniense', 'Vilhena', 'Cacoal', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100205, 'Porto Velho', 11, 'RO', 'Madeira-Guaporé', 'Porto Velho', 'Porto Velho', 'Porto Velho', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100254, 'Presidente Médici', 11, 'RO', 'Leste Rondoniense', 'Ji-Paraná', 'Ji-Paraná', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100262, 'Rio Crespo', 11, 'RO', 'Leste Rondoniense', 'Ariquemes', 'Ariquemes', 'Porto Velho', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100288, 'Rolim de Moura', 11, 'RO', 'Leste Rondoniense', 'Cacoal', 'Cacoal', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100296, 'Santa Luzia D''Oeste', 11, 'RO', 'Leste Rondoniense', 'Cacoal', 'Cacoal', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| `cidades` | `ibge_code, nome, estado_ibge, uf, mesorregiao, microrregiao, regiao_imediata, regiao_intermediaria, latitude, longitude, created_at` | `(1100304, 'Vilhena', 11, 'RO', 'Leste Rondoniense', 'Vilhena', 'Vilhena', 'Ji-Paraná', NULL, NULL, '2026-02-14 15:03:07.919579+00') ON CONFLICT DO NOTHING` | `supabase/migrations/20261207430000_seed_catalogos_referencia.sql` |
| … +5588 linhas — lista completa em `context.json` | | | |

## Auditoria de consistência (código × schema) — trate como NÃO VERIFICADO

> `status`: inclui estados só de UI/realtime (ex.: `uploading`, `SUBSCRIBED`) que nunca vão ao banco — confira o arquivo antes de concluir que falta valor no enum.

| Tipo | Problema | Onde |
|---|---|---|
| status | valor `queued` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/admin/conexoes/IncomingWebhookLogsDialog.tsx` |
| status | valor `reprocessing` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/crm/CRMAutomationAuditLog.tsx`<br>`escreve:src/components/crm/CRMAutomationAuditLog.tsx` |
| status | valor `presented` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/crm/commercial/OfferSuggestionsElite.tsx`<br>`escreve:src/components/crm/commercial/OfferSuggestionsElite.tsx` |
| status | valor `granted` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/crm/consent/ConsentAuditLog.tsx` |
| status | valor `answered` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/csat/CSATPanel.tsx`<br>`compara:src/hooks/useCSATSurveys.ts`<br>`compara:src/hooks/useNpsSurveys.ts`<br>`compara:src/pages/NPS.tsx` |
| status | valor `fulfilled` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/enrichment/ValidateAllButton.tsx`<br>`compara:src/hooks/useMarkObjectionHandled.ts`<br>`compara:supabase/functions/process-behavioral-regen-queue/index.ts`<br>`compara:supabase/functions/sequence-processor/index.ts` |
| status | valor `used` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/nlp/SleightOfMouthPanel.tsx`<br>`escreve:src/components/nlp/SleightOfMouthPanel.tsx` |
| status | valor `reativado` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/oportunidades/CicloClienteCard.tsx` |
| status | valor `online` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/pwa/NetworkComponents.tsx` |
| status | valor `offline` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/pwa/NetworkComponents.tsx` |
| status | valor `unverified` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/hooks/use2FA.ts` |
| status | valor `overdue` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:src/hooks/useContactCadence.ts` |
| status | valor `on_track` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/hooks/useContactCadence.ts` |
| status | valor `declined` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/hooks/useDocumentTemplates.ts` |
| status | valor `skip` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/hooks/useRodizioAcoes.ts` |
| status | valor `string` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:src/types/relatoriosSalvos.ts` |
| status | valor `revoked` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/consent-log.ts` |
| status | valor `PENDING` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/evolution-webhook/messages.ts`<br>`escreve:supabase/functions/_shared/edge-types-contract_test.ts` |
| status | valor `logged` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/evolution-dispatch-contract_test.ts`<br>`escreve:supabase/functions/evolution-webhook/events.ts` |
| status | valor `recebida` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/evolution-dispatch-contract_test.ts` |
| status | valor `READ` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/evolution-webhook/messages.ts`<br>`escreve:supabase/functions/_shared/evolution-dispatch-contract_test.ts`<br>`escreve:supabase/functions/_shared/evolution-dlq-contract_test.ts`<br>`escreve:supabase/functions/_shared/evolution-ownership-contract_test.ts` |
| status | valor `DELIVERY_ACK` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/evolution-webhook/messages.ts`<br>`escreve:supabase/functions/_shared/evolution-dlq-contract_test.ts` |
| status | valor `ringing` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/evolution-dlq-contract_test.ts` |
| status | valor `lido` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/sistema-admin-schema_test.ts` |
| status | valor `retry_scheduled` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/webhook-dlq-contract_test.ts`<br>`escreve:supabase/functions/process-webhook-dlq/index.ts` |
| status | valor `not_found` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/enrich-contacts/index.ts` |
| status | valor `enriched` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/enrich-contacts/index.ts` |
| status | valor `already_complete` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/enrich-contacts/index.ts` |
| status | valor `PLAYED` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/evolution-webhook/messages.ts` |
| status | valor `ERROR` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/evolution-webhook/messages.ts` |
| status | valor `not_configured` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/health-aggregate/index.ts`<br>`compara:supabase/functions/system-health/index.ts`<br>`escreve:supabase/functions/health-aggregate/index.ts`<br>`escreve:supabase/functions/health/index.ts` |
| status | valor `configured` para `status` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/health/index.ts` |
| status | valor `WON` para `status` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/mcp-server/index_test.ts` |
| status | valor `recording` para `state` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/admin/VoiceAITestPanel.tsx` |
| status | valor `collapsed` para `state` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/layout/AppSidebar.tsx`<br>`compara:src/components/ui/sidebar/sidebar-layout.tsx`<br>`compara:src/components/ui/sidebar/sidebar-menu.tsx` |
| status | valor `object` para `state` usado no código não existe em nenhum enum do banco/TS | `compara:src/contexts/NavigationStackContext.tsx` |
| status | valor `Confiança` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `Receptividade` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `Conexão` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `Relaxamento` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `Ansiedade` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `Defensividade` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `Fechamento` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `Confusão` para `state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/anchorTrackingData.ts` |
| status | valor `close` para `state` usado no código não existe em nenhum enum do banco/TS | `compara:supabase/functions/evolution-webhook/events.ts` |
| status | valor `recording` para `phase` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/admin/VoiceAITestPanel.tsx` |
| status | valor `test1` para `phase` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/nlp/TOTEModelMapper.tsx` |
| status | valor `test2` para `phase` usado no código não existe em nenhum enum do banco/TS | `compara:src/components/nlp/TOTEModelMapper.tsx` |
| status | valor `Estágio` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:src/components/crm/relationship/RelationshipAuditPanel.tsx` |
| status | valor `problem` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/copywritingAdvancedData.ts`<br>`escreve:src/types/copywriting.ts` |
| status | valor `agitate` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/copywritingAdvancedData.ts` |
| status | valor `solution` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/copywritingAdvancedData.ts` |
| status | valor `promise` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/copywritingAdvancedData.ts`<br>`escreve:src/types/copywriting.ts` |
| status | valor `picture` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/copywritingAdvancedData.ts` |
| status | valor `proof` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:src/data/copywritingAdvancedData.ts` |
| status | valor `converted` para `stage` usado no código não existe em nenhum enum do banco/TS | `compara:src/hooks/useProactiveIntelligence.ts` |
| status | valor `engaged` para `stage` usado no código não existe em nenhum enum do banco/TS | `compara:src/hooks/useProactiveIntelligence.ts` |
| status | valor `new` para `stage` usado no código não existe em nenhum enum do banco/TS | `compara:src/hooks/useProactiveIntelligence.ts` |
| status | valor `flush` para `stage` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/revops-snapshot-builder/index.ts` |
| status | valor `EX_CLIENTE` para `situacao` usado no código não existe em nenhum enum do banco/TS | `compara:src/lib/carteiraTextos.ts` |
| status | valor `PROSPECT` para `situacao` usado no código não existe em nenhum enum do banco/TS | `compara:src/lib/carteiraTextos.ts` |
| status | valor `SEM_DADOS_COMPRA` para `situacao` usado no código não existe em nenhum enum do banco/TS | `compara:src/lib/carteiraTextos.ts` |
| status | valor `text-primary` para `next_step` usado no código não existe em nenhum enum do banco/TS | `escreve:src/components/conversation-intel/KeyMomentsTimeline.tsx` |
| status | valor `Estado` para `estado` usado no código não existe em nenhum enum do banco/TS | `escreve:src/hooks/useQualidadeCadastral.ts` |
| status | valor `Confiança` para `emotional_state` usado no código não existe em nenhum enum do banco/TS | `escreve:src/hooks/useRapportIntelMutation.ts` |
| status | valor `alerts` para `etapa` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/lead-score-threshold-runner_test.ts` |
| status | valor `scores` para `etapa` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/sistema-admin-schema_test.ts` |
| status | valor `tudo` para `etapa` usado no código não existe em nenhum enum do banco/TS | `escreve:supabase/functions/_shared/sistema-admin-schema_test.ts` |
| coluna | coluna `cnpj_base` usada no código não existe no schema de `companies` |  |
| coluna | coluna `deleted_at` usada no código não existe no schema de `companies` |  |
| coluna | coluna `extra_data_rf` usada no código não existe no schema de `companies` |  |
| coluna | coluna `grupo_economico_id` usada no código não existe no schema de `companies` |  |
| coluna | coluna `lead_status` usada no código não existe no schema de `companies` |  |
| coluna | coluna `matriz_id` usada no código não existe no schema de `companies` |  |
| coluna | coluna `nome_crm` usada no código não existe no schema de `companies` |  |
| coluna | coluna `nome_fantasia` usada no código não existe no schema de `companies` |  |
| coluna | coluna `ramo_atividade` usada no código não existe no schema de `companies` |  |
| coluna | coluna `razao_social` usada no código não existe no schema de `companies` |  |
| coluna | coluna `status` usada no código não existe no schema de `companies` |  |
| coluna | coluna `tags_array` usada no código não existe no schema de `companies` |  |
| coluna | coluna `tipo_cooperativa` usada no código não existe no schema de `companies` |  |
| coluna | coluna `is_active` usada no código não existe no schema de `profiles` |  |
| coluna | coluna `anonymized_at` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `apelido` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `cargo` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `full_name` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `metaprogram_profile` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `name` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `objection_patterns` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `status` usada no código não existe no schema de `contacts` |  |
| coluna | coluna `difference_score` usada no código não existe no schema de `metaprogram_analysis` |  |
| coluna | coluna `proactive_score` usada no código não existe no schema de `metaprogram_analysis` |  |
| coluna | coluna `reactive_score` usada no código não existe no schema de `metaprogram_analysis` |  |
| coluna | coluna `sameness_score` usada no código não existe no schema de `metaprogram_analysis` |  |
| coluna | coluna `specific_score` usada no código não existe no schema de `metaprogram_analysis` |  |
| coluna | coluna `user_feedback` usada no código não existe no schema de `metaprogram_analysis` |  |
| coluna | coluna `average_order_value` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `churn_probability` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `communication_priority` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `days_since_last_interaction` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `frequency_trend` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `monetary_trend` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `overall_trend` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `predicted_lifetime_value` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `predicted_next_purchase_date` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `recency_trend` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `recommended_offers` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `segment` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `segment_color` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `segment_description` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `total_interactions` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `total_monetary_value` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `total_purchases` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `total_score` usada no código não existe no schema de `rfm_analysis` |  |
| coluna | coluna `assunto` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `conteudo` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `data_agendada` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `data_followup` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `direction` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `duracao_segundos` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `followup_concluido` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `metadata` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `outcome` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `requer_followup` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `resumo` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `source_system` usada no código não existe no schema de `interactions` |  |
| coluna | coluna `language_complexity_score` usada no código não existe no schema de `neuro_behavioral_history` |  |
| coluna | coluna `response_synchronicity` usada no código não existe no schema de `neuro_behavioral_history` |  |
| coluna | coluna `auditory_words` usada no código não existe no schema de `vak_analysis_history` |  |
| coluna | coluna `digital_words` usada no código não existe no schema de `vak_analysis_history` |  |
| coluna | coluna `kinesthetic_words` usada no código não existe no schema de `vak_analysis_history` |  |
| coluna | coluna `user_feedback` usada no código não existe no schema de `vak_analysis_history` |  |
| coluna | coluna `resolution_summary` usada no código não existe no schema de `contact_automation_settings` |  |
| coluna | coluna `user_id` usada no código não existe no schema de `contact_predictive_roadmap` |  |
| coluna | coluna `updated_at` usada no código não existe no schema de `crm_objection_intelligence` |  |
| coluna | coluna `enable_geo_blocking` usada no código não existe no schema de `access_security_settings` |  |
| coluna | coluna `notify_new_device` usada no código não existe no schema de `access_security_settings` |  |
| coluna | coluna `actioned_at` usada no código não existe no schema de `alerts` |  |
| coluna | coluna `message` usada no código não existe no schema de `alerts` |  |
| coluna | coluna `archived` usada no código não existe no schema de `ai_chat_threads` |  |
| coluna | coluna `context_entity_id` usada no código não existe no schema de `ai_chat_threads` |  |
| coluna | coluna `pinned` usada no código não existe no schema de `ai_chat_threads` |  |
| coluna | coluna `closed_at` usada no código não existe no schema de `deals` |  |
| coluna | coluna `pipeline_stage` usada no código não existe no schema de `deals` |  |
| coluna | coluna `previsao_fechamento` usada no código não existe no schema de `deals` |  |
| coluna | coluna `user_id` usada no código não existe no schema de `deals` |  |
| coluna | coluna `based_on_count` usada no código não existe no schema de `contact_analytical_profiles` |  |
| coluna | coluna `model` usada no código não existe no schema de `contact_analytical_profiles` |  |
| coluna | coluna `summary` usada no código não existe no schema de `contact_analytical_profiles` |  |
| coluna | coluna `tone` usada no código não existe no schema de `contact_analytical_profiles` |  |
| coluna | coluna `answered_at` usada no código não existe no schema de `csat_surveys` |  |
| coluna | coluna `expires_at` usada no código não existe no schema de `csat_surveys` |  |
| coluna | coluna `public_token` usada no código não existe no schema de `csat_surveys` |  |
| coluna | coluna `status` usada no código não existe no schema de `csat_surveys` |  |
| coluna | coluna `updated_at` usada no código não existe no schema de `csat_surveys` |  |
| coluna | coluna `analyzed_at` usada no código não existe no schema de `churn_risk_scores` |  |
| coluna | coluna `days_since_last_interaction` usada no código não existe no schema de `churn_risk_scores` |  |
| coluna | coluna `recommendations` usada no código não existe no schema de `churn_risk_scores` |  |
| coluna | coluna `score_trend` usada no código não existe no schema de `churn_risk_scores` |  |
| coluna | coluna `sentiment_trend` usada no código não existe no schema de `churn_risk_scores` |  |
| coluna | coluna `discovered_at` usada no código não existe no schema de `connection_configs` |  |
| coluna | coluna `content_html` usada no código não existe no schema de `document_templates` |  |
| coluna | coluna `merge_fields` usada no código não existe no schema de `document_templates` |  |
| coluna | coluna `company_id` usada no código não existe no schema de `document_signatures` |  |
| coluna | coluna `contact_id` usada no código não existe no schema de `document_signatures` |  |
| coluna | coluna `declined_at` usada no código não existe no schema de `document_signatures` |  |
| coluna | coluna `merge_data` usada no código não existe no schema de `document_signatures` |  |
| coluna | coluna `rendered_html` usada no código não existe no schema de `document_signatures` |  |
| coluna | coluna `signature_token` usada no código não existe no schema de `document_signatures` |  |
| coluna | coluna `signature_typed` usada no código não existe no schema de `document_signatures` |  |
| coluna | coluna `content_text` usada no código não existe no schema de `email_campaigns` |  |
| coluna | coluna `tags` usada no código não existe no schema de `email_campaigns` |  |
| coluna | coluna `check_frequency_hours` usada no código não existe no schema de `health_alert_settings` |  |
| coluna | coluna `replay_window_seconds` usada no código não existe no schema de `incoming_webhooks` |  |
| coluna | coluna `require_signature` usada no código não existe no schema de `incoming_webhooks` |  |
| coluna | coluna `views_count` usada no código não existe no schema de `knowledge_base_articles` |  |
| coluna | coluna `is_published` usada no código não existe no schema de `landing_pages` |  |
| coluna | coluna `submission_count` usada no código não existe no schema de `landing_pages` |  |
| coluna | coluna `view_count` usada no código não existe no schema de `landing_pages` |  |
| coluna | coluna `last_calculated_at` usada no código não existe no schema de `lead_scores` |  |
| coluna | coluna `headers` usada no código não existe no schema de `lux_webhook_config` |  |
| coluna | coluna `last_test_at` usada no código não existe no schema de `lux_webhook_config` |  |
| coluna | coluna `last_test_status` usada no código não existe no schema de `lux_webhook_config` |  |
| coluna | coluna `max_retries` usada no código não existe no schema de `lux_webhook_config` |  |
| coluna | coluna `timeout_ms` usada no código não existe no schema de `lux_webhook_config` |  |
| coluna | coluna `generated_by_model` usada no código não existe no schema de `meeting_summaries` |  |
| coluna | coluna `sentiment_overview` usada no código não existe no schema de `meeting_summaries` |  |
| coluna | coluna `topics` usada no código não existe no schema de `meeting_summaries` |  |
| coluna | coluna `completed_at` usada no código não existe no schema de `contact_next_actions` |  |
| coluna | coluna `completion_notes` usada no código não existe no schema de `contact_next_actions` |  |
| coluna | coluna `contextual_tone` usada no código não existe no schema de `contact_next_actions` |  |
| coluna | coluna `was_successful` usada no código não existe no schema de `contact_next_actions` |  |
| coluna | coluna `entity_id` usada no código não existe no schema de `notifications` |  |
| coluna | coluna `entity_type` usada no código não existe no schema de `notifications` |  |
| coluna | coluna `type` usada no código não existe no schema de `notifications` |  |
| coluna | coluna `completed_count` usada no código não existe no schema de `nurturing_workflows` |  |
| coluna | coluna `enrolled_count` usada no código não existe no schema de `nurturing_workflows` |  |
| coluna | coluna `steps` usada no código não existe no schema de `nurturing_workflows` |  |
| coluna | coluna `approved_by` usada no código não existe no schema de `password_reset_requests` |  |
| coluna | coluna `created_at` usada no código não existe no schema de `password_reset_requests` |  |
| coluna | coluna `reason` usada no código não existe no schema de `password_reset_requests` |  |
| coluna | coluna `resolved_at` usada no código não existe no schema de `password_reset_requests` |  |
| coluna | coluna `branch_on_no_step` usada no código não existe no schema de `sequence_steps` |  |
| coluna | coluna `branch_on_yes_step` usada no código não existe no schema de `sequence_steps` |  |
| coluna | coluna `condition_wait_hours` usada no código não existe no schema de `sequence_steps` |  |
| coluna | coluna `delay_days` usada no código não existe no schema de `sequence_steps` |  |
| coluna | coluna `notes` usada no código não existe no schema de `sequence_steps` |  |
| coluna | coluna `max_enrollments` usada no código não existe no schema de `sequences` |  |
| coluna | coluna `pause_on_meeting` usada no código não existe no schema de `sequences` |  |
| coluna | coluna `total_completed` usada no código não existe no schema de `sequences` |  |
| coluna | coluna `total_replied` usada no código não existe no schema de `sequences` |  |
| coluna | coluna `cost_estimate_cents` usada no código não existe no schema de `sms_campaigns` |  |
| coluna | coluna `cost_cents` usada no código não existe no schema de `sms_campaign_recipients` |  |
| coluna | coluna `error_message` usada no código não existe no schema de `sms_campaign_recipients` |  |
| coluna | coluna `replied_at` usada no código não existe no schema de `sms_campaign_recipients` |  |
| coluna | coluna `sla_deadline` usada no código não existe no schema de `support_tickets` |  |
| coluna | coluna `claim_token` usada no código não existe no schema de `validation_queue` |  |
| coluna | coluna `check_in_at` usada no código não existe no schema de `visit_checkins` |  |
| coluna | coluna `check_out_at` usada no código não existe no schema de `visit_checkins` |  |
| coluna | coluna `visit_type` usada no código não existe no schema de `visit_checkins` |  |
| coluna | coluna `user_id` usada no código não existe no schema de `customer_health_scores` |  |
| coluna | coluna `claim_expires_at` usada no código não existe no schema de `notification_logs` |  |
| coluna | coluna `claim_token` usada no código não existe no schema de `notification_logs` |  |
| coluna | coluna `territories` usada no código não existe no schema de `sales_team_members` |  |
| coluna | coluna `anonymized_at` usada no código não existe no schema de `messages` |  |
| coluna | coluna `caption` usada no código não existe no schema de `messages` |  |
| coluna | coluna `is_deleted` usada no código não existe no schema de `messages` |  |
| coluna | coluna `sender` usada no código não existe no schema de `messages` |  |
| coluna | coluna `sender_display_name` usada no código não existe no schema de `messages` |  |
| coluna | coluna `whatsapp_group_id` usada no código não existe no schema de `messages` |  |
| tabela | tabela `__proto__` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-banco.test.mjs` |
| tabela | tabela `a` usada no código não existe nas migrations/types do repo | `scripts/ai-context/cenarios.mjs` |
| tabela | tabela `agent_sessions` usada no código não existe nas migrations/types do repo | `docs/arquivo/functions-prod-only/smolagent-runtime-v2/index.ts` |
| tabela | tabela `agents` usada no código não existe nas migrations/types do repo | `docs/arquivo/functions-prod-only/agent-card-generator/index.ts` |
| tabela | tabela `alfa` usada no código não existe nas migrations/types do repo | `scripts/audit-ausentes.test.mjs` |
| tabela | tabela `anexos` usada no código não existe nas migrations/types do repo | `scripts/audit-ausentes.test.mjs` |
| tabela | tabela `com_rls` usada no código não existe nas migrations/types do repo | `scripts/inventario/banco.test.mjs`<br>`scripts/inventario/gerar-banco.test.mjs` |
| tabela | tabela `constructor` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-banco.test.mjs` |
| tabela | tabela `contact_fone` usada no código não existe nas migrations/types do repo | `scripts/audit-ausentes.test.mjs` |
| tabela | tabela `contacts_extra` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-repo.test.mjs` |
| tabela | tabela `dashboard_table` usada no código não existe nas migrations/types do repo | `scripts/ai-context/gerar.unit.mjs` |
| tabela | tabela `emails` usada no código não existe nas migrations/types do repo | `scripts/ai-context/gerar.unit.mjs`<br>`scripts/inventario/gerar-repo.test.mjs` |
| tabela | tabela `fantasma` usada no código não existe nas migrations/types do repo | `scripts/ai-context/cenarios.mjs`<br>`scripts/audit-ausentes.test.mjs` |
| tabela | tabela `fixture_table` usada no código não existe nas migrations/types do repo | `scripts/ai-context/gerar.unit.mjs` |
| tabela | tabela `ghost_table` usada no código não existe nas migrations/types do repo | `scripts/ai-context/gerar.unit.mjs` |
| tabela | tabela `grande` usada no código não existe nas migrations/types do repo | `scripts/inventario/banco.test.mjs` |
| tabela | tabela `logs` usada no código não existe nas migrations/types do repo | `supabase/functions/_shared/best-effort-write_test.ts` |
| tabela | tabela `nao_conta_js` usada no código não existe nas migrations/types do repo | `scripts/audit-ausentes.test.mjs` |
| tabela | tabela `nunca_conta` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-edge-tabela.test.mjs` |
| tabela | tabela `oculta` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-edge-tabela.test.mjs` |
| tabela | tabela `orfa` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-banco.test.mjs` |
| tabela | tabela `payments` usada no código não existe nas migrations/types do repo | `scripts/ai-context/gerar.unit.mjs` |
| tabela | tabela `runtime_table` usada no código não existe nas migrations/types do repo | `scripts/ai-context/gerar.unit.mjs` |
| tabela | tabela `so_teste` usada no código não existe nas migrations/types do repo | `scripts/ai-context/cenarios.mjs` |
| tabela | tabela `t` usada no código não existe nas migrations/types do repo | `scripts/ai-context/cenarios.mjs`<br>`scripts/check-edge-cors.test.mjs` |
| tabela | tabela `t1` usada no código não existe nas migrations/types do repo | `scripts/ai-context/cenarios.mjs` |
| tabela | tabela `tabela` usada no código não existe nas migrations/types do repo | `scripts/audit-ausentes.mjs`<br>`scripts/inventario/gerar-banco.mjs`<br>`scripts/inventario/gerar-repo.mjs` |
| tabela | tabela `tabela_de_teste` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-edge-tabela.test.mjs` |
| tabela | tabela `toString` usada no código não existe nas migrations/types do repo | `scripts/inventario/gerar-banco.test.mjs` |
| tabela | tabela `tools_runtime` usada no código não existe nas migrations/types do repo | `scripts/ai-context/gerar.unit.mjs` |
| tabela | tabela `tx` usada no código não existe nas migrations/types do repo | `scripts/ai-context/cenarios.mjs` |
| tabela | tabela `usage_records` usada no código não existe nas migrations/types do repo | `docs/arquivo/functions-prod-only/cost-calculator/index.ts` |
| tabela | tabela `x` usada no código não existe nas migrations/types do repo | `scripts/audit-ausentes.mjs`<br>`scripts/audit-ausentes.test.mjs`<br>`scripts/diff-tables.mjs`<br>`scripts/inventario/gerar-edge-tabela.mjs` |
| tabela | tabela `zeta` usada no código não existe nas migrations/types do repo | `scripts/audit-ausentes.test.mjs` |
| rls | `access_blocked_log`: front faz UPDATE mas nenhuma política RLS permite UPDATE → vai falhar/retornar vazio para usuários | `src/hooks/useAccessBlockedLog.ts` |
| rls | `calendar_events`: acessada do front (2 arquivo(s)) sem RLS (não encontrado) | `src/hooks/useAgendaDocumentos.ts`<br>`src/hooks/useEventoStatus.ts` |
| rls | `carrier_qualification_config`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useParceirosRotinas.ts` |
| rls | `company_social_media`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useQualidadeCadastro.ts` |
| rls | `competitors`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useOportunidades.ts`<br>`src/hooks/useWinLoss.ts` |
| rls | `config_regras_negocio`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useRodizioEquipe.ts`<br>`src/hooks/useRodizioLiberado.ts`<br>`src/hooks/useRodizioTetos.ts` |
| rls | `contact_family_history`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useFamilyHistory.ts` |
| rls | `crm_automation_logs`: front faz UPDATE mas nenhuma política RLS permite UPDATE → vai falhar/retornar vazio para usuários | `src/components/crm/CRMAutomationAuditLog.tsx` |
| rls | `crm_automation_reprocess_queue`: front faz INSERT mas nenhuma política RLS permite INSERT → vai falhar/retornar vazio para usuários | `src/components/crm/CRMAutomationAuditLog.tsx` |
| rls | `crm_objection_intelligence`: RLS ligado sem nenhuma política → só service_role acessa | `src/components/crm/RelationshipKPIsDashboard.tsx` |
| rls | `customer_health_scores`: acessada do front (1 arquivo(s)) sem RLS (não encontrado) | `src/pages/mapa/relationshipScores.ts` |
| rls | `customer_rotation_state`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useRodizioAcoes.ts` |
| rls | `economic_group_members`: acessada do front (1 arquivo(s)) sem RLS (não encontrado) | `src/hooks/useEstruturaComercial.ts` |
| rls | `economic_groups`: acessada do front (1 arquivo(s)) sem RLS (não encontrado) | `src/hooks/useEstruturaComercial.ts` |
| rls | `error_logs`: front faz DELETE mas nenhuma política RLS permite DELETE → vai falhar/retornar vazio para usuários | `src/hooks/useErrorLogs.ts` |
| rls | `message_templates`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useModelosNpsCusto.ts` |
| rls | `neuro_behavioral_history`: front faz SELECT mas nenhuma política RLS permite SELECT → vai falhar/retornar vazio para usuários | `src/components/contact-detail/NeuroEvolutionChart.tsx`<br>`src/components/crm/behavior/NeuromarketingTimeline.tsx`<br>`src/hooks/useUnifiedTimeline.ts` |
| rls | `outbox`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useBarramento.ts` |
| rls | `rodizio_distribuicao_staging`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useRodizioOndas.ts` |
| rls | `sales_forecasts`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useQualidadeOperacao.ts` |
| rls | `sales_opportunities`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useOportunidades.ts` |
| rls | `secret_rotation_log`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useSecretRotation.ts` |
| rls | `social_sync_queue`: front faz INSERT mas nenhuma política RLS permite INSERT → vai falhar/retornar vazio para usuários | `src/hooks/commercial/useSocialSync.ts` |
| rls | `social_sync_queue`: front faz UPDATE mas nenhuma política RLS permite UPDATE → vai falhar/retornar vazio para usuários | `src/hooks/commercial/useSocialSync.ts` |
| rls | `staging_bitrix_companies`: RLS ligado sem nenhuma política → só service_role acessa |  |
| rls | `supplier_qualification_config`: RLS ligado sem nenhuma política → só service_role acessa | `src/hooks/useParceirosRotinas.ts` |
| edge | edge function `dashboard-edge` invocada mas não existe em supabase/functions/ | `scripts/ai-context/gerar.unit.mjs` |
| edge | edge function `envia-email` invocada mas não existe em supabase/functions/ | `scripts/inventario/gerar-repo.test.mjs` |
| edge | edge function `fixture-edge` invocada mas não existe em supabase/functions/ | `scripts/ai-context/gerar.unit.mjs` |
| edge | edge function `ghost-edge` invocada mas não existe em supabase/functions/ | `scripts/ai-context/gerar.unit.mjs` |
| edge | edge function `inexistente` invocada mas não existe em supabase/functions/ | `scripts/ai-context/cenarios.mjs` |
| edge | edge function `orphan-fn` invocada mas não existe em supabase/functions/ | `scripts/ai-context/gerar.unit.mjs` |
| edge | edge function `other` invocada mas não existe em supabase/functions/ | `scripts/ai-context/cenarios.mjs` |
| edge | edge function `runtime-fn` invocada mas não existe em supabase/functions/ | `scripts/ai-context/gerar.unit.mjs` |
| edge | edge function `runtime-missing` invocada mas não existe em supabase/functions/ | `scripts/ai-context/gerar.unit.mjs` |
| edge | edge function `send-email` invocada mas não existe em supabase/functions/ | `scripts/ai-context/gerar.unit.mjs` |
| … +87 linhas — lista completa em `context.json` | | |

## Lacunas — o que este contexto NÃO consegue responder (perguntas para o dono do negócio)

- `companies.state` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `connection_configs.last_test_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `connection_test_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `contact_behavior.career_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `contact_next_actions.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `crm_automation_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `crm_automation_reprocess_queue.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `crm_cadence_rules.relationship_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `crm_consent_audit_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `deal_forecasts.stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `emotional_anchors.emotional_state` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `emotional_states_history.emotional_state` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `follow_up_approvals.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `follow_up_approvals_v2.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `forecast_quota_settings.health_weight_stage_age` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `incoming_webhook_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `incoming_webhook_logs.http_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `interaction_summaries.negotiation_stage_summary` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `neuro_pnl_sessions.emotional_state_before` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `neuro_pnl_sessions.emotional_state_after` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `nurturing_enrollments.current_step_index` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `nurturing_enrollments.current_step` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `nurturing_executions.current_step` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `offer_suggestions.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `reframing_analysis.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sales_playbooks.stage_target` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_enrollments.current_step` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_enrollments.last_step_completed_at` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_enrollments.last_step_sent_at` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_events.step_order` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_send_log.step_order` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_steps.step_order` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `social_sync_queue.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `trigger_ab_tests.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `whatsapp_ingestion_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `company_addresses.estado` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `deal_velocity_analysis.stage_velocity` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `deal_velocity_analysis.bottleneck_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `interaction_templates.for_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `relationship_score_history.stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `relationship_score_history.previous_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sync_log.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `cadence_enrollments.current_step` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `company_cadences.current_step` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `contact_addresses.estado` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `stg_portal_sicoob.match_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `stg_bcb_sicoob.match_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `stg_site_sicoob_pacs.match_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `products.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `deal_stage_history.stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `playbooks.stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `cadence_steps.step_order` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `prospect_cadences.current_step` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `webauthn_credentials.backup_state` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `bitrix24_sync_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `email_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `quote_sync_logs.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `stg_pesquisa_singulares.situacao_cadastral_rfb` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `data_quality_audits.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `staging_portal_sicoob.estado` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `zapp_history.messages.delivery_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `zapp_history.messages.funnel_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `zapp_history.messages.journey_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `zapp_history.messages.emotional_state` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `zapp_history.messages.relationship_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `zapp_history.async_request_log.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `zapp_history.location_dictionary.state` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `singu_migration._checklist.step_number` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `singu_migration._checklist.step_name` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `deals.pipeline_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `pipeline_stage_transitions.from_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `pipeline_stage_transitions.to_stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sm_upload_mapping.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `xbz_upload_mapping.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `asia_upload_mapping.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `integrations.sync_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `ai_gateway_metrics.http_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `cidades.estado_ibge` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `_dormant.inactivity_alerts.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_email_reservations.current_step` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sequence_email_reservations.step_order` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `pix_accounts_historico.status_anterior` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `pix_accounts_historico.status_novo` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `cnpj_cache.situacao` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `digest_history.delivery_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `leads.sla_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `notification_settings.notify_deal_stage_change` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `sales_scripts.stage` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `smart_reminders.status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `webhook_logs.response_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `_dormant.deals.sla_status` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `lead_history.stage_anterior_id` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `lead_history.stage_novo_id` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `acesso_usuario.situacao` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- `tarefas.status_mudou_em` é uma coluna de status sem enum/CHECK — os valores válidos e as transições permitidas não estão no banco.
- 494/618 tabelas sem `COMMENT ON TABLE` — o significado de negócio não está no schema: `_migration_cdc_checkpoint`, `abm_account_plans`, `abm_accounts`, `abm_buying_committee`, `abm_campaigns`, `abm_whitespace_opportunities`, `activities`, `ai_recommendation_audit_logs`, `ai_recommendation_audit_logs_v2`, `ai_recommendation_logs`, `ai_tone_preferences`, `alerts` …
- Há tabelas usadas no código sem migration no repo — o schema real pode ter sido alterado pelo painel.

## Regras manuais presentes

- `manual/regras.md`
