# CHANGELOG do snapshot Supabase

Diff semântico gerado a cada coleta em que algo mudou.

## 2026-12-07 01:50 UTC

- **colunas** adicionado (41): `public.carteira_protecoes.company_id`, `public.carteira_protecoes.created_at`, `public.carteira_protecoes.criada_por`, `public.carteira_protecoes.customer_id`, `public.carteira_protecoes.encerrada_em`, `public.carteira_protecoes.encerrada_por`, `public.carteira_protecoes.expira_em`, `public.carteira_protecoes.id`, `public.carteira_protecoes.motivo_fim`, `public.carteira_protecoes.protegida_em`, `public.carteira_protecoes.vendedor_id`, `public.companies.ic_reprovada_em`, `public.companies.ic_reprovada_motivo`, `public.companies.ic_reprovada_por`, `public.customers.cadastrado_por_id`, `public.customers.cadastro_vendedor_em`, `public.customers.origem_cadastro`, `public.v_bitrix_coverage.com_vinculo`, `public.v_bitrix_coverage.sem_vinculo`, `public.v_bitrix_coverage.total`, `public.validacoes_ic.atraso_registrado_em`, `public.validacoes_ic.company_id`, `public.validacoes_ic.customer_id`, `public.validacoes_ic.decidido_em`, `public.validacoes_ic.decidido_por`, `public.validacoes_ic.entrou_em`, `public.validacoes_ic.id`, `public.validacoes_ic.motivo`, `public.validacoes_ic.prazo`, `public.validacoes_ic.status`, `public.validacoes_ic.vendedor_id`, `public.vw_produtos.ativo`, `public.vw_produtos.atualizado_em`, `public.vw_produtos.categoria`, `public.vw_produtos.codigo`, `public.vw_produtos.descricao`, `public.vw_produtos.estoque`, `public.vw_produtos.estoque_minimo`, `public.vw_produtos.id`, `public.vw_produtos.nome` … (+1)
- **constraints** adicionado (15): `public.carteira_protecoes.carteira_protecoes_company_id_fkey`, `public.carteira_protecoes.carteira_protecoes_customer_id_fkey`, `public.carteira_protecoes.carteira_protecoes_fim_coerente`, `public.carteira_protecoes.carteira_protecoes_motivo_fim_check`, `public.carteira_protecoes.carteira_protecoes_pkey`, `public.carteira_protecoes.carteira_protecoes_prazo`, `public.carteira_protecoes.carteira_protecoes_vendedor_id_fkey`, `public.customers.customers_cadastrado_por_id_fkey`, `public.customers.customers_origem_cadastro_check`, `public.validacoes_ic.validacoes_ic_company_id_fkey`, `public.validacoes_ic.validacoes_ic_customer_id_fkey`, `public.validacoes_ic.validacoes_ic_pkey`, `public.validacoes_ic.validacoes_ic_reprovacao_com_motivo`, `public.validacoes_ic.validacoes_ic_status_check`, `public.validacoes_ic.validacoes_ic_vendedor_id_fkey`
- **constraints** alterado (1): `public.rodizio_execucoes.rodizio_execucoes_modo_check`
- **cron jobs** adicionado (2): `3697:singu-carteira-protecoes`, `3698:singu-carteira-validacao-ic`
- **functions** adicionado (15): `public.carteira_desproteger(p_customer_id uuid)`, `public.carteira_enviar_validacao_ic()`, `public.carteira_expirar_protecoes()`, `public.carteira_proteger(p_customer_id uuid)`, `public.fn_eh_inteligencia_comercial()`, `public.fn_pode_ver_reprovadas_ic()`, `public.fn_rodizio_cliente_retido(p_customer_id uuid)`, `public.fn_rodizio_trava_motivo(p_exigir_liberado boolean)`, `public.fn_usuario_app_id()`, `public.ic_aprovar(p_validacao_id uuid)`, `public.ic_reprovar(p_validacao_id uuid, p_motivo text)`, `public.rodizio_definir_liberado(p_liberado boolean)`, `public.trg_fn_carteira_protecao_compra()`, `public.trg_fn_empresa_nova_vendedor()`, `public.trg_fn_validacao_ic_compra()`
- **functions** alterado (13): `public.cron_rodizio_closer_tick()`, `public.cron_rodizio_sdr_tick()`, `public.fn_carga_atual_closer(p_vendedor_id integer)`, `public.fn_proximo_closer(p_customer_id uuid)`, `public.fn_segmento_cliente(p_customer_id uuid)`, `public.has_role(_user_id uuid, _role app_role)`, `public.rodizio_aprovar_bloqueio(p_customer_id uuid, p_aprovado_por_id integer)`, `public.rodizio_bloquear_cliente(p_customer_id uuid, p_dias integer, p_motivo text, p_solicitado_por_id integer)`, `public.rodizio_closer_executar(p_modo text, p_limit integer, p_executado_por_id integer)`, `public.rodizio_closer_rotacionar_cliente(p_customer_id uuid, p_execucao_id uuid, p_motivo_entrada text)`, `public.rodizio_sdr_executar(p_modo text, p_limit integer, p_executado_por_id integer)`, `public.rodizio_sugerir_distribuicao(p_onda integer, p_filtros jsonb, p_criado_por_id integer)`, `public.trg_after_purchase()`
- **grants** adicionado (8): `public.carteira_protecoes:authenticated`, `public.carteira_protecoes:service_role`, `public.v_bitrix_coverage:authenticated`, `public.v_bitrix_coverage:service_role`, `public.validacoes_ic:authenticated`, `public.validacoes_ic:service_role`, `public.vw_produtos:authenticated`, `public.vw_produtos:service_role`
- **indexes** adicionado (12): `public.carteira_protecoes_pkey`, `public.idx_carteira_protecoes_cliente`, `public.idx_carteira_protecoes_company`, `public.idx_carteira_protecoes_expira_ativas`, `public.idx_carteira_protecoes_vendedor_ativas`, `public.idx_customers_origem_cadastro`, `public.idx_validacoes_ic_cliente`, `public.idx_validacoes_ic_company`, `public.idx_validacoes_ic_pendente_prazo`, `public.uq_carteira_protecoes_ativa_cliente`, `public.uq_validacoes_ic_pendente_cliente`, `public.validacoes_ic_pkey`
- **lints** adicionado (2): `fk_without_index:public.customers.customers_cadastrado_por_id_fkey`, `fk_without_index:public.validacoes_ic.validacoes_ic_vendedor_id_fkey`
- **migrations** adicionado (9): `20261206210000_rodizio_trava_sem_compras_e_liberado`, `20261206210100_rodizio_gira_para_sempre`, `20261206210200_rodizio_teto_onda_100`, `20261206210300_carteira_20_protegidas`, `20261206210400_app_role_inteligencia_comercial`, `20261206210500_empresa_nova_vendedor_validacao_ic`, `20261207010325_vw_produtos_para_aba_erp`, `20261207010348_vw_produtos_somente_leitura`, `20261207011611_v_bitrix_coverage_para_qualidade_cadastral`
- **policies (RLS)** adicionado (4): `public.carteira_protecoes.carteira_protecoes_select`, `public.companies.companies_ic_fila_select`, `public.companies.companies_reprovada_ic_restrita`, `public.validacoes_ic.validacoes_ic_select`
- **tabelas** adicionado (2): `public.carteira_protecoes`, `public.validacoes_ic`
- **triggers** adicionado (3): `public.companies.trg_companies_empresa_nova_vendedor`, `public.customer_purchases.trg_customer_purchases_cancela_validacao_ic`, `public.customer_purchases.trg_customer_purchases_encerra_protecao`
- **types/enums** alterado (1): `public.app_role`
- **views** adicionado (2): `public.v_bitrix_coverage`, `public.vw_produtos`

## 2026-12-06 19:57 UTC

- **functions** adicionado (1): `public.get_rpc_catalog()`
- **functions** alterado (11): `public.get_churn_analysis(p_days_inactive integer)`, `public.get_companies_without_cnpj(p_limit integer)`, `public.get_inactive_companies(p_days integer, p_limit integer)`, `public.get_lead_grade_distribution()`, `public.get_leads_by_score(p_min_score integer, p_grade text, p_limit integer)`, `public.get_low_touch_customers(p_min_days integer)`, `public.get_orphan_contacts(p_limit integer)`, `public.get_stale_companies(p_days integer, p_limit integer)`, `public.get_top_companies_by_interactions(p_limit integer, p_days integer)`, `public.get_upsell_candidates(p_days integer)`, `public.has_role(_user_id uuid, _role app_role)`

## 2026-12-06 11:27 UTC

- **colunas** removido (12): `public.ai_gateway_metrics_2026_08.created_at`, `public.ai_gateway_metrics_2026_08.duration_ms`, `public.ai_gateway_metrics_2026_08.error_code`, `public.ai_gateway_metrics_2026_08.error_message`, `public.ai_gateway_metrics_2026_08.function_name`, `public.ai_gateway_metrics_2026_08.http_status`, `public.ai_gateway_metrics_2026_08.id`, `public.ai_gateway_metrics_2026_08.model`, `public.ai_gateway_metrics_2026_08.status`, `public.ai_gateway_metrics_2026_08.tokens_in`, `public.ai_gateway_metrics_2026_08.tokens_out`, `public.ai_gateway_metrics_2026_08.user_id`
- **constraints** removido (3): `public.ai_gateway_metrics_2026_08.ai_gateway_metrics_2026_08_pkey`, `public.ai_gateway_metrics_2026_08.ai_gateway_metrics_duration_ms_check`, `public.ai_gateway_metrics_2026_08.ai_gateway_metrics_status_check`
- **constraints** alterado (7): `public.companies.chk_companies_no_self_reference`, `public.csat_surveys.csat_surveys_answered_score_check`, `public.entity_relationships.entity_relationships_no_self`, `public.entity_relationships.entity_relationships_period_valid`, `public.incoming_webhooks.incoming_webhooks_active_signature_check`, `zapp_history.conversation_daily_summaries.chk_cds_period_order`, `zapp_history.messages.chk_content_or_media`
- **functions** alterado (8): `public.batch_calculate_customer_health(p_limit integer)`, `public.calculate_all_rfm()`, `public.calculate_closing_score(p_contact_id uuid)`, `public.get_customer_concentration()`, `public.get_funnel_leakage_analysis(p_days integer)`, `public.get_pareto_customers()`, `public.get_reactivation_candidates(p_days integer, p_limit integer)`, `public.log_audit(p_action text, p_table_name text, p_record_id text, p_old_data jsonb, p_new_data jsonb, p_user_id uuid)`
- **grants** removido (1): `public.ai_gateway_metrics_2026_08:service_role`
- **indexes** removido (3): `public.ai_gateway_metrics_2026_08_created_at_idx`, `public.ai_gateway_metrics_2026_08_function_name_created_at_idx`, `public.ai_gateway_metrics_2026_08_pkey`
- **tabelas** removido (1): `public.ai_gateway_metrics_2026_08`

## 2026-12-04 13:56 UTC

- **functions** alterado (1): `public.claim_validation_batch(p_batch_size integer, p_max_attempts integer)`
- **migrations** adicionado (2): `20261204100000_claim_validation_batch_reclaim_lease`, `20261204100100_claim_validation_batch_motivo_prazo`

## 2026-12-04 03:12 UTC

- **colunas** adicionado (11): `public.zz_rt_pol.created_at`, `public.zz_rt_pol.date_column`, `public.zz_rt_pol.description`, `public.zz_rt_pol.extra_where`, `public.zz_rt_pol.id`, `public.zz_rt_pol.is_active`, `public.zz_rt_pol.last_deleted_count`, `public.zz_rt_pol.last_run_at`, `public.zz_rt_pol.retention_days`, `public.zz_rt_pol.table_name`, `public.zz_rt_pol.updated_at`
- **constraints** adicionado (1): `public.zz_rt_pol.zz_rt_pol_pkey`
- **functions** alterado (2): `public.calculate_commission(p_deal_id uuid)`, `public.calculate_commission(p_vendedor_id integer, p_start_date date, p_end_date date, p_taxa_comissao numeric)`
- **grants** adicionado (2): `public.zz_rt_pol:authenticated`, `public.zz_rt_pol:service_role`
- **indexes** adicionado (2): `public.commissions_deal_id_unico`, `public.zz_rt_pol_pkey`
- **lints** adicionado (1): `rls_disabled:public.zz_rt_pol`
- **migrations** adicionado (1): `20261202165327_comissoes_indice_unico_por_negocio`
- **tabelas** adicionado (1): `public.zz_rt_pol`

## 2026-12-02 18:24 UTC

- **functions** alterado (1): `public.get_commission_dashboard(p_user_id uuid)`

## 2026-12-02 16:48 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages`
- **realtime** removido (7): `supabase_realtime_messages_publication:realtime.messages_2026_11_29`, `supabase_realtime_messages_publication:realtime.messages_2026_11_30`, `supabase_realtime_messages_publication:realtime.messages_2026_12_01`, `supabase_realtime_messages_publication:realtime.messages_2026_12_02`, `supabase_realtime_messages_publication:realtime.messages_2026_12_03`, `supabase_realtime_messages_publication:realtime.messages_2026_12_04`, `supabase_realtime_messages_publication:realtime.messages_2026_12_05`

## 2026-12-02 14:27 UTC

- **migrations** adicionado (372): `20260317190144_a4e52de8-ce69-4a34-b2aa-3a81dd6305e1`, `20260317195052_91a69f5c-0ce8-4b32-be8d-cf6d9ccb9151`, `20260317213221_22e14932-8ba7-4c40-9374-6d7c077b4387`, `20260317213904_b7db91ad-c01a-4755-b51f-34df9b789799`, `20260317221952_73349a79-72fb-4292-892f-fa03b2977368`, `20260323120657_a64efbcc-88c7-46fd-b522-372e63edc23d`, `20260323155106_4e591bd9-2acd-4735-a4f7-2f6008e560f8`, `20260326115100_ensure_company_rfm_scores`, `20260326234731_31c04988-7675-4baa-a736-d18d9911efeb`, `20260330000000_garante_disc_conversion_metrics_em_public`, `20260402123301_e6a8efeb-0ec9-4e77-bdec-10966cdc1afa`, `20260403144638_25854855-5b34-4fbc-9b6f-bdfa8e950f7e`, `20260404123624_53208658-f216-46cf-b6d2-aea745b0bd50`, `20260404124138_5a4a6795-2837-45fd-817b-44c9d202c17e`, `20260404201550_47ad4509-8ad7-4493-bf9c-36f9b9df4ace`, `20260404204619_c35b25cb-437b-4075-9769-e4db0895a925`, `20260405111318_2ac22269-ca81-4578-a660-bfacd831c1a5`, `20260405111331_79236437-6f2d-4585-97c9-19986a622a6b`, `20260405164938_6b232cf1-324d-4c28-88e7-3a339ac2d23e`, `20260407000000_restaura_tabelas_dormant_para_public`, `20260409235353_5dea94f8-196f-4ad2-8f46-b1c7d07e362f`, `20260411210744_09aca5e5-6ada-49f6-930e-916f55f104a3`, `20260411212046_c6a8c367-17de-4bf5-b40f-9c435f0288f4`, `20260412151802_5e3b71db-9c2a-4886-a09f-795123523359`, `20260412172243_058e8eb3-92c6-4d95-ac4a-ed79e57fb503`, `20260412231633_d477ce73-5ec8-4e88-93b8-c79303f55956`, `20260415120833_e55f2b97-efe3-44bf-8627-f4fb7980a9d0`, `20260415120848_cd0e6e2d-0913-4a78-aeba-56acdb32308c`, `20260415123115_30dcc732-370f-4502-9f70-69eb4b3c43bb`, `20260415123945_043eaf7c-59eb-49a1-b8f2-fe67fa10deba`, `20260415233816_bf8ddb84-c73e-4d23-a2b0-c3c0f8fdfcc8`, `20260415235103_6d9257c6-3b63-4b05-a35a-384e81da7994`, `20260415235526_4b3e9bdb-f907-4460-a16a-ffe6fa89f2c8`, `20260416005302_557a4633-8c05-46e2-9b4a-31f1341c9540`, `20260416010445_9a3f6954-e1af-452c-88a4-c32d997a2865`, `20260416010854_953141e5-cb6c-41fc-b6f3-4d6cd22f434d`, `20260416013658_9e847ea5-9b59-4ccf-8b48-631aa6cb2539`, `20260416025140_c0179f4c-b812-4504-8844-d344c80d5496`, `20260416104818_95605e2c-6ea2-4fb3-a68a-6940936df0d9`, `20260416105042_5b9c5d2b-01c4-4835-9445-d798c67a0f5f` … (+332)
- **migrations** removido (1): `20261124120000_`

## 2026-12-02 13:20 UTC

- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_28`

## 2026-12-02 12:26 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_12_05`

## 2026-12-01 18:21 UTC

- **functions** alterado (1): `public.coop003_exec(p_data text)`
- **migrations** adicionado (1): `20261201023500_registra_coop003_exec`

## 2026-12-01 11:30 UTC

- **functions** alterado (2): `public.get_access_audit_log(p_user_id uuid, p_entity_type text, p_days integer, p_limit integer)`, `public.singu_interactions_compat_sync()`
- **indexes** adicionado (1): `public.idx_audit_log_entity_id`
- **migrations** adicionado (2): `20261201101740_normaliza_sentiment_interactions`, `20261201102144_indice_audit_log_entity_id`

## 2026-12-01 10:17 UTC

- **lints** adicionado (14): `policy_auth_fn_not_wrapped:storage.objects.company-logos_owner_delete`, `policy_auth_fn_not_wrapped:storage.objects.company-logos_owner_insert`, `policy_auth_fn_not_wrapped:storage.objects.company-logos_owner_update`, `policy_auth_fn_not_wrapped:storage.objects.contact-avatars_owner_delete`, `policy_auth_fn_not_wrapped:storage.objects.contact-avatars_owner_insert`, `policy_auth_fn_not_wrapped:storage.objects.contact-avatars_owner_update`, `policy_auth_fn_not_wrapped:storage.objects.interaction-attachments_owner_delete`, `policy_auth_fn_not_wrapped:storage.objects.interaction-attachments_owner_insert`, `policy_auth_fn_not_wrapped:storage.objects.interaction-attachments_owner_read`, `policy_auth_fn_not_wrapped:storage.objects.interaction-attachments_owner_update`, `policy_auth_fn_not_wrapped:storage.objects.interaction-audios_owner_delete`, `policy_auth_fn_not_wrapped:storage.objects.interaction-audios_owner_insert`, `policy_auth_fn_not_wrapped:storage.objects.interaction-audios_owner_read`, `policy_auth_fn_not_wrapped:storage.objects.interaction-audios_owner_update`
- **migrations** adicionado (1): `20261201092455_cria_buckets_anexo_audio_avatar_logo`
- **policies (RLS)** adicionado (16): `storage.objects.company-logos_owner_delete`, `storage.objects.company-logos_owner_insert`, `storage.objects.company-logos_owner_update`, `storage.objects.company-logos_public_read`, `storage.objects.contact-avatars_owner_delete`, `storage.objects.contact-avatars_owner_insert`, `storage.objects.contact-avatars_owner_update`, `storage.objects.contact-avatars_public_read`, `storage.objects.interaction-attachments_owner_delete`, `storage.objects.interaction-attachments_owner_insert`, `storage.objects.interaction-attachments_owner_read`, `storage.objects.interaction-attachments_owner_update`, `storage.objects.interaction-audios_owner_delete`, `storage.objects.interaction-audios_owner_insert`, `storage.objects.interaction-audios_owner_read`, `storage.objects.interaction-audios_owner_update`
- **storage buckets** adicionado (4): `company-logos`, `contact-avatars`, `interaction-attachments`, `interaction-audios`

## 2026-12-01 03:22 UTC

- **constraints** alterado (1): `public.alerts.alerts_type_check`
- **functions** alterado (1): `public._connection_encryption_key()`
- **migrations** adicionado (1): `20261201023043_alerts_type_check_aceita_tipos_dos_produtores`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_27`

## 2026-12-01 02:25 UTC

- **colunas** adicionado (12): `public.metaprogram_analysis.difference_score`, `public.metaprogram_analysis.difference_words`, `public.metaprogram_analysis.general_score`, `public.metaprogram_analysis.general_words`, `public.metaprogram_analysis.proactive_score`, `public.metaprogram_analysis.proactive_words`, `public.metaprogram_analysis.reactive_score`, `public.metaprogram_analysis.reactive_words`, `public.metaprogram_analysis.sameness_score`, `public.metaprogram_analysis.sameness_words`, `public.metaprogram_analysis.specific_score`, `public.metaprogram_analysis.specific_words`
- **functions** adicionado (1): `public._connection_encryption_key()`
- **functions** removido (1): `public.complete_task(p_task_id uuid)`
- **functions** alterado (2): `public.assert_task_access(p_task_id uuid)`, `public.complete_task(p_task_id uuid, p_notes text)`
- **migrations** adicionado (3): `20261201013002_fix_complete_task_assinatura_unica`, `20261201015644_connection_encryption_key_via_vault`, `20261201020401_metaprogram_analysis_12_eixos`
- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_12_04`
- **vault secrets (nomes)** adicionado (1): `connection_encryption_key`

## 2026-11-30 11:14 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_12_03`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_26`

## 2026-11-29 09:13 UTC

- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_25`

## 2026-11-29 06:21 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_12_02`

## 2026-11-28 20:13 UTC

- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_24`

## 2026-11-28 19:12 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_12_01`

## 2026-11-27 01:14 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_30`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_23`

## 2026-11-27 00:32 UTC

- **functions** alterado (7): `public.assert_contact_access(p_contact_id uuid)`, `public.assert_self_user_id(p_user_id uuid)`, `public.calculate_eq_score(p_contact_id uuid)`, `public.create_smart_reminder(p_user_id uuid, p_title character varying, p_remind_at timestamp with time zone, p_contact_id uuid, p_description text, p_reminder_type character varying, p_priority character varying, p_suggested_actions text[])`, `public.generate_pre_contact_briefing(p_contact_id uuid, p_contact_type character varying, p_user_id uuid)`, `public.get_best_closing_moment(p_contact_id uuid)`, `public.set_owner_from_contact()`

## 2026-11-26 23:13 UTC

- **functions** alterado (4): `public.create_smart_reminder(p_user_id uuid, p_title character varying, p_remind_at timestamp with time zone, p_contact_id uuid, p_description text, p_reminder_type character varying, p_priority character varying, p_suggested_actions text[])`, `public.generate_pre_contact_briefing(p_contact_id uuid, p_contact_type character varying, p_user_id uuid)`, `public.get_best_closing_moment(p_contact_id uuid)`, `public.set_owner_from_contact()`

## 2026-11-26 22:18 UTC

- **colunas** adicionado (419): `public.closing_moment_analysis.analyzed_at`, `public.closing_moment_analysis.avoid_topics`, `public.closing_moment_analysis.best_days`, `public.closing_moment_analysis.best_time_ranges`, `public.closing_moment_analysis.buying_signals_count`, `public.closing_moment_analysis.contact_id`, `public.closing_moment_analysis.created_at`, `public.closing_moment_analysis.emotional_readiness`, `public.closing_moment_analysis.engagement_level`, `public.closing_moment_analysis.id`, `public.closing_moment_analysis.is_current`, `public.closing_moment_analysis.key_talking_points`, `public.closing_moment_analysis.objections_resolved_pct`, `public.closing_moment_analysis.opportunity_window_end`, `public.closing_moment_analysis.opportunity_window_start`, `public.closing_moment_analysis.positive_signals`, `public.closing_moment_analysis.recommended_approach`, `public.closing_moment_analysis.recommended_timing`, `public.closing_moment_analysis.risk_factors`, `public.closing_moment_analysis.risk_of_losing`, `public.closing_moment_analysis.timing_score`, `public.closing_moment_analysis.updated_at`, `public.closing_moment_analysis.user_id`, `public.closing_moment_analysis.valid_until`, `public.closing_moment_analysis.warning_signals`, `public.closing_moment_analysis.window_confidence`, `public.contact_communication_style.analyzed_at`, `public.contact_communication_style.confidence_level`, `public.contact_communication_style.contact_id`, `public.contact_communication_style.created_at`, `public.contact_communication_style.decision_style`, `public.contact_communication_style.detail_preference`, `public.contact_communication_style.disengagement_triggers`, `public.contact_communication_style.engagement_triggers`, `public.contact_communication_style.favorite_expressions`, `public.contact_communication_style.frequent_words`, `public.contact_communication_style.id`, `public.contact_communication_style.is_current`, `public.contact_communication_style.mirroring_tips`, `public.contact_communication_style.pace` … (+379)
- **colunas** removido (419): `_dormant.closing_moment_analysis.analyzed_at`, `_dormant.closing_moment_analysis.avoid_topics`, `_dormant.closing_moment_analysis.best_days`, `_dormant.closing_moment_analysis.best_time_ranges`, `_dormant.closing_moment_analysis.buying_signals_count`, `_dormant.closing_moment_analysis.contact_id`, `_dormant.closing_moment_analysis.created_at`, `_dormant.closing_moment_analysis.emotional_readiness`, `_dormant.closing_moment_analysis.engagement_level`, `_dormant.closing_moment_analysis.id`, `_dormant.closing_moment_analysis.is_current`, `_dormant.closing_moment_analysis.key_talking_points`, `_dormant.closing_moment_analysis.objections_resolved_pct`, `_dormant.closing_moment_analysis.opportunity_window_end`, `_dormant.closing_moment_analysis.opportunity_window_start`, `_dormant.closing_moment_analysis.positive_signals`, `_dormant.closing_moment_analysis.recommended_approach`, `_dormant.closing_moment_analysis.recommended_timing`, `_dormant.closing_moment_analysis.risk_factors`, `_dormant.closing_moment_analysis.risk_of_losing`, `_dormant.closing_moment_analysis.timing_score`, `_dormant.closing_moment_analysis.updated_at`, `_dormant.closing_moment_analysis.user_id`, `_dormant.closing_moment_analysis.valid_until`, `_dormant.closing_moment_analysis.warning_signals`, `_dormant.closing_moment_analysis.window_confidence`, `_dormant.contact_communication_style.analyzed_at`, `_dormant.contact_communication_style.confidence_level`, `_dormant.contact_communication_style.contact_id`, `_dormant.contact_communication_style.created_at`, `_dormant.contact_communication_style.decision_style`, `_dormant.contact_communication_style.detail_preference`, `_dormant.contact_communication_style.disengagement_triggers`, `_dormant.contact_communication_style.engagement_triggers`, `_dormant.contact_communication_style.favorite_expressions`, `_dormant.contact_communication_style.frequent_words`, `_dormant.contact_communication_style.id`, `_dormant.contact_communication_style.is_current`, `_dormant.contact_communication_style.mirroring_tips`, `_dormant.contact_communication_style.pace` … (+379)
- **constraints** adicionado (122): `public.closing_moment_analysis.closing_moment_analysis_contact_id_fkey`, `public.closing_moment_analysis.closing_moment_analysis_pkey`, `public.closing_moment_analysis.closing_moment_analysis_timing_score_check`, `public.closing_moment_analysis.closing_moment_analysis_user_id_fkey`, `public.contact_communication_style.contact_communication_style_contact_id_fkey`, `public.contact_communication_style.contact_communication_style_pkey`, `public.contact_communication_style.contact_communication_style_user_id_fkey`, `public.contact_eq_scores.contact_eq_scores_contact_id_fkey`, `public.contact_eq_scores.contact_eq_scores_eq_score_check`, `public.contact_eq_scores.contact_eq_scores_pkey`, `public.contact_eq_scores.contact_eq_scores_relationship_management_score_check`, `public.contact_eq_scores.contact_eq_scores_self_awareness_score_check`, `public.contact_eq_scores.contact_eq_scores_self_management_score_check`, `public.contact_eq_scores.contact_eq_scores_social_awareness_score_check`, `public.contact_eq_scores.contact_eq_scores_user_id_fkey`, `public.contact_trigger_preferences.contact_trigger_preferences_contact_id_fkey`, `public.contact_trigger_preferences.contact_trigger_preferences_pkey`, `public.contact_trigger_preferences.contact_trigger_preferences_preferred_intensity_check`, `public.contact_trigger_preferences.contact_trigger_preferences_user_id_fkey`, `public.contact_values.contact_values_category_check`, `public.contact_values.contact_values_confidence_check`, `public.contact_values.contact_values_contact_id_fkey`, `public.contact_values.contact_values_discovered_in_interaction_id_fkey`, `public.contact_values.contact_values_importance_check`, `public.contact_values.contact_values_pkey`, `public.contact_values.contact_values_user_id_fkey`, `public.digest_history.digest_history_pkey`, `public.digest_history.digest_history_user_id_fkey`, `public.disc_assessments.disc_assessments_assessment_method_check`, `public.disc_assessments.disc_assessments_c_score_check`, `public.disc_assessments.disc_assessments_confidence_check`, `public.disc_assessments.disc_assessments_contact_id_fkey`, `public.disc_assessments.disc_assessments_d_score_check`, `public.disc_assessments.disc_assessments_i_score_check`, `public.disc_assessments.disc_assessments_pkey`, `public.disc_assessments.disc_assessments_primary_profile_check`, `public.disc_assessments.disc_assessments_s_score_check`, `public.disc_assessments.disc_assessments_secondary_profile_check`, `public.disc_assessments.disc_assessments_user_id_fkey`, `public.disc_assessments.disc_assessments_validated_by_fkey` … (+82)
- **constraints** removido (122): `_dormant.closing_moment_analysis.closing_moment_analysis_contact_id_fkey`, `_dormant.closing_moment_analysis.closing_moment_analysis_pkey`, `_dormant.closing_moment_analysis.closing_moment_analysis_timing_score_check`, `_dormant.closing_moment_analysis.closing_moment_analysis_user_id_fkey`, `_dormant.contact_communication_style.contact_communication_style_contact_id_fkey`, `_dormant.contact_communication_style.contact_communication_style_pkey`, `_dormant.contact_communication_style.contact_communication_style_user_id_fkey`, `_dormant.contact_eq_scores.contact_eq_scores_contact_id_fkey`, `_dormant.contact_eq_scores.contact_eq_scores_eq_score_check`, `_dormant.contact_eq_scores.contact_eq_scores_pkey`, `_dormant.contact_eq_scores.contact_eq_scores_relationship_management_score_check`, `_dormant.contact_eq_scores.contact_eq_scores_self_awareness_score_check`, `_dormant.contact_eq_scores.contact_eq_scores_self_management_score_check`, `_dormant.contact_eq_scores.contact_eq_scores_social_awareness_score_check`, `_dormant.contact_eq_scores.contact_eq_scores_user_id_fkey`, `_dormant.contact_trigger_preferences.contact_trigger_preferences_contact_id_fkey`, `_dormant.contact_trigger_preferences.contact_trigger_preferences_pkey`, `_dormant.contact_trigger_preferences.contact_trigger_preferences_preferred_intensity_check`, `_dormant.contact_trigger_preferences.contact_trigger_preferences_user_id_fkey`, `_dormant.contact_values.contact_values_category_check`, `_dormant.contact_values.contact_values_confidence_check`, `_dormant.contact_values.contact_values_contact_id_fkey`, `_dormant.contact_values.contact_values_discovered_in_interaction_id_fkey`, `_dormant.contact_values.contact_values_importance_check`, `_dormant.contact_values.contact_values_pkey`, `_dormant.contact_values.contact_values_user_id_fkey`, `_dormant.digest_history.digest_history_pkey`, `_dormant.digest_history.digest_history_user_id_fkey`, `_dormant.disc_assessments.disc_assessments_assessment_method_check`, `_dormant.disc_assessments.disc_assessments_c_score_check`, `_dormant.disc_assessments.disc_assessments_confidence_check`, `_dormant.disc_assessments.disc_assessments_contact_id_fkey`, `_dormant.disc_assessments.disc_assessments_d_score_check`, `_dormant.disc_assessments.disc_assessments_i_score_check`, `_dormant.disc_assessments.disc_assessments_pkey`, `_dormant.disc_assessments.disc_assessments_primary_profile_check`, `_dormant.disc_assessments.disc_assessments_s_score_check`, `_dormant.disc_assessments.disc_assessments_secondary_profile_check`, `_dormant.disc_assessments.disc_assessments_user_id_fkey`, `_dormant.disc_assessments.disc_assessments_validated_by_fkey` … (+82)
- **constraints** alterado (5): `_dormant.deals.deals_lead_id_fkey`, `_dormant.eq_pillar_details.eq_pillar_details_eq_score_id_fkey`, `_dormant.lead_history.lead_history_lead_id_fkey`, `_dormant.tasks.tasks_lead_id_fkey`, `_dormant.workflow_executions.workflow_executions_lead_id_fkey`
- **functions** adicionado (1): `public.set_owner_from_contact()`
- **functions** alterado (5): `public.gerar_codigo_lead()`, `public.get_data_quality_metrics()`, `public.registrar_lead_history()`, `public.trg_pix_accounts_updated_at()`, `public.update_updated_at_column()`
- **grants** adicionado (44): `public.closing_moment_analysis:authenticated`, `public.closing_moment_analysis:service_role`, `public.contact_communication_style:authenticated`, `public.contact_communication_style:service_role`, `public.contact_eq_scores:authenticated`, `public.contact_eq_scores:service_role`, `public.contact_trigger_preferences:authenticated`, `public.contact_trigger_preferences:service_role`, `public.contact_values:authenticated`, `public.contact_values:service_role`, `public.digest_history:authenticated`, `public.digest_history:service_role`, `public.disc_assessments:authenticated`, `public.disc_assessments:service_role`, `public.emotional_trend_snapshots:authenticated`, `public.emotional_trend_snapshots:service_role`, `public.leads:authenticated`, `public.leads:service_role`, `public.notification_settings:authenticated`, `public.notification_settings:service_role`, `public.objections:authenticated`, `public.objections:service_role`, `public.pix_accounts:authenticated`, `public.pix_accounts:service_role`, `public.pre_contact_briefings:authenticated`, `public.pre_contact_briefings:service_role`, `public.rapport_score_history:authenticated`, `public.rapport_score_history:service_role`, `public.satisfaction_scores:authenticated`, `public.satisfaction_scores:service_role`, `public.shared_interests:authenticated`, `public.shared_interests:service_role`, `public.smart_reminders:authenticated`, `public.smart_reminders:service_role`, `public.trigger_templates:authenticated`, `public.trigger_templates:service_role`, `public.trigger_usage_log:authenticated`, `public.trigger_usage_log:service_role`, `public.user_contacts_link:authenticated`, `public.user_contacts_link:service_role` … (+4)
- **grants** removido (66): `_dormant.closing_moment_analysis:anon`, `_dormant.closing_moment_analysis:authenticated`, `_dormant.closing_moment_analysis:service_role`, `_dormant.contact_communication_style:anon`, `_dormant.contact_communication_style:authenticated`, `_dormant.contact_communication_style:service_role`, `_dormant.contact_eq_scores:anon`, `_dormant.contact_eq_scores:authenticated`, `_dormant.contact_eq_scores:service_role`, `_dormant.contact_trigger_preferences:anon`, `_dormant.contact_trigger_preferences:authenticated`, `_dormant.contact_trigger_preferences:service_role`, `_dormant.contact_values:anon`, `_dormant.contact_values:authenticated`, `_dormant.contact_values:service_role`, `_dormant.digest_history:anon`, `_dormant.digest_history:authenticated`, `_dormant.digest_history:service_role`, `_dormant.disc_assessments:anon`, `_dormant.disc_assessments:authenticated`, `_dormant.disc_assessments:service_role`, `_dormant.emotional_trend_snapshots:anon`, `_dormant.emotional_trend_snapshots:authenticated`, `_dormant.emotional_trend_snapshots:service_role`, `_dormant.leads:anon`, `_dormant.leads:authenticated`, `_dormant.leads:service_role`, `_dormant.notification_settings:anon`, `_dormant.notification_settings:authenticated`, `_dormant.notification_settings:service_role`, `_dormant.objections:anon`, `_dormant.objections:authenticated`, `_dormant.objections:service_role`, `_dormant.pix_accounts:anon`, `_dormant.pix_accounts:authenticated`, `_dormant.pix_accounts:service_role`, `_dormant.pre_contact_briefings:anon`, `_dormant.pre_contact_briefings:authenticated`, `_dormant.pre_contact_briefings:service_role`, `_dormant.rapport_score_history:anon` … (+26)
- **indexes** adicionado (30): `public.closing_moment_analysis_pkey`, `public.contact_communication_style_pkey`, `public.contact_eq_scores_pkey`, `public.contact_trigger_preferences_pkey`, `public.contact_values_pkey`, `public.digest_history_pkey`, `public.disc_assessments_pkey`, `public.emotional_trend_snapshots_pkey`, `public.idx_notif_settings_user`, `public.idx_pix_company`, `public.idx_trigger_prefs_unique`, `public.idx_user_disc_current`, `public.idx_vak_unique`, `public.leads_codigo_key`, `public.leads_pkey`, `public.notification_settings_pkey`, `public.objections_pkey`, `public.pix_accounts_pkey`, `public.pre_contact_briefings_pkey`, `public.rapport_score_history_pkey`, `public.satisfaction_scores_pkey`, `public.shared_interests_pkey`, `public.smart_reminders_pkey`, `public.trigger_templates_pkey`, `public.trigger_usage_log_pkey`, `public.uq_pix_chave_ativa`, `public.user_contacts_link_pkey`, `public.user_contacts_link_user_id_contact_id_key`, `public.user_disc_profile_pkey`, `public.vak_profiles_pkey`
- **indexes** removido (30): `_dormant.closing_moment_analysis_pkey`, `_dormant.contact_communication_style_pkey`, `_dormant.contact_eq_scores_pkey`, `_dormant.contact_trigger_preferences_pkey`, `_dormant.contact_values_pkey`, `_dormant.digest_history_pkey`, `_dormant.disc_assessments_pkey`, `_dormant.emotional_trend_snapshots_pkey`, `_dormant.idx_notif_settings_user`, `_dormant.idx_pix_company`, `_dormant.idx_trigger_prefs_unique`, `_dormant.idx_user_disc_current`, `_dormant.idx_vak_unique`, `_dormant.leads_codigo_key`, `_dormant.leads_pkey`, `_dormant.notification_settings_pkey`, `_dormant.objections_pkey`, `_dormant.pix_accounts_pkey`, `_dormant.pre_contact_briefings_pkey`, `_dormant.rapport_score_history_pkey`, `_dormant.satisfaction_scores_pkey`, `_dormant.shared_interests_pkey`, `_dormant.smart_reminders_pkey`, `_dormant.trigger_templates_pkey`, `_dormant.trigger_usage_log_pkey`, `_dormant.uq_pix_chave_ativa`, `_dormant.user_contacts_link_pkey`, `_dormant.user_contacts_link_user_id_contact_id_key`, `_dormant.user_disc_profile_pkey`, `_dormant.vak_profiles_pkey`
- **lints** adicionado (45): `fk_without_index:public.closing_moment_analysis.closing_moment_analysis_contact_id_fkey`, `fk_without_index:public.closing_moment_analysis.closing_moment_analysis_user_id_fkey`, `fk_without_index:public.contact_communication_style.contact_communication_style_contact_id_fkey`, `fk_without_index:public.contact_communication_style.contact_communication_style_user_id_fkey`, `fk_without_index:public.contact_eq_scores.contact_eq_scores_contact_id_fkey`, `fk_without_index:public.contact_eq_scores.contact_eq_scores_user_id_fkey`, `fk_without_index:public.contact_trigger_preferences.contact_trigger_preferences_user_id_fkey`, `fk_without_index:public.contact_values.contact_values_contact_id_fkey`, `fk_without_index:public.contact_values.contact_values_discovered_in_interaction_id_fkey`, `fk_without_index:public.contact_values.contact_values_user_id_fkey`, `fk_without_index:public.digest_history.digest_history_user_id_fkey`, `fk_without_index:public.disc_assessments.disc_assessments_contact_id_fkey`, `fk_without_index:public.disc_assessments.disc_assessments_user_id_fkey`, `fk_without_index:public.disc_assessments.disc_assessments_validated_by_fkey`, `fk_without_index:public.emotional_trend_snapshots.emotional_trend_snapshots_contact_id_fkey`, `fk_without_index:public.emotional_trend_snapshots.emotional_trend_snapshots_user_id_fkey`, `fk_without_index:public.leads.leads_company_id_fkey`, `fk_without_index:public.leads.leads_contact_id_fkey`, `fk_without_index:public.leads.leads_pipeline_id_fkey`, `fk_without_index:public.leads.leads_source_id_fkey`, `fk_without_index:public.leads.leads_stage_id_fkey`, `fk_without_index:public.objections.objections_contact_id_fkey`, `fk_without_index:public.objections.objections_interaction_id_fkey`, `fk_without_index:public.objections.objections_user_id_fkey`, `fk_without_index:public.pre_contact_briefings.pre_contact_briefings_contact_id_fkey`, `fk_without_index:public.pre_contact_briefings.pre_contact_briefings_user_id_fkey`, `fk_without_index:public.rapport_score_history.rapport_score_history_contact_id_fkey`, `fk_without_index:public.rapport_score_history.rapport_score_history_user_id_fkey`, `fk_without_index:public.satisfaction_scores.satisfaction_scores_company_id_fkey`, `fk_without_index:public.satisfaction_scores.satisfaction_scores_contact_id_fkey`, `fk_without_index:public.satisfaction_scores.satisfaction_scores_user_id_fkey`, `fk_without_index:public.shared_interests.shared_interests_contact_id_fkey`, `fk_without_index:public.shared_interests.shared_interests_user_id_fkey`, `fk_without_index:public.smart_reminders.smart_reminders_company_id_fkey`, `fk_without_index:public.smart_reminders.smart_reminders_contact_id_fkey`, `fk_without_index:public.smart_reminders.smart_reminders_interaction_id_fkey`, `fk_without_index:public.smart_reminders.smart_reminders_user_id_fkey`, `fk_without_index:public.trigger_templates.trigger_templates_created_by_fkey`, `fk_without_index:public.trigger_templates.trigger_templates_trigger_type_id_fkey`, `fk_without_index:public.trigger_usage_log.trigger_usage_log_contact_id_fkey` … (+5)
- **lints** removido (45): `fk_without_index:_dormant.closing_moment_analysis.closing_moment_analysis_contact_id_fkey`, `fk_without_index:_dormant.closing_moment_analysis.closing_moment_analysis_user_id_fkey`, `fk_without_index:_dormant.contact_communication_style.contact_communication_style_contact_id_fkey`, `fk_without_index:_dormant.contact_communication_style.contact_communication_style_user_id_fkey`, `fk_without_index:_dormant.contact_eq_scores.contact_eq_scores_contact_id_fkey`, `fk_without_index:_dormant.contact_eq_scores.contact_eq_scores_user_id_fkey`, `fk_without_index:_dormant.contact_trigger_preferences.contact_trigger_preferences_user_id_fkey`, `fk_without_index:_dormant.contact_values.contact_values_contact_id_fkey`, `fk_without_index:_dormant.contact_values.contact_values_discovered_in_interaction_id_fkey`, `fk_without_index:_dormant.contact_values.contact_values_user_id_fkey`, `fk_without_index:_dormant.digest_history.digest_history_user_id_fkey`, `fk_without_index:_dormant.disc_assessments.disc_assessments_contact_id_fkey`, `fk_without_index:_dormant.disc_assessments.disc_assessments_user_id_fkey`, `fk_without_index:_dormant.disc_assessments.disc_assessments_validated_by_fkey`, `fk_without_index:_dormant.emotional_trend_snapshots.emotional_trend_snapshots_contact_id_fkey`, `fk_without_index:_dormant.emotional_trend_snapshots.emotional_trend_snapshots_user_id_fkey`, `fk_without_index:_dormant.leads.leads_company_id_fkey`, `fk_without_index:_dormant.leads.leads_contact_id_fkey`, `fk_without_index:_dormant.leads.leads_pipeline_id_fkey`, `fk_without_index:_dormant.leads.leads_source_id_fkey`, `fk_without_index:_dormant.leads.leads_stage_id_fkey`, `fk_without_index:_dormant.objections.objections_contact_id_fkey`, `fk_without_index:_dormant.objections.objections_interaction_id_fkey`, `fk_without_index:_dormant.objections.objections_user_id_fkey`, `fk_without_index:_dormant.pre_contact_briefings.pre_contact_briefings_contact_id_fkey`, `fk_without_index:_dormant.pre_contact_briefings.pre_contact_briefings_user_id_fkey`, `fk_without_index:_dormant.rapport_score_history.rapport_score_history_contact_id_fkey`, `fk_without_index:_dormant.rapport_score_history.rapport_score_history_user_id_fkey`, `fk_without_index:_dormant.satisfaction_scores.satisfaction_scores_company_id_fkey`, `fk_without_index:_dormant.satisfaction_scores.satisfaction_scores_contact_id_fkey`, `fk_without_index:_dormant.satisfaction_scores.satisfaction_scores_user_id_fkey`, `fk_without_index:_dormant.shared_interests.shared_interests_contact_id_fkey`, `fk_without_index:_dormant.shared_interests.shared_interests_user_id_fkey`, `fk_without_index:_dormant.smart_reminders.smart_reminders_company_id_fkey`, `fk_without_index:_dormant.smart_reminders.smart_reminders_contact_id_fkey`, `fk_without_index:_dormant.smart_reminders.smart_reminders_interaction_id_fkey`, `fk_without_index:_dormant.smart_reminders.smart_reminders_user_id_fkey`, `fk_without_index:_dormant.trigger_templates.trigger_templates_created_by_fkey`, `fk_without_index:_dormant.trigger_templates.trigger_templates_trigger_type_id_fkey`, `fk_without_index:_dormant.trigger_usage_log.trigger_usage_log_contact_id_fkey` … (+5)
- **policies (RLS)** adicionado (44): `public.closing_moment_analysis.closing_moment_analysis_owner_access`, `public.closing_moment_analysis.service_role_full_closing_moment_analysis`, `public.contact_communication_style.contact_communication_style_owner_access`, `public.contact_communication_style.service_role_full_contact_communication_style`, `public.contact_eq_scores.contact_eq_scores_owner_access`, `public.contact_eq_scores.service_role_full_contact_eq_scores`, `public.contact_trigger_preferences.contact_trigger_preferences_owner_access`, `public.contact_trigger_preferences.service_role_full_contact_trigger_preferences`, `public.contact_values.contact_values_owner_access`, `public.contact_values.service_role_full_contact_values`, `public.digest_history.digest_history_owner_access`, `public.digest_history.service_role_full_digest_history`, `public.disc_assessments.disc_assessments_owner_access`, `public.disc_assessments.service_role_full_disc_assessments`, `public.emotional_trend_snapshots.emotional_trend_snapshots_owner_access`, `public.emotional_trend_snapshots.service_role_full_emotional_trend_snapshots`, `public.leads.leads_owner_access`, `public.leads.service_role_full_leads`, `public.notification_settings.notification_settings_owner_access`, `public.notification_settings.service_role_full_notification_settings`, `public.objections.objections_owner_access`, `public.objections.service_role_full_objections`, `public.pix_accounts.pix_accounts_owner_access`, `public.pix_accounts.service_role_full_pix_accounts`, `public.pre_contact_briefings.pre_contact_briefings_owner_access`, `public.pre_contact_briefings.service_role_full_pre_contact_briefings`, `public.rapport_score_history.rapport_score_history_owner_access`, `public.rapport_score_history.service_role_full_rapport_score_history`, `public.satisfaction_scores.satisfaction_scores_owner_access`, `public.satisfaction_scores.service_role_full_satisfaction_scores`, `public.shared_interests.service_role_full_shared_interests`, `public.shared_interests.shared_interests_owner_access`, `public.smart_reminders.service_role_full_smart_reminders`, `public.smart_reminders.smart_reminders_owner_access`, `public.trigger_templates.service_role_full_trigger_templates`, `public.trigger_templates.trigger_templates_owner_access`, `public.trigger_usage_log.service_role_full_trigger_usage_log`, `public.trigger_usage_log.trigger_usage_log_owner_access`, `public.user_contacts_link.service_role_full_user_contacts_link`, `public.user_contacts_link.user_contacts_link_owner_access` … (+4)
- **policies (RLS)** removido (8): `_dormant.contact_trigger_preferences.dormant_deny_all_contact_trigger_preferences`, `_dormant.contact_values.dormant_deny_all_contact_values`, `_dormant.disc_assessments.dormant_deny_all_disc_assessments`, `_dormant.objections.dormant_deny_all_objections`, `_dormant.trigger_usage_log.dormant_deny_all_trigger_usage_log`, `_dormant.user_contacts_link.dormant_deny_all_user_contacts_link`, `_dormant.user_disc_profile.dormant_deny_all_user_disc_profile`, `_dormant.vak_profiles.dormant_deny_all_vak_profiles`
- **tabelas** adicionado (22): `public.closing_moment_analysis`, `public.contact_communication_style`, `public.contact_eq_scores`, `public.contact_trigger_preferences`, `public.contact_values`, `public.digest_history`, `public.disc_assessments`, `public.emotional_trend_snapshots`, `public.leads`, `public.notification_settings`, `public.objections`, `public.pix_accounts`, `public.pre_contact_briefings`, `public.rapport_score_history`, `public.satisfaction_scores`, `public.shared_interests`, `public.smart_reminders`, `public.trigger_templates`, `public.trigger_usage_log`, `public.user_contacts_link`, `public.user_disc_profile`, `public.vak_profiles`
- **tabelas** removido (22): `_dormant.closing_moment_analysis`, `_dormant.contact_communication_style`, `_dormant.contact_eq_scores`, `_dormant.contact_trigger_preferences`, `_dormant.contact_values`, `_dormant.digest_history`, `_dormant.disc_assessments`, `_dormant.emotional_trend_snapshots`, `_dormant.leads`, `_dormant.notification_settings`, `_dormant.objections`, `_dormant.pix_accounts`, `_dormant.pre_contact_briefings`, `_dormant.rapport_score_history`, `_dormant.satisfaction_scores`, `_dormant.shared_interests`, `_dormant.smart_reminders`, `_dormant.trigger_templates`, `_dormant.trigger_usage_log`, `_dormant.user_contacts_link`, `_dormant.user_disc_profile`, `_dormant.vak_profiles`
- **triggers** adicionado (18): `public.closing_moment_analysis.set_owner_from_contact`, `public.contact_communication_style.set_owner_from_contact`, `public.contact_eq_scores.set_owner_from_contact`, `public.contact_trigger_preferences.set_owner_from_contact`, `public.contact_values.set_owner_from_contact`, `public.disc_assessments.set_owner_from_contact`, `public.emotional_trend_snapshots.set_owner_from_contact`, `public.leads.tr_lead_codigo`, `public.leads.tr_lead_history`, `public.objections.set_owner_from_contact`, `public.pix_accounts.pix_accounts_set_updated_at`, `public.pre_contact_briefings.set_owner_from_contact`, `public.rapport_score_history.set_owner_from_contact`, `public.satisfaction_scores.set_owner_from_contact`, `public.shared_interests.set_owner_from_contact`, `public.trigger_templates.update_trigger_templates_updated_at`, `public.trigger_usage_log.set_owner_from_contact`, `public.vak_profiles.set_owner_from_contact`
- **triggers** removido (4): `_dormant.leads.tr_lead_codigo`, `_dormant.leads.tr_lead_history`, `_dormant.pix_accounts.pix_accounts_set_updated_at`, `_dormant.trigger_templates.update_trigger_templates_updated_at`
- **views** alterado (16): `public.vw_best_closing_moments`, `public.vw_churn_risk_ranking`, `public.vw_closing_score_ranking`, `public.vw_communication_dashboard`, `public.vw_deal_velocity_benchmark`, `public.vw_disc_compatibility`, `public.vw_emotional_trend_by_contact`, `public.vw_eq_dashboard`, `public.vw_eq_evolution`, `public.vw_leads_full`, `public.vw_notification_dashboard`, `public.vw_pipeline_stats`, `public.vw_pix_accounts`, `public.vw_rapport_points`, `public.vw_satisfaction_trend`, `public.vw_todays_reminders`

## 2026-11-26 21:15 UTC

- **functions** alterado (31): `public.analyze_loss_patterns()`, `public.compare_periods(p_metric text, p_days integer)`, `public.compare_periods(p_period1_start date, p_period1_end date, p_period2_start date, p_period2_end date)`, `public.compare_seller_efficiency()`, `public.get_best_industries()`, `public.get_channel_analysis(p_days integer)`, `public.get_channel_conversion()`, `public.get_churn_risk_report()`, `public.get_cohort_analysis(p_months integer)`, `public.get_cohort_analysis(p_period text)`, `public.get_conversion_funnel(p_days integer)`, `public.get_data_quality_report()`, `public.get_executive_dashboard()`, `public.get_industry_analysis()`, `public.get_industry_roi()`, `public.get_leaderboard(p_period text)`, `public.get_loss_reason_analysis(p_days integer)`, `public.get_ltv_segments()`, `public.get_pareto_summary()`, `public.get_retention_by_cohort()`, `public.get_rfm_dashboard()`, `public.get_rfm_segments()`, `public.get_sales_cycle_analysis()`, `public.get_sales_funnel()`, `public.get_seasonality_analysis()`, `public.get_seasonality_analysis(p_months integer)`, `public.get_trend_analysis()`, `public.get_trend_analysis(p_months integer)`, `public.get_weekly_summary()`, `public.get_yoy_comparison()`, `public.get_yoy_comparison(p_year integer)`

## 2026-11-26 19:12 UTC

- **functions** alterado (1): `public.has_role(_user_id uuid, _role app_role)`
- **grants** alterado (2): `public.vw_workspace_overview:authenticated`, `public.workspace_accounts:authenticated`
- **lints** adicionado (1): `policy_auth_fn_not_wrapped:public.workspace_accounts.workspace_accounts_select_admin`
- **migrations** adicionado (1): `20261126210000_workspaces_rls_read_only`
- **policies (RLS)** adicionado (1): `public.workspace_accounts.workspace_accounts_select_admin`
- **policies (RLS)** removido (4): `public.workspace_accounts.workspace_accounts_delete`, `public.workspace_accounts.workspace_accounts_insert`, `public.workspace_accounts.workspace_accounts_select`, `public.workspace_accounts.workspace_accounts_update`

## 2026-11-26 18:16 UTC

- **grants** alterado (4): `public.v_model_catalog:authenticated`, `public.vw_recommended_scripts:authenticated`, `public.vw_reframe_suggestions:authenticated`, `public.vw_timeline_cliente:authenticated`
- **migrations** adicionado (2): `20261126200000_governanca_ia_read_only`, `20261126203000_eventos_cliente_read_only`

## 2026-11-26 17:12 UTC

- **functions** alterado (1): `public.has_role(_user_id uuid, _role app_role)`
- **grants** alterado (7): `public.vw_carrier_homologation_control:authenticated`, `public.vw_cliente_completo:authenticated`, `public.vw_cooperativas_estrutura:authenticated`, `public.vw_empresa_historico_completo:authenticated`, `public.vw_empresas_hierarquia:authenticated`, `public.vw_status_clientes:authenticated`, `public.vw_supplier_homologation_control:authenticated`
- **migrations** adicionado (2): `20261126180000_clientes_views_read_only`, `20261126190000_parceiros_controle_read_only`

## 2026-11-26 16:15 UTC

- **functions** alterado (1): `public.has_role(_user_id uuid, _role app_role)`
- **migrations** adicionado (1): `20261126170000_admin_read_automation_notifications`
- **policies (RLS)** adicionado (3): `public.automation_rules.automation_rules_select_admin`, `public.notifications.notifications_select_admin`, `public.reminders.reminders_select_admin`

## 2026-11-26 15:16 UTC

- **functions** alterado (1): `public.has_role(_user_id uuid, _role app_role)`
- **migrations** adicionado (3): `20261126150000_suppliers_carriers_admin_read`, `20261126151000_fix_data_quality_division_by_zero`, `20261126160000_admin_read_mfa_locked_tables`
- **policies (RLS)** adicionado (18): `public.carrier_evaluations.carrier_evaluations_select_admin`, `public.carrier_homologations.carrier_homologations_select_admin`, `public.carrier_score_history.carrier_score_history_select_admin`, `public.carrier_scores.carrier_scores_select_admin`, `public.carriers.carriers_select_admin`, `public.company_cnaes.company_cnaes_select_admin`, `public.company_social_media.company_social_media_select_admin`, `public.contact_addresses.contact_addresses_select_admin`, `public.contact_emails.contact_emails_select_admin`, `public.contact_social_media.contact_social_media_select_admin`, `public.customer_events.customer_events_select_admin`, `public.customer_ownership_history.customer_ownership_history_select_admin`, `public.customer_sdr_history.customer_sdr_history_select_admin`, `public.supplier_evaluations.supplier_evaluations_select_admin`, `public.supplier_homologations.supplier_homologations_select_admin`, `public.supplier_score_history.supplier_score_history_select_admin`, `public.supplier_scores.supplier_scores_select_admin`, `public.suppliers.suppliers_select_admin`
- **views** alterado (2): `public.vw_carrier_data_quality`, `public.vw_supplier_data_quality`

## 2026-11-26 14:15 UTC

- **migrations** adicionado (1): `20261126120000_companies_owner_or_admin_policy`
- **policies (RLS)** adicionado (1): `public.companies.companies_owner_or_admin`

## 2026-11-26 13:19 UTC

- **functions** alterado (1): `public.sync_social_insight_from_analysis()`

## 2026-11-26 12:18 UTC

- **functions** adicionado (1): `public.sync_social_insight_from_analysis()`
- **migrations** adicionado (1): `20261126114500_social_insights_from_behavior_analysis`
- **triggers** adicionado (1): `public.social_behavior_analysis.trg_sync_social_insight`

## 2026-11-26 11:13 UTC

- **colunas** adicionado (1): `public.offer_suggestions.metadata`
- **migrations** adicionado (1): `20261126090000_offer_suggestions_metadata_social_match`

## 2026-11-26 01:15 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_29`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_22`

## 2026-11-26 00:33 UTC

- **functions** alterado (3): `public.dispatch_social_sync(p_limit integer)`, `public.enqueue_social_sync(p_limit integer, p_stale_days integer)`, `public.requeue_social_sync_stuck(p_stuck_minutes integer)`
- **migrations** adicionado (9): `20261108190000_cron_job_run_details_retention`, `20261108200000_fix_contact_phones_trigger_primary_indexes`, `20261109120000_fix_merge_nome_crm_override`, `20261113154000_fix_mtta_heartbeat_alert_null_threshold`, `20261114124000_remove_duplicate_indexes`, `20261118123000_multiplix_list_ufs_cast_text`, `20261119000000_external_data_audit_log`, `20261121120000_create_ai_recommendation_audit_logs_v2`, `20261125190000_social_sync_automatico_enqueue_dispatch`

## 2026-11-25 22:16 UTC

- **cron jobs** adicionado (3): `2463:singu-social-enqueue-daily`, `2464:singu-social-dispatch`, `2465:singu-social-requeue-stuck`
- **functions** adicionado (3): `public.dispatch_social_sync(p_limit integer)`, `public.enqueue_social_sync(p_limit integer, p_stale_days integer)`, `public.requeue_social_sync_stuck(p_stuck_minutes integer)`

## 2026-11-25 13:14 UTC

- **cron jobs** removido (5): `10:zapp-reconcile-nlp-30s`, `11:zapp-gc-zombie-messages`, `6:zapp-sync-pending-summaries`, `7:zapp-refresh-contact-stats`, `9:zapp-reconcile-nlp`
- **functions** alterado (5): `zapp_history.gc_zombie_messages()`, `zapp_history.invoke_edge_function(p_function_name text, p_body jsonb)`, `zapp_history.reconcile_nlp_responses()`, `zapp_history.refresh_contact_stats()`, `zapp_history.sync_summary_to_interaction(p_summary_id uuid)`
- **migrations** adicionado (2): `20261125090000_desativa_crons_modulo_zapp_history_morto`, `20261125091000_rbac_popula_papeis_e_completa_matriz_rotas`

## 2026-11-25 11:13 UTC

- **functions** alterado (8): `public.calculate_relationship_metrics_internal(v_contact_id uuid)`, `public.get_companies_by_phones_batch(p_phones text[])`, `public.get_contact_360_by_phone(p_phone text)`, `public.get_contact_intelligence_by_phone(p_phone text)`, `public.log_activity(p_type text, p_description text, p_contact_id uuid, p_company_id uuid, p_interaction_id uuid, p_data jsonb, p_user_id uuid)`, `public.log_activity(p_user_id uuid, p_activity_type text, p_entity_type text, p_entity_id uuid, p_entity_name text, p_description text, p_metadata jsonb)`, `public.log_activity(p_user_id uuid, p_type text, p_title text, p_description text, p_entity_type text, p_entity_id uuid, p_metadata jsonb)`, `public.search_contacts_advanced(p_search text, p_vendedor text, p_ramo text, p_rfm_segment text, p_estado text, p_cliente_ativado boolean, p_ja_comprou boolean, p_sort_by text, p_page integer, p_page_size integer)`

## 2026-11-25 10:14 UTC

- **colunas** adicionado (2): `public.whatsapp_messages.duration_seconds`, `public.whatsapp_messages.transcription_status`
- **constraints** alterado (1): `public.whatsapp_messages.whatsapp_messages_status_check`
- **indexes** removido (9): `public.idx_cognitive_bias_history_contact_id`, `public.idx_communication_preferences_contact`, `public.idx_contact_relatives_contact_id`, `public.idx_contact_time_analysis_contact`, `public.idx_eq_analysis_history_contact_id`, `public.idx_insights_contact_id`, `public.idx_interactions_contact_id`, `public.idx_metaprogram_analysis_contact`, `public.idx_metaprogram_analysis_user`
- **migrations** adicionado (2): `20261124211500_whatsapp_messages_status_played_e_colunas_import`, `20261124231412_remove_duplicate_indexes_wave119_restante`

## 2026-11-25 01:17 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_28`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_21`

## 2026-11-24 22:12 UTC

- **indexes** removido (1): `public.idx_health_snapshots_timestamp_desc`

## 2026-11-24 21:13 UTC

- **functions** alterado (6): `public.ativar_cliente(p_customer_id uuid, p_executado_por_id integer, p_executado_por_nome text)`, `public.has_role(_user_id uuid, _role app_role)`, `public.inativar_cliente(p_customer_id uuid, p_motivo text, p_executado_por_id integer, p_executado_por_nome text)`, `public.registrar_compra(p_customer_id uuid, p_valor numeric, p_numero_pedido text, p_observacoes text)`, `public.sdr_qualificar_cliente(p_customer_id uuid, p_sdr_id integer, p_closer_id integer, p_closer_nome text, p_observacoes text)`, `public.transferir_cliente(p_customer_id uuid, p_novo_vendedor_id integer, p_novo_vendedor_nome text, p_executado_por_id integer, p_executado_por_nome text)`
- **lints** adicionado (1): `policy_auth_fn_not_wrapped:public.profiles.Admins can view all profiles`
- **migrations** adicionado (2): `20261124141500_rbac_admin_le_perfis_para_atribuir_papel`, `20261124143000_revoke_authenticated_exec_stubs_crm`
- **policies (RLS)** adicionado (1): `public.profiles.Admins can view all profiles`

## 2026-11-24 17:13 UTC

- **colunas** alterado (448): `public.companies.action_filter`, `public.companies.annual_revenue`, `public.companies.bitrix_company_id`, `public.companies.bitrix_created_at`, `public.companies.bitrix_updated_at`, `public.companies.brand_colors`, `public.companies.capital_social`, `public.companies.central_id`, `public.companies.challenges`, `public.companies.chunk_size`, `public.companies.cnpj`, `public.companies.cnpj_base`, `public.companies.cnpj_normalizado_em`, `public.companies.comparison_style`, `public.companies.competitors`, `public.companies.confederacao_id`, `public.companies.cores_marca`, `public.companies.created_at`, `public.companies.created_by_id`, `public.companies.data_fundacao`, `public.companies.deleted_at`, `public.companies.deleted_by`, `public.companies.emotional_confidence`, `public.companies.emotional_state`, `public.companies.emotional_trigger`, `public.companies.employee_count`, `public.companies.empresa_atualizada_em`, `public.companies.extra_data_rf`, `public.companies.financial_health`, `public.companies.grupo_economico`, `public.companies.grupo_economico_id`, `public.companies.id`, `public.companies.industry`, `public.companies.inscricao_estadual`, `public.companies.inscricao_municipal`, `public.companies.is_carrier`, `public.companies.is_customer`, `public.companies.is_matriz`, `public.companies.is_supplier`, `public.companies.lead_score` … (+408)
- **tabelas** alterado (20): `_dormant.company_tags`, `public.companies`, `public.company_addresses`, `public.company_emails`, `public.company_phones`, `public.contact_addresses`, `public.contact_emails`, `public.contact_phones`, `public.contacts`, `public.customers`, `public.deal_items`, `public.deals`, `public.interactions`, `public.lead_sources`, `public.loss_reasons`, `public.pipeline_stages`, `public.pipelines`, `public.products`, `public.proposals`, `public.sales`

## 2026-11-24 16:17 UTC

- **functions** alterado (1): `public.sdr_qualificar_cliente(p_customer_id uuid, p_sdr_id integer, p_closer_id integer, p_closer_nome text, p_observacoes text)`

## 2026-11-24 15:14 UTC

- **functions** alterado (9): `public.ativar_cliente(p_customer_id uuid, p_executado_por_id integer, p_executado_por_nome text)`, `public.get_dashboard_data()`, `public.get_health_check()`, `public.has_role(_user_id uuid, _role app_role)`, `public.inativar_cliente(p_customer_id uuid, p_motivo text, p_executado_por_id integer, p_executado_por_nome text)`, `public.registrar_compra(p_customer_id uuid, p_valor numeric, p_numero_pedido text, p_observacoes text)`, `public.sdr_qualificar_cliente(p_customer_id uuid, p_sdr_id integer, p_closer_id integer, p_closer_nome text, p_observacoes text)`, `public.transferir_cliente(p_customer_id uuid, p_novo_vendedor_id integer, p_novo_vendedor_nome text, p_executado_por_id integer, p_executado_por_nome text)`, `public.trg_after_purchase()`

## 2026-11-24 14:14 UTC

- **roles** alterado (1): `authenticator`

## 2026-11-24 13:14 UTC

- **functions** alterado (8): `public.ativar_cliente(p_customer_id uuid, p_executado_por_id integer, p_executado_por_nome text)`, `public.get_dashboard_data()`, `public.get_health_check()`, `public.inativar_cliente(p_customer_id uuid, p_motivo text, p_executado_por_id integer, p_executado_por_nome text)`, `public.registrar_compra(p_customer_id uuid, p_valor numeric, p_numero_pedido text, p_observacoes text)`, `public.sdr_qualificar_cliente(p_customer_id uuid, p_sdr_id integer, p_closer_id integer, p_closer_nome text, p_observacoes text)`, `public.singu_companies_compat_sync()`, `public.transferir_cliente(p_customer_id uuid, p_novo_vendedor_id integer, p_novo_vendedor_nome text, p_executado_por_id integer, p_executado_por_nome text)`

## 2026-11-24 10:13 UTC

- **functions** alterado (12): `public.buyer_add_comment(_token text, _body text, _label text)`, `public.buyer_toggle_milestone(_token text, _milestone_id uuid, _done boolean, _label text)`, `public.get_buyer_document_path(_token text, _document_id uuid)`, `public.get_deal_room_by_token(_token text)`, `public.get_public_csat_survey(_token uuid)`, `public.increment_form_view(_slug text)`, `public.increment_landing_page_view(page_id uuid)`, `public.increment_magnet_view(_slug text)`, `public.record_buyer_view(_token text, _label text)`, `public.submit_public_csat_survey(_token uuid, _score integer, _feedback text)`, `public.submit_public_form(_slug text, _data jsonb, _utms jsonb, _page_url text, _user_agent text)`, `public.track_magnet_download(_slug text, _email text, _name text, _utms jsonb)`

## 2026-11-24 03:16 UTC

- **colunas** adicionado (12): `public.social_insights.contact_id`, `public.social_insights.content`, `public.social_insights.created_at`, `public.social_insights.id`, `public.social_insights.indicator_score`, `public.social_insights.insight_type`, `public.social_insights.metadata`, `public.social_insights.platform`, `public.social_insights.sentiment`, `public.social_insights.source_url`, `public.social_insights.updated_at`, `public.social_insights.user_id`
- **constraints** adicionado (3): `public.social_insights.social_insights_contact_id_fkey`, `public.social_insights.social_insights_pkey`, `public.social_insights.social_insights_user_id_fkey`
- **cron jobs** alterado (5): `1:zapp-generate-daily-summaries`, `2:zapp-process-pending-media`, `3:zapp-embed-pending-messages`, `4:zapp-curate-training-dataset`, `5:zapp-cleanup-expired-media`
- **grants** adicionado (2): `public.social_insights:authenticated`, `public.social_insights:service_role`
- **indexes** adicionado (5): `public.social_insights_contact_id_idx`, `public.social_insights_contact_id_platform_idx`, `public.social_insights_created_at_idx`, `public.social_insights_pkey`, `public.social_insights_user_id_idx`
- **lints** adicionado (4): `policy_auth_fn_not_wrapped:public.social_insights.social_insights_delete_own`, `policy_auth_fn_not_wrapped:public.social_insights.social_insights_insert_own`, `policy_auth_fn_not_wrapped:public.social_insights.social_insights_select_own`, `policy_auth_fn_not_wrapped:public.social_insights.social_insights_update_own`
- **migrations** adicionado (1): `20261124120000_`
- **policies (RLS)** adicionado (4): `public.social_insights.social_insights_delete_own`, `public.social_insights.social_insights_insert_own`, `public.social_insights.social_insights_select_own`, `public.social_insights.social_insights_update_own`
- **tabelas** adicionado (1): `public.social_insights`

## 2026-11-24 01:14 UTC

- **functions** alterado (7): `public.ativar_cliente(p_customer_id uuid, p_executado_por_id integer, p_executado_por_nome text)`, `public.inativar_cliente(p_customer_id uuid, p_motivo text, p_executado_por_id integer, p_executado_por_nome text)`, `public.registrar_compra(p_customer_id uuid, p_valor numeric, p_numero_pedido text, p_observacoes text)`, `public.sdr_qualificar_cliente(p_customer_id uuid, p_sdr_id integer, p_closer_id integer, p_closer_nome text, p_observacoes text)`, `public.search_companies(search_term text, max_results integer)`, `public.search_contacts(search_term text, max_results integer)`, `public.transferir_cliente(p_customer_id uuid, p_novo_vendedor_id integer, p_novo_vendedor_nome text, p_executado_por_id integer, p_executado_por_nome text)`
- **migrations** adicionado (1): `20261121154000_revoke_anon_exec_stubs_crm`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_20`

## 2026-11-24 00:29 UTC

- **functions** alterado (10): `public.auto_atualizar_nomes_contato()`, `public.auto_preencher_nomes_contato()`, `public.claim_behavioral_profile_retry(p_contact_id uuid, p_actor_id uuid)`, `public.handle_new_user()`, `public.has_role(_user_id uuid, _role app_role)`, `public.search_companies(search_term text, max_results integer)`, `public.search_contacts(search_term text, max_results integer)`, `public.to_title_case_pt(s text)`, `public.update_company_search_vector()`, `public.update_contact_search_vector()`
- **migrations** adicionado (2): `20261120153000_fix_handle_new_user_trigger_email`, `20261123200000_fix_claim_behavioral_profile_retry_admin_check`
- **policies (RLS)** adicionado (8): `public.company_cnaes.company_cnaes_owner_or_admin_mfa_all`, `public.company_territories.company_territories_owner_or_admin_mfa_select`, `public.competitive_losses.competitive_losses_owner_or_admin_mfa_select`, `public.customer_health_scores.customer_health_scores_owner_or_admin_mfa_select`, `public.customer_surveys.customer_surveys_owner_or_admin_mfa_select`, `public.deal_items.deal_items_owner_or_admin_mfa_select`, `public.nps_surveys.nps_surveys_owner_or_admin_mfa_all`, `public.sales_opportunities.sales_opportunities_owner_or_admin_mfa_select`
- **policies (RLS)** removido (8): `public.company_cnaes.company_cnaes_all`, `public.company_territories.Authenticated read`, `public.competitive_losses.Authenticated read`, `public.customer_health_scores.Authenticated read`, `public.customer_surveys.Authenticated read`, `public.deal_items.Authenticated read`, `public.nps_surveys.nps_surveys_all`, `public.sales_opportunities.Authenticated read`
- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_27`

## 2026-11-23 23:13 UTC

- **functions** alterado (2): `public.has_role(_user_id uuid, _role app_role)`, `public.track_magnet_download(_slug text, _email text, _name text, _utms jsonb)`
- **lints** adicionado (1): `rls_no_policies:public._stg_pac_nums`
- **lints** removido (1): `rls_disabled:public._stg_pac_nums`
- **policies (RLS)** adicionado (40): `public.automation_executions.automation_executions_owner_or_admin_mfa_select`, `public.carrier_evaluations.carrier_evaluations_owner_or_admin_mfa`, `public.carrier_homologations.carrier_homologations_owner_or_admin_mfa`, `public.carrier_qualification_config.carrier_qualification_config_admin_write`, `public.carrier_qualification_config.carrier_qualification_config_authenticated_read`, `public.carrier_score_history.carrier_score_history_owner_or_admin_mfa`, `public.carrier_scores.carrier_scores_owner_or_admin_mfa`, `public.carriers.carriers_owner_or_admin_mfa`, `public.company_social_media.company_social_media_owner_or_admin_mfa`, `public.contact_addresses.contact_addresses_owner_or_admin_mfa`, `public.contact_family_history.contact_family_history_owner_or_admin_mfa_insert`, `public.contact_family_history.contact_family_history_owner_or_admin_mfa_select`, `public.contact_social_media.contact_social_media_owner_or_admin_mfa`, `public.crm_objection_intelligence.crm_objection_intelligence_contact_owner_or_admin`, `public.customer_events.customer_events_admin_mfa_insert`, `public.customer_events.customer_events_owner_or_admin_mfa_select`, `public.customer_ownership_history.customer_ownership_history_admin_mfa_delete`, `public.customer_ownership_history.customer_ownership_history_admin_mfa_insert`, `public.customer_ownership_history.customer_ownership_history_admin_mfa_update`, `public.customer_ownership_history.customer_ownership_history_owner_or_admin_mfa_select`, `public.customer_sdr_history.customer_sdr_history_admin_mfa_delete`, `public.customer_sdr_history.customer_sdr_history_admin_mfa_insert`, `public.customer_sdr_history.customer_sdr_history_admin_mfa_update`, `public.customer_sdr_history.customer_sdr_history_owner_or_admin_mfa_select`, `public.import_jobs.import_jobs_owner_or_admin_mfa`, `public.integration_logs.integration_logs_owner_admin_mfa_all`, `public.integrations.integrations_owner_admin_mfa_all`, `public.report_executions.report_executions_owner_or_admin_mfa`, `public.scheduled_reports.scheduled_reports_owner_or_admin_mfa`, `public.secret_rotation_log.secret_rotation_admin_mfa_all`, `public.supplier_evaluations.supplier_evaluations_owner_or_admin_mfa`, `public.supplier_homologations.supplier_homologations_owner_or_admin_mfa`, `public.supplier_qualification_config.supplier_qualification_config_admin_write`, `public.supplier_qualification_config.supplier_qualification_config_authenticated_read`, `public.supplier_score_history.supplier_score_history_owner_or_admin_mfa_insert`, `public.supplier_score_history.supplier_score_history_owner_or_admin_mfa_select`, `public.supplier_scores.supplier_scores_owner_or_admin_mfa`, `public.suppliers.suppliers_owner_or_admin_mfa`, `public.webhook_logs.webhook_logs_owner_admin_mfa_all`, `public.webhooks.webhooks_owner_admin_mfa_all`
- **policies (RLS)** removido (86): `public.automation_executions.Authenticated read`, `public.carrier_evaluations.carrier_evaluations_delete`, `public.carrier_evaluations.carrier_evaluations_insert`, `public.carrier_evaluations.carrier_evaluations_select`, `public.carrier_evaluations.carrier_evaluations_update`, `public.carrier_homologations.carrier_homologations_delete`, `public.carrier_homologations.carrier_homologations_insert`, `public.carrier_homologations.carrier_homologations_select`, `public.carrier_homologations.carrier_homologations_update`, `public.carrier_qualification_config.carrier_qual_config_delete`, `public.carrier_qualification_config.carrier_qual_config_insert`, `public.carrier_qualification_config.carrier_qual_config_select`, `public.carrier_qualification_config.carrier_qual_config_update`, `public.carrier_score_history.carrier_score_history_delete`, `public.carrier_score_history.carrier_score_history_insert`, `public.carrier_score_history.carrier_score_history_select`, `public.carrier_score_history.carrier_score_history_update`, `public.carrier_scores.carrier_scores_delete`, `public.carrier_scores.carrier_scores_insert`, `public.carrier_scores.carrier_scores_select`, `public.carrier_scores.carrier_scores_update`, `public.carriers.carriers_delete`, `public.carriers.carriers_insert`, `public.carriers.carriers_select`, `public.carriers.carriers_update`, `public.company_social_media.company_social_media_delete`, `public.company_social_media.company_social_media_insert`, `public.company_social_media.company_social_media_select`, `public.company_social_media.company_social_media_update`, `public.contact_addresses.contact_addresses_all`, `public.contact_family_history.Users can insert family history`, `public.contact_family_history.Users can insert their contact family history`, `public.contact_family_history.Users can view family history for their contacts`, `public.contact_family_history.Users can view their contact family history`, `public.contact_social_media.contact_social_media_delete`, `public.contact_social_media.contact_social_media_insert`, `public.contact_social_media.contact_social_media_select`, `public.contact_social_media.contact_social_media_update`, `public.crm_objection_intelligence.Enable all for authenticated users`, `public.crm_objection_intelligence.System can manage objection intelligence` … (+46)
- **tabelas** alterado (1): `public._stg_pac_nums`

## 2026-11-23 13:15 UTC

- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_19`

## 2026-11-23 11:13 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_26`

## 2026-11-22 13:12 UTC

- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_18`

## 2026-11-22 12:17 UTC

- **functions** alterado (1): `public.ativar_cliente(p_customer_id uuid, p_executado_por_id integer, p_executado_por_nome text)`
- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_25`

## 2026-11-21 19:11 UTC

- **colunas** adicionado (2): `public._stg_pac_nums.id`, `public._stg_pac_nums.numero`
- **colunas** removido (73): `public.vw_suppliers.bitrix_company_id`, `public.vw_suppliers.categoria`, `public.vw_suppliers.cidade`, `public.vw_suppliers.classificacao`, `public.vw_suppliers.cnpj`, `public.vw_suppliers.created_at`, `public.vw_suppliers.data_homologacao`, `public.vw_suppliers.email`, `public.vw_suppliers.estado`, `public.vw_suppliers.homologado`, `public.vw_suppliers.homologation_status`, `public.vw_suppliers.homologation_validade`, `public.vw_suppliers.id`, `public.vw_suppliers.perfil_preco`, `public.vw_suppliers.phone`, `public.vw_suppliers.score_geral`, `public.vw_suppliers.segment_code`, `public.vw_suppliers.tem_integracao`, `public.vw_suppliers.tipo_fornecedor`, `public.vw_suppliers.title`, `public.vw_suppliers.total_avaliacoes`, `public.vw_suppliers.trend`, `public.vw_suppliers.ultima_avaliacao`, `public.vw_suppliers_completo.api_url`, `public.vw_suppliers_completo.capital_social`, `public.vw_suppliers_completo.categoria`, `public.vw_suppliers_completo.cidade`, `public.vw_suppliers_completo.classificacao`, `public.vw_suppliers_completo.cnpj`, `public.vw_suppliers_completo.company_id`, `public.vw_suppliers_completo.company_status`, `public.vw_suppliers_completo.company_title`, `public.vw_suppliers_completo.created_at`, `public.vw_suppliers_completo.data_homologacao`, `public.vw_suppliers_completo.email_principal`, `public.vw_suppliers_completo.estado`, `public.vw_suppliers_completo.forma_pagamento`, `public.vw_suppliers_completo.grupo_economico`, `public.vw_suppliers_completo.homologado`, `public.vw_suppliers_completo.homologation_avaliador` … (+33)
- **colunas** alterado (1): `public.profiles.nlp_profile`
- **constraints** adicionado (1): `public._stg_pac_nums._stg_pac_nums_pkey`
- **functions** removido (1): `public.update_nlp_updated_at_column()`
- **functions** alterado (23): `public.assert_customer_access(p_customer_id uuid)`, `public.ativar_cliente(p_customer_id uuid, p_executado_por_id integer, p_executado_por_nome text)`, `public.auto_atualizar_nomes_contato()`, `public.auto_preencher_nomes_contato()`, `public.extrair_nome_tratamento(p_first_name text)`, `public.extrair_nome_tratamento(p_full_name text, p_first_name text)`, `public.gerar_assinatura(p_first_name text, p_last_name text)`, `public.get_company_statistics()`, `public.get_contact_statistics(p_contact_id uuid, p_user_id uuid)`, `public.get_customer_statistics()`, `public.get_dashboard_data()`, `public.get_economic_group_statistics()`, `public.get_health_check()`, `public.get_pipeline_statistics()`, `public.inativar_cliente(p_customer_id uuid, p_motivo text, p_executado_por_id integer, p_executado_por_nome text)`, `public.registrar_compra(p_customer_id uuid, p_valor numeric, p_numero_pedido text, p_observacoes text)`, `public.sdr_qualificar_cliente(p_customer_id uuid, p_sdr_id integer, p_closer_id integer, p_closer_nome text, p_observacoes text)`, `public.search_companies(search_term text, max_results integer)`, `public.search_contacts(search_term text, max_results integer)`, `public.transferir_cliente(p_customer_id uuid, p_novo_vendedor_id integer, p_novo_vendedor_nome text, p_executado_por_id integer, p_executado_por_nome text)`, `public.update_company_search_vector()`, `public.update_contact_search_vector()`, `public.update_updated_at_column()`
- **grants** adicionado (2): `public._stg_pac_nums:authenticated`, `public._stg_pac_nums:service_role`
- **grants** removido (4): `public.vw_suppliers:authenticated`, `public.vw_suppliers:service_role`, `public.vw_suppliers_completo:authenticated`, `public.vw_suppliers_completo:service_role`
- **indexes** adicionado (25): `public._stg_pac_nums_pkey`, `public.idx_cognitive_bias_history_analyzed_at`, `public.idx_cognitive_bias_history_contact_id`, `public.idx_communication_preferences_contact`, `public.idx_contact_relatives_contact_id`, `public.idx_contact_time_analysis_contact`, `public.idx_eq_analysis_history_contact_id`, `public.idx_favorite_templates_template_id`, `public.idx_favorite_templates_user_id`, `public.idx_life_events_date`, `public.idx_metaprogram_analysis_contact`, `public.idx_metaprogram_analysis_user`, `public.idx_purchase_history_contact`, `public.idx_purchase_history_user`, `public.idx_rfm_history_recorded`, `public.idx_rfm_metrics_period`, `public.idx_score_history_calculated_at`, `public.idx_score_history_composite`, `public.idx_score_history_contact_id`, `public.idx_score_history_score_type`, `public.idx_trigger_intensity_history_user_contact`, `public.idx_trigger_usage_history_contact_id`, `public.idx_trigger_usage_history_used_at`, `public.idx_vak_analysis_contact`, `public.idx_vak_analysis_user`
- **lints** adicionado (169): `policy_auth_fn_not_wrapped:public.activities.Users can delete their own activities`, `policy_auth_fn_not_wrapped:public.activities.Users can update their own activities`, `policy_auth_fn_not_wrapped:public.client_values.Users can create their own client values`, `policy_auth_fn_not_wrapped:public.client_values.Users can delete their own client values`, `policy_auth_fn_not_wrapped:public.client_values.Users can update their own client values`, `policy_auth_fn_not_wrapped:public.client_values.Users can view their own client values`, `policy_auth_fn_not_wrapped:public.cognitive_bias_history.Users can create their own cognitive bias history`, `policy_auth_fn_not_wrapped:public.cognitive_bias_history.Users can delete their own cognitive bias history`, `policy_auth_fn_not_wrapped:public.cognitive_bias_history.Users can update their own cognitive_bias_history`, `policy_auth_fn_not_wrapped:public.cognitive_bias_history.Users can view their own cognitive bias history`, `policy_auth_fn_not_wrapped:public.communication_preferences.Users can delete their own communication preferences`, `policy_auth_fn_not_wrapped:public.communication_preferences.Users can insert their own communication preferences`, `policy_auth_fn_not_wrapped:public.communication_preferences.Users can update their own communication preferences`, `policy_auth_fn_not_wrapped:public.communication_preferences.Users can view their own communication preferences`, `policy_auth_fn_not_wrapped:public.compatibility_alerts.Users can create their own compatibility alerts`, `policy_auth_fn_not_wrapped:public.compatibility_alerts.Users can delete their own compatibility alerts`, `policy_auth_fn_not_wrapped:public.compatibility_alerts.Users can update their own compatibility alerts`, `policy_auth_fn_not_wrapped:public.compatibility_alerts.Users can view their own compatibility alerts`, `policy_auth_fn_not_wrapped:public.compatibility_settings.Users can create their own compatibility settings`, `policy_auth_fn_not_wrapped:public.compatibility_settings.Users can delete their own compatibility_settings`, `policy_auth_fn_not_wrapped:public.compatibility_settings.Users can update their own compatibility settings`, `policy_auth_fn_not_wrapped:public.compatibility_settings.Users can view their own compatibility settings`, `policy_auth_fn_not_wrapped:public.contact_cadence.Users can create their own contact cadence`, `policy_auth_fn_not_wrapped:public.contact_cadence.Users can delete their own contact cadence`, `policy_auth_fn_not_wrapped:public.contact_cadence.Users can update their own contact cadence`, `policy_auth_fn_not_wrapped:public.contact_cadence.Users can view their own contact cadence`, `policy_auth_fn_not_wrapped:public.contact_preferences.Users can create their own contact preferences`, `policy_auth_fn_not_wrapped:public.contact_preferences.Users can delete their own contact preferences`, `policy_auth_fn_not_wrapped:public.contact_preferences.Users can update their own contact preferences`, `policy_auth_fn_not_wrapped:public.contact_preferences.Users can view their own contact preferences`, `policy_auth_fn_not_wrapped:public.contact_relatives.Users can delete their own contact_relatives`, `policy_auth_fn_not_wrapped:public.contact_relatives.Users can insert their own contact_relatives`, `policy_auth_fn_not_wrapped:public.contact_relatives.Users can update their own contact_relatives`, `policy_auth_fn_not_wrapped:public.contact_relatives.Users can view their own contact_relatives`, `policy_auth_fn_not_wrapped:public.contact_time_analysis.Users can delete their own contact time analysis`, `policy_auth_fn_not_wrapped:public.contact_time_analysis.Users can insert their own contact time analysis`, `policy_auth_fn_not_wrapped:public.contact_time_analysis.Users can update their own contact time analysis`, `policy_auth_fn_not_wrapped:public.contact_time_analysis.Users can view their own contact time analysis`, `policy_auth_fn_not_wrapped:public.decision_criteria.Users can create their own decision criteria`, `policy_auth_fn_not_wrapped:public.decision_criteria.Users can delete their own decision criteria` … (+129)
- **lints** removido (2): `fk_without_index:public.purchase_history.purchase_history_contact_id_fkey`, `fk_without_index:public.vak_analysis_history.vak_analysis_history_contact_id_fkey`
- **migrations** adicionado (34): `20260110000001_compat_colunas_producao`, `20260110000002_baseline_compat_idempotente`, `20260111000000_garante_colunas_homologacao_suppliers`, `20260111010914_d0b0ab7c-31d9-4a05-99c5-bbd77320bdd8`, `20260111011309_3cf6eaa0-1797-40c2-88e3-ecf1283452bd`, `20260111013310_bda03f4c-4db1-499d-ad48-29fee85f88a0`, `20260111014845_9ce8adb5-376f-4e58-aa9e-da013720eb79`, `20260111021244_1393f33a-ed3d-437a-aef4-63f3d002af52`, `20260111024043_59300762-e425-469a-9e34-35f8ba7ca1e3`, `20260111130846_783060ff-715f-4433-b3e4-1c0ef5409533`, `20260111162422_931d8ea9-50f0-4793-b167-51ddb862bc64`, `20260111164638_38eff8c4-2221-4951-83a6-fd9f3bef0574`, `20260111181309_0d3ec51c-0121-4afe-a635-9223c46d26aa`, `20260111182124_be853165-a33d-4677-93dd-3ea9ebd15b45`, `20260111183305_a7554561-ed71-4a77-a1b5-2ad2436f5356`, `20260111191156_64673555-e916-4e23-8303-a4c31c5fe62a`, `20260111220436_a5d10e89-1bd9-4e98-9367-d7e2dfa44a71`, `20260111230911_1d2d2507-a502-4d61-80f4-bf0d61d668e2`, `20260124175308_b3969198-77f8-4de4-abb9-1ef9475dd1d7`, `20260124180842_985d82f1-0e31-443c-8d84-c7ab79bc4e10`, `20260124184935_7462f0ba-52a4-4ded-a9a4-316446a8223f`, `20260125155610_a5f0704f-a377-42c0-8849-bc49b5254e28`, `20260205224849_9096778e-9234-41f5-be21-6790b6a9e42d`, `20260305204447_d9a65b36-83ab-434e-9699-aac2341f11e1`, `20260309024746_83988e36-095a-4f11-8875-1992bccce2c2`, `20260309024803_b85b4f96-cade-4d3e-a631-06c52da3228c`, `20260314201306_fe0903bc-8d63-4141-86c9-a20941525b3f`, `20260314201812_a721a7a7-e51e-4f7d-8f7a-acb690d68d75`, `20260314203053_cc715c39-87a7-4a90-8de7-ec50b3db3318`, `20260314204440_8523bdc6-d40a-4196-82cc-47fbb891b3ed`, `20260315200326_43c901a9-2094-422f-b504-df2c4f11b3ea`, `20260315221042_ae26604e-9d29-45d8-b4d0-78987fb5fa76`, `20260317185503_da340b8e-9587-4743-9fa9-d56aa3f48f8e`, `20260317190015_ace0c658-b895-46df-a79f-8788fe6c3490`
- **policies (RLS)** adicionado (1): `public.disc_conversion_metrics.Users can manage their own DISC conversion metrics`
- **policies (RLS)** alterado (597): `public.abm_account_plans.abm_plans_insert`, `public.abm_account_plans.abm_plans_select`, `public.abm_account_plans.abm_plans_update`, `public.abm_accounts.abm_accounts_delete`, `public.abm_accounts.abm_accounts_insert`, `public.abm_accounts.abm_accounts_select`, `public.abm_accounts.abm_accounts_update`, `public.abm_buying_committee.abm_committee_delete`, `public.abm_buying_committee.abm_committee_insert`, `public.abm_buying_committee.abm_committee_select`, `public.abm_buying_committee.abm_committee_update`, `public.abm_campaigns.abm_campaigns_delete`, `public.abm_campaigns.abm_campaigns_insert`, `public.abm_campaigns.abm_campaigns_select`, `public.abm_campaigns.abm_campaigns_update`, `public.abm_whitespace_opportunities.abm_whitespace_delete`, `public.abm_whitespace_opportunities.abm_whitespace_insert`, `public.abm_whitespace_opportunities.abm_whitespace_select`, `public.abm_whitespace_opportunities.abm_whitespace_update`, `public.activities.Users can delete their own activities`, `public.activities.Users can insert their own activities`, `public.activities.Users can update their own activities`, `public.activities.Users can view their own activities`, `public.ai_chat_messages.Users manage own messages`, `public.ai_chat_threads.Users manage own threads`, `public.ai_recommendation_audit_logs.Users can insert their own recommendation audit logs`, `public.ai_recommendation_audit_logs.Users can update their own recommendation audit logs`, `public.ai_recommendation_audit_logs.Users can view their own recommendation audit logs`, `public.ai_recommendation_audit_logs_v2.Users can manage their own recommendation logs v2`, `public.ai_recommendation_logs.Users can create their own recommendation logs`, `public.ai_recommendation_logs.Users can update their own recommendation logs`, `public.ai_recommendation_logs.Users can view their own recommendation logs`, `public.ai_tone_preferences.Users can manage their own tone preferences`, `public.alerts.Users can delete their own alerts`, `public.alerts.Users can insert their own alerts`, `public.alerts.Users can update their own alerts`, `public.alerts.Users can view their own alerts`, `public.attribution_models_cache.amc_owner_all`, `public.attribution_touchpoints.atp_owner_all`, `public.automations.automations_delete` … (+557)
- **realtime** adicionado (6): `supabase_realtime:public.alerts`, `supabase_realtime:public.companies`, `supabase_realtime:public.contacts`, `supabase_realtime:public.health_alerts`, `supabase_realtime:public.insights`, `supabase_realtime:public.whatsapp_messages`
- **tabelas** adicionado (1): `public._stg_pac_nums`
- **tabelas** alterado (1): `public.score_history`
- **triggers** removido (17): `public.client_values.update_client_values_updated_at`, `public.companies.update_companies_updated_at`, `public.compatibility_settings.update_compatibility_settings_updated_at`, `public.contact_cadence.update_contact_cadence_updated_at`, `public.contact_preferences.update_contact_preferences_updated_at`, `public.contact_relatives.update_contact_relatives_updated_at`, `public.contacts.update_contacts_updated_at`, `public.decision_criteria.update_decision_criteria_updated_at`, `public.health_alert_settings.update_health_alert_settings_updated_at`, `public.profiles.update_profiles_updated_at`, `public.push_subscriptions.update_push_subscriptions_updated_at`, `public.rfm_analysis.update_rfm_analysis_updated_at`, `public.social_profiles.update_social_profiles_updated_at`, `public.social_scraping_schedule.update_social_scraping_schedule_updated_at`, `public.trigger_ab_tests.update_trigger_ab_tests_updated_at`, `public.trigger_channel_effectiveness.update_trigger_channel_effectiveness_updated_at`, `public.weekly_report_settings.update_weekly_report_settings_updated_at`
- **views** removido (2): `public.vw_suppliers`, `public.vw_suppliers_completo`

## 2026-11-21 15:11 UTC

- **functions** alterado (1): `public.has_role(_user_id uuid, _role app_role)`

## 2026-11-21 14:12 UTC

- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_17`

## 2026-11-21 12:18 UTC

- **functions** alterado (1): `public.trg_normalizar_email()`
- **migrations** adicionado (1): `20260110000000_baseline_tabelas_base`
- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_24`

## 2026-11-20 17:11 UTC

- **lints** adicionado (4): `policy_auth_fn_not_wrapped:public.push_subscriptions.Users can create their own subscriptions`, `policy_auth_fn_not_wrapped:public.push_subscriptions.Users can delete their own subscriptions`, `policy_auth_fn_not_wrapped:public.push_subscriptions.Users can update their own subscriptions`, `policy_auth_fn_not_wrapped:public.push_subscriptions.Users can view their own subscriptions`
- **migrations** adicionado (1): `20260109173224_f27798ce-ebf4-4249-9a8f-9514c71cea4a`
- **policies (RLS)** adicionado (1): `public.push_subscriptions.Users can view their own subscriptions`
- **policies (RLS)** alterado (3): `public.push_subscriptions.Users can create their own subscriptions`, `public.push_subscriptions.Users can delete their own subscriptions`, `public.push_subscriptions.Users can update their own subscriptions`

## 2026-11-20 14:14 UTC

- **functions** alterado (2): `public.handle_new_user()`, `public.update_updated_at_column()`
- **indexes** adicionado (4): `public.idx_activities_created_at`, `public.idx_alerts_dismissed`, `public.idx_insights_contact_id`, `public.idx_interactions_contact_id`
- **lints** adicionado (25): `policy_auth_fn_not_wrapped:public.activities.Users can insert their own activities`, `policy_auth_fn_not_wrapped:public.activities.Users can view their own activities`, `policy_auth_fn_not_wrapped:public.alerts.Users can delete their own alerts`, `policy_auth_fn_not_wrapped:public.alerts.Users can insert their own alerts`, `policy_auth_fn_not_wrapped:public.alerts.Users can update their own alerts`, `policy_auth_fn_not_wrapped:public.alerts.Users can view their own alerts`, `policy_auth_fn_not_wrapped:public.companies.Users can delete their own companies`, `policy_auth_fn_not_wrapped:public.companies.Users can insert their own companies`, `policy_auth_fn_not_wrapped:public.companies.Users can update their own companies`, `policy_auth_fn_not_wrapped:public.companies.Users can view their own companies`, `policy_auth_fn_not_wrapped:public.contacts.Users can delete their own contacts`, `policy_auth_fn_not_wrapped:public.contacts.Users can insert their own contacts`, `policy_auth_fn_not_wrapped:public.contacts.Users can update their own contacts`, `policy_auth_fn_not_wrapped:public.contacts.Users can view their own contacts`, `policy_auth_fn_not_wrapped:public.insights.Users can delete their own insights`, `policy_auth_fn_not_wrapped:public.insights.Users can insert their own insights`, `policy_auth_fn_not_wrapped:public.insights.Users can update their own insights`, `policy_auth_fn_not_wrapped:public.insights.Users can view their own insights`, `policy_auth_fn_not_wrapped:public.interactions.Users can delete their own interactions`, `policy_auth_fn_not_wrapped:public.interactions.Users can insert their own interactions`, `policy_auth_fn_not_wrapped:public.interactions.Users can update their own interactions`, `policy_auth_fn_not_wrapped:public.interactions.Users can view their own interactions`, `policy_auth_fn_not_wrapped:public.profiles.Users can insert their own profile`, `policy_auth_fn_not_wrapped:public.profiles.Users can update their own profile`, `policy_auth_fn_not_wrapped:public.profiles.Users can view their own profile`
- **migrations** adicionado (2): `20260109144944_1cfd4579-a713-4b94-89fc-38494c14566f`, `20260109144945_baseline_tabelas_fundadoras`
- **policies (RLS)** adicionado (3): `public.alerts.Users can view their own alerts`, `public.companies.Users can delete their own companies`, `public.companies.Users can insert their own companies`
- **policies (RLS)** alterado (22): `public.activities.Users can insert their own activities`, `public.activities.Users can view their own activities`, `public.alerts.Users can delete their own alerts`, `public.alerts.Users can insert their own alerts`, `public.alerts.Users can update their own alerts`, `public.companies.Users can update their own companies`, `public.companies.Users can view their own companies`, `public.contacts.Users can delete their own contacts`, `public.contacts.Users can insert their own contacts`, `public.contacts.Users can update their own contacts`, `public.contacts.Users can view their own contacts`, `public.insights.Users can delete their own insights`, `public.insights.Users can insert their own insights`, `public.insights.Users can update their own insights`, `public.insights.Users can view their own insights`, `public.interactions.Users can delete their own interactions`, `public.interactions.Users can insert their own interactions`, `public.interactions.Users can update their own interactions`, `public.interactions.Users can view their own interactions`, `public.profiles.Users can insert their own profile`, `public.profiles.Users can update their own profile`, `public.profiles.Users can view their own profile`
- **triggers** adicionado (1): `public.profiles.update_profiles_updated_at`

## 2026-11-20 13:14 UTC

- **colunas** adicionado (7): `public.external_data_audit_log.created_at`, `public.external_data_audit_log.id`, `public.external_data_audit_log.operation`, `public.external_data_audit_log.outcome`, `public.external_data_audit_log.payload`, `public.external_data_audit_log.table_name`, `public.external_data_audit_log.user_id`
- **constraints** adicionado (4): `public.external_data_audit_log.external_data_audit_log_operation_check`, `public.external_data_audit_log.external_data_audit_log_outcome_check`, `public.external_data_audit_log.external_data_audit_log_pkey`, `public.external_data_audit_log.external_data_audit_log_user_id_fkey`
- **grants** adicionado (2): `public.external_data_audit_log:authenticated`, `public.external_data_audit_log:service_role`
- **indexes** adicionado (3): `public.external_data_audit_log_pkey`, `public.idx_external_data_audit_outcome`, `public.idx_external_data_audit_user`
- **lints** adicionado (1): `policy_auth_fn_not_wrapped:public.external_data_audit_log.admin_only_select_external_data_audit`
- **policies (RLS)** adicionado (1): `public.external_data_audit_log.admin_only_select_external_data_audit`
- **tabelas** adicionado (1): `public.external_data_audit_log`

## 2026-11-20 12:18 UTC

- **functions** alterado (1): `public.has_role(_user_id uuid, _role app_role)`

## 2026-11-20 11:13 UTC

- **functions** alterado (168): `public.assert_alert_access(p_alert_id uuid)`, `public.assert_cadence_access(p_cc_id uuid)`, `public.assert_company_access(p_company_id uuid)`, `public.assert_contact_access(p_contact_id uuid)`, `public.assert_customer_access(p_customer_id uuid)`, `public.assert_deal_access(p_deal_id uuid)`, `public.assert_event_access(p_event_id uuid)`, `public.assert_goal_access(p_goal_id uuid)`, `public.assert_interaction_access(p_interaction_id uuid)`, `public.assert_note_access(p_note_id uuid)`, `public.assert_notification_access(p_notification_id uuid)`, `public.assert_opportunity_access(p_opportunity_id uuid)`, `public.assert_proposal_access(p_proposal_id uuid)`, `public.assert_reminder_access(p_reminder_id uuid)`, `public.assert_self_user_id(p_user_id uuid)`, `public.assert_task_access(p_task_id uuid)`, `public.assert_violation_access(p_violation_id uuid)`, `public.assert_visit_access(p_visit_id uuid)`, `public.assign_salesperson(p_company_id uuid, p_vendedor_id integer)`, `public.auto_reset_leads_on_update()`, `public.calculate_lead_score(p_company_id uuid)`, `public.calculate_relationship_score(p_contact_id uuid)`, `public.complete_reminder(p_reminder_id uuid)`, `public.complete_reminder(p_reminder_id uuid, p_create_interaction boolean, p_interaction_notes text)`, `public.coop003_exec(p_data text)`, `public.create_product(p_name text, p_sku text, p_category text, p_unit_price numeric, p_cost_price numeric, p_description text, p_stock_quantity integer)`, `public.create_product(p_sku text, p_name text, p_category text, p_unit_price numeric, p_cost_price numeric, p_description text)`, `public.create_task(p_title text, p_due_date date, p_company_id uuid, p_task_type text, p_priority text, p_description text, p_contact_id uuid, p_deal_id uuid, p_user_id uuid)`, `public.create_webhook(p_name text, p_url text, p_events text[], p_secret text, p_headers jsonb)`, `public.create_webhook(p_name text, p_url text, p_events text[], p_secret text, p_headers jsonb, p_user_id uuid)`, `public.fn_carrier_cron_endpoint()`, `public.fn_carrier_daily_check()`, `public.fn_check_carrier_homologation_expiry()`, `public.fn_check_carrier_score_alerts()`, `public.fn_check_supplier_homologation_expiry()`, `public.fn_check_supplier_score_alerts()`, `public.fn_get_product_ai_context(p_product_id uuid)`, `public.fn_promote_kit_components_batch(p_batch_size integer)`, `public.fn_recalcular_carrier_score(p_carrier_id uuid)`, `public.fn_recalcular_supplier_score(p_supplier_id uuid)` … (+128)

## 2026-11-20 00:33 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_23`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_16`

## 2026-11-19 00:36 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_22`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_15`

## 2026-11-18 19:11 UTC

- **colunas** adicionado (4): `public.incoming_webhook_nonces.created_at`, `public.incoming_webhook_nonces.expires_at`, `public.incoming_webhook_nonces.idempotency_key`, `public.incoming_webhook_nonces.webhook_id`
- **colunas** alterado (1): `public.incoming_webhooks.require_signature`
- **constraints** adicionado (4): `public.incoming_webhook_nonces.incoming_webhook_nonces_idempotency_key_check`, `public.incoming_webhook_nonces.incoming_webhook_nonces_pkey`, `public.incoming_webhook_nonces.incoming_webhook_nonces_webhook_id_fkey`, `public.incoming_webhooks.incoming_webhooks_active_signature_check`
- **functions** adicionado (2): `public.get_activity_overview(p_from timestamp with time zone, p_to timestamp with time zone, p_bucket text)`, `public.guard_contact_relation_write()`
- **functions** alterado (1): `public.has_role(_user_id uuid, _role app_role)`
- **grants** adicionado (1): `public.incoming_webhook_nonces:service_role`
- **indexes** adicionado (2): `public.idx_incoming_webhook_nonces_expires_at`, `public.incoming_webhook_nonces_pkey`
- **migrations** adicionado (7): `20261118181543_incoming_webhook_nonces`, `20261118181554_harden_incoming_webhooks_signature`, `20261118182244_guard_contact_relation_write_fn`, `20261118182317_serialize_contact_relation_write_triggers`, `20261118182619_get_activity_overview`, `20261118182753_get_activity_overview_direcao`, `20261118183212_incoming_webhook_nonces_policy`
- **policies (RLS)** adicionado (1): `public.incoming_webhook_nonces.incoming_webhook_nonces_service_only`
- **tabelas** adicionado (1): `public.incoming_webhook_nonces`
- **triggers** adicionado (4): `public.contact_addresses.serialize_contact_relation_write`, `public.contact_emails.serialize_contact_relation_write`, `public.contact_phones.serialize_contact_relation_write`, `public.contact_social_media.serialize_contact_relation_write`

## 2026-11-18 16:14 UTC

- **realtime** removido (4): `supabase_realtime_messages_publication:realtime.messages_2026_11_11`, `supabase_realtime_messages_publication:realtime.messages_2026_11_12`, `supabase_realtime_messages_publication:realtime.messages_2026_11_13`, `supabase_realtime_messages_publication:realtime.messages_2026_11_14`

## 2026-11-18 15:13 UTC

- **constraints** alterado (6): `public.companies.chk_companies_no_self_reference`, `public.csat_surveys.csat_surveys_answered_score_check`, `public.entity_relationships.entity_relationships_no_self`, `public.entity_relationships.entity_relationships_period_valid`, `zapp_history.conversation_daily_summaries.chk_cds_period_order`, `zapp_history.messages.chk_content_or_media`
- **lints** removido (16): `view_security_definer:public.v_company_summary`, `view_security_definer:public.v_entities`, `view_security_definer:public.vw_alertas_pendentes_vendedor`, `view_security_definer:public.vw_carrier_homologation_queue`, `view_security_definer:public.vw_carriers`, `view_security_definer:public.vw_carriers_completo`, `view_security_definer:public.vw_cliente_completo`, `view_security_definer:public.vw_clientes_prioridade`, `view_security_definer:public.vw_companies_completo`, `view_security_definer:public.vw_company_addresses`, `view_security_definer:public.vw_contacts_sem_apelido`, `view_security_definer:public.vw_customers`, `view_security_definer:public.vw_supplier_homologation_queue`, `view_security_definer:public.vw_suppliers`, `view_security_definer:public.vw_suppliers_completo`, `view_security_definer:public.vw_top_clientes_vendedor`
- **migrations** adicionado (1): `20261118150043_views_security_invoker_16`
- **views** alterado (16): `public.v_company_summary`, `public.v_entities`, `public.vw_alertas_pendentes_vendedor`, `public.vw_carrier_homologation_queue`, `public.vw_carriers`, `public.vw_carriers_completo`, `public.vw_cliente_completo`, `public.vw_clientes_prioridade`, `public.vw_companies_completo`, `public.vw_company_addresses`, `public.vw_contacts_sem_apelido`, `public.vw_customers`, `public.vw_supplier_homologation_queue`, `public.vw_suppliers`, `public.vw_suppliers_completo`, `public.vw_top_clientes_vendedor`

## 2026-11-18 13:13 UTC

- **functions** removido (1): `public.__diag_multiplix()`
- **functions** alterado (1): `public.multiplix_list_ufs()`
- **realtime** adicionado (4): `supabase_realtime_messages_publication:realtime.messages_2026_11_18`, `supabase_realtime_messages_publication:realtime.messages_2026_11_19`, `supabase_realtime_messages_publication:realtime.messages_2026_11_20`, `supabase_realtime_messages_publication:realtime.messages_2026_11_21`

## 2026-11-18 12:36 UTC

- **functions** adicionado (1): `public.__diag_multiplix()`
- **functions** alterado (1): `public.multiplix_list_ufs()`
- **indexes** removido (17): `public.idx_churn_risk_scores_user_id`, `public.idx_client_val_contact`, `public.idx_dec_crit_contact`, `public.idx_disc_analysis_contact`, `public.idx_disc_analysis_history_user_id`, `public.idx_disc_comm_contact`, `public.idx_document_signatures_user_id`, `public.idx_emo_anchors_contact`, `public.idx_emo_states_contact`, `public.idx_neuro_history_contact`, `public.idx_objections_contact`, `public.idx_offer_sug_contact`, `public.idx_whatsapp_messages_company`, `public.idx_whatsapp_messages_contact`, `public.legacy_sales_activities_sale_scope_idx`, `public.legacy_sales_activities_salesperson_scope_idx`, `public.legacy_sales_salesperson_scope_idx`
- **migrations** adicionado (2): `20261118121105_remove_duplicate_indexes`, `20261118122016_multiplix_list_ufs_cast_text`

## 2026-11-14 01:13 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_17`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_10`

## 2026-11-13 21:45 UTC

- **functions** alterado (1): `public.check_mtta_auto_ack_heartbeat()`

## 2026-11-13 00:50 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_16`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_09`

## 2026-11-12 02:34 UTC

- **cron jobs** alterado (1): `2457:singu-edge-weekly-digest`
- **functions** alterado (4): `public.auto_ack_stale_mtta_sla_breaches()`, `public.check_contact_health_alerts()`, `public.check_mtta_auto_ack_heartbeat()`, `public.cleanup_simulated_alerts()`
- **migrations** adicionado (1): `20261112001000_weekly_digest_cron_horario`

## 2026-11-12 01:49 UTC

- **cron jobs** adicionado (19): `2444:singu-edge-validation-queue-worker`, `2445:singu-edge-process-webhook-dlq`, `2446:singu-edge-sequence-processor`, `2447:singu-edge-nurturing-runner`, `2448:singu-edge-check-notifications`, `2449:singu-edge-check-health-alerts`, `2450:singu-edge-mql-evaluator`, `2451:singu-edge-revops-snapshot-builder`, `2452:singu-edge-lead-score-cron`, `2453:singu-edge-cs-health-recalc`, `2454:singu-edge-forecast-snapshot-cron`, `2455:singu-edge-client-notifications`, `2456:singu-edge-template-success-notifications`, `2457:singu-edge-weekly-digest`, `2458:check-contact-health-daily`, `2459:mtta-sla-breach-auto-ack-hourly`, `2460:mtta-auto-ack-heartbeat-watchdog`, `2461:cleanup-simulated-alerts-weekly`, `2462:revalidate-stale-emails`
- **functions** adicionado (1): `public.increment_workflow_completed(_id uuid)`
- **functions** alterado (4): `public.auto_ack_stale_mtta_sla_breaches()`, `public.check_contact_health_alerts()`, `public.check_mtta_auto_ack_heartbeat()`, `public.cleanup_simulated_alerts()`
- **migrations** adicionado (2): `20261111210500_agenda_edge_functions_cron`, `20261111233000_reagenda_rotinas_sql_e_rpc_nurturing`
- **vault secrets (nomes)** adicionado (1): `singu_cron_secret`

## 2026-11-12 00:58 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_15`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_08`

## 2026-11-11 13:55 UTC

- **cron jobs** adicionado (1): `858:cleanup_cron_job_run_details_daily`
- **functions** adicionado (1): `public.cleanup_cron_job_run_details(_dias integer)`

## 2026-11-11 01:16 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_14`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_07`

## 2026-11-10 22:14 UTC

- **functions** removido (1): `public.update_company_fields(p_company_id uuid, p_data jsonb)`

## 2026-11-10 19:59 UTC

- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_06`

## 2026-11-10 18:49 UTC

- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_13`

## 2026-11-10 01:05 UTC

- **functions** alterado (4): `public.fn_cf_collect_sm_legacy_dispatch(p_start_page integer, p_end_page integer)`, `public.get_unified_communication_history(p_company_id uuid, p_limit integer)`, `public.has_role(_user_id uuid, _role app_role)`, `public.immutable_unaccent(text)`
- **migrations** alterado (1): `20260607211026_fn_cf_collect_sm_legacy_v2_async`

## 2026-11-09 04:22 UTC

- **functions** alterado (1): `public.merge_records_atomically(p_entity text, p_primary_id uuid, p_secondary_id uuid, p_field_overrides jsonb)`
- **migrations** adicionado (1): `20261109010329_fix_merge_nome_crm_override`
- **realtime** adicionado (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_12`
- **realtime** removido (1): `supabase_realtime_messages_publication:realtime.messages_2026_11_05`

## 2026-11-08 21:48 UTC

- **functions** alterado (3): `public.get_birthday_contacts(p_days_ahead integer)`, `public.get_duplicate_contacts(p_limit integer)`, `public.set_updated_at()`

## 2026-11-08 20:48 UTC

- **functions** alterado (1): `public.set_updated_at()`
- **indexes** adicionado (2): `public.idx_contact_emails_primary`, `public.idx_contact_phones_primary`
- **migrations** adicionado (1): `20261108203932_fix_contact_phones_trigger_primary_indexes`
- **triggers** removido (1): `public.contact_phones.set_updated_at`

## 2026-11-08 19:57 UTC

- **functions** alterado (1): `public.merge_records_atomically(p_entity text, p_primary_id uuid, p_secondary_id uuid, p_field_overrides jsonb)`

## 2026-11-08 18:49 UTC

- **functions** alterado (1): `public.cleanup_rpc_perf_samples()`

## 2026-11-08 17:36 UTC

- **grants** adicionado (1899): `_dormant.access_denied_logs:anon`, `_dormant.access_denied_logs:authenticated`, `_dormant.access_denied_logs:service_role`, `_dormant.active_power_ups:anon`, `_dormant.active_power_ups:authenticated`, `_dormant.active_power_ups:service_role`, `_dormant.active_sessions:anon`, `_dormant.active_sessions:authenticated`, `_dormant.active_sessions:service_role`, `_dormant.activity_goals:anon`, `_dormant.activity_goals:authenticated`, `_dormant.activity_goals:service_role`, `_dormant.activity_log:anon`, `_dormant.activity_log:authenticated`, `_dormant.activity_log:service_role`, `_dormant.alert_log:anon`, `_dormant.alert_log:authenticated`, `_dormant.alert_log:service_role`, `_dormant.alertas_inativacao:anon`, `_dormant.alertas_inativacao:authenticated`, `_dormant.alertas_inativacao:service_role`, `_dormant.api_usage_log:anon`, `_dormant.api_usage_log:authenticated`, `_dormant.api_usage_log:service_role`, `_dormant.automation_logs:anon`, `_dormant.automation_logs:authenticated`, `_dormant.automation_logs:service_role`, `_dormant.automation_rules:anon`, `_dormant.automation_rules:authenticated`, `_dormant.automation_rules:service_role`, `_dormant.available_spins:anon`, `_dormant.available_spins:authenticated`, `_dormant.available_spins:service_role`, `_dormant.battle_participants:anon`, `_dormant.battle_participants:authenticated`, `_dormant.battle_participants:service_role`, `_dormant.bitrix24_sync_logs:anon`, `_dormant.bitrix24_sync_logs:authenticated`, `_dormant.bitrix24_sync_logs:service_role`, `_dormant.blocked_ips:anon` … (+1859)

## 2026-11-08 15:48 UTC

- Snapshot inicial.

