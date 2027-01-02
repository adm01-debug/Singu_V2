# Métricas (voláteis — mudam sem alteração de schema)

Valores aproximados de propósito, para não gerar commits a cada coleta. Fora de `snapshot.json`; o bruto está em `stats.json`.

## Banco

| métrica | valor |
|---|---|
| tamanho | 4.0 GB |
| schema public | 3.8 GB |
| schema zapp_history | 13.4 MB |
| schema _dormant | 3.5 MB |
| schema ops_backup | 344.0 KB |
| schema singu_migration | 96.0 KB |
| schema reporting | 80.0 KB |


## Tabelas (ordenadas por tamanho)

| tabela | linhas (~) | total | heap | índices | linhas mortas (~) | seq scans (~) | idx scans (~) | último autovacuum |
|---|---|---|---|---|---|---|---|---|
| public.audit_log | ~402.7k | 2.6 GB | 953.7 MB | 71.2 MB | ~37.7k | ~570 | ~7.3k | 2026-12-24 |
| public.companies | ~59.8k | 193.9 MB | 117.4 MB | 76.4 MB | ~6.7k | ~92.7k | ~135.2M | 2026-12-24 |
| public.health_alerts | ~173.2k | 164.5 MB | 137.3 MB | 27.1 MB | ~1.1k | ~8.9k | ~61.3k |  |
| public.interactions | ~66.9k | 138.8 MB | 78.9 MB | 28.6 MB | ~5.4k | ~59.2k | ~2.7M | 2026-12-10 |
| public.contacts | ~25.3k | 92.9 MB | 62.6 MB | 30.2 MB | ~20 | ~40.8k | ~9.6M | 2026-12-26 |
| public.company_cnaes | ~300.2k | 85.7 MB | 31.2 MB | 54.5 MB | 0 | ~50 | ~16.6k |  |
| public.interactions_audit | ~27.5k | 71.1 MB | 45.0 MB | 1.4 MB | ~100 | ~26.4k | ~620 | 2026-12-26 |
| public.whatsapp_messages | ~83.3k | 60.7 MB | 26.8 MB | 33.8 MB | ~760 | ~160 | ~344.2k | 2026-12-14 |
| public.company_addresses | ~99.3k | 56.1 MB | 27.0 MB | 29.1 MB | ~420 | ~150 | ~2.3M | 2026-12-23 |
| public.customers | ~43.8k | 39.5 MB | 24.9 MB | 14.6 MB | ~140 | ~3.6k | ~3.1M | 2026-12-26 |
| public.company_phones | ~95.7k | 36.3 MB | 14.5 MB | 21.7 MB | ~960 | ~1.5k | ~2.2M | 2026-12-22 |
| public.company_emails | ~59.4k | 32.4 MB | 9.5 MB | 22.9 MB | ~580 | ~80 | ~2.2M | 2026-12-24 |
| public.company_social_media | ~99.1k | 32.3 MB | 18.0 MB | 14.3 MB | 0 | ~110 | ~13.6k |  |
| public.leads | ~20.2k | 24.8 MB | 19.2 MB | 5.5 MB | ~240 | ~15.8k | ~36.8k | 2026-12-21 |
| public.error_logs | ~23.3k | 19.7 MB | 18.6 MB | 1.1 MB | ~450 | ~70 | ~10 |  |
| public.customer_rotation_state | ~48.6k | 17.5 MB | 11.1 MB | 6.4 MB | 0 | ~12.8k | ~2.4M | 2027-01-02 |
| public.products | ~8.2k | 14.6 MB | 13.6 MB | 1000.0 KB | 0 | ~70 | ~73.4k | 2027-01-02 |
| public.company_rfm_scores | ~48.6k | 14.0 MB | 7.8 MB | 6.1 MB | 4 | ~580 | ~4.9k |  |
| public.company_roles | ~58.7k | 11.4 MB | 5.7 MB | 5.7 MB | 0 | ~20 | ~10 | 2026-12-27 |
| public.crm_relationship_audit_logs | ~37.7k | 10.5 MB | 8.2 MB | 2.3 MB | ~5.6k | ~8.5k | 7 | 2026-12-22 |
| public.activities | ~8.6k | 10.4 MB | 9.0 MB | 1.4 MB | ~840 | ~6.7k | ~25k | 2026-12-22 |
| public.contact_cadence_audit | ~9.8k | 10.3 MB | 9.8 MB | 456.0 KB | ~1.7k | ~7.2k | ~620 | 2026-12-16 |
| public.phone_validations | ~18.1k | 9.1 MB | 6.1 MB | 3.0 MB | ~240 | ~80 | ~6.3k | 2026-12-17 |
| public.ai_gateway_metrics_2026_12 | ~20.8k | 8.6 MB | 5.4 MB | 3.1 MB | 0 | ~290 | ~33.9k | 2026-12-18 |
| public.contact_phones | ~21.1k | 8.5 MB | 3.7 MB | 4.8 MB | ~2.8k | ~6.2k | ~2.2M | 2026-12-17 |
| public.query_telemetry | ~33.3k | 8.3 MB | 6.7 MB | 1.6 MB | ~20 | ~490 | 5 | 2026-12-26 |
| public.psychographic_audit_log | ~10.2k | 7.6 MB | 7.0 MB | 560.0 KB | 0 | ~3.7k | 7 | 2027-01-02 |
| public.validation_queue | ~20.6k | 6.1 MB | 3.3 MB | 2.7 MB | ~1.6k | ~3.5k | ~124.5k | 2026-12-24 |
| public.social_insights | ~7.3k | 5.6 MB | 3.9 MB | 1.6 MB | ~1.1k | ~60 | ~12.5k | 2026-12-30 |
| public.social_behavior_analysis | ~8.6k | 4.6 MB | 3.8 MB | 760.0 KB | ~1.1k | ~90 | ~18.2k | 2026-12-18 |
| public.behavioral_profile_regen_queue | ~3.5k | 4.5 MB | 1.9 MB | 2.6 MB | ~660 | ~15.7k | ~329.8k | 2026-12-30 |
| zapp_history.conversation_daily_summaries | 0 | 3.3 MB | 8.0 KB | 3.2 MB | 0 | ~50 | ~12.2k |  |
| zapp_history.message_audio | 0 | 3.2 MB | 8.0 KB | 3.2 MB | 0 | ~40 | ~100 |  |
| zapp_history.message_embeddings | 0 | 3.2 MB | 0 B | 3.2 MB | 0 | ~40 | ~100 |  |
| public.activity_feed | ~11.9k | 2.7 MB | 1.9 MB | 768.0 KB | ~1.7k | ~7.6k | ~3.6k | 2026-12-22 |
| public.contact_emails | ~5.7k | 2.6 MB | 976.0 KB | 1.6 MB | ~290 | ~980 | ~4.3M | 2026-12-26 |
| public.social_sync_queue | ~12.5k | 2.3 MB | 1.5 MB | 752.0 KB | ~1.7k | ~3.7k | ~38.8k | 2027-01-01 |
| public.evento_publicacao_falha | ~3.9k | 2.0 MB | 640.0 KB | 1.3 MB | ~150 | ~90 | ~20 | 2026-12-26 |
| public.contact_analytical_profile_versions | ~840 | 2.0 MB | 1.4 MB | 160.0 KB | ~110 | ~7.3k | ~3.4k | 2026-12-25 |
| public.contact_cadence | ~2.4k | 1.9 MB | 1.3 MB | 632.0 KB | ~30 | ~680 | ~20.6k | 2026-12-26 |
| public.email_verifications | ~2.5k | 1.6 MB | 1.0 MB | 608.0 KB | ~130 | ~290 | ~8.1k | 2026-12-18 |
| public.staging_portal_sicoob | ~4.4k | 1.5 MB | 1.1 MB | 296.0 KB | 0 | ~2.5k | ~860 |  |
| public.fila_revisao | ~1.8k | 1.4 MB | 1008.0 KB | 432.0 KB | 1 | ~40 | ~1.8k | 2026-12-26 |
| zapp_history.messages | 0 | 1.2 MB | 8.0 KB | 1.2 MB | ~50 | ~310 | ~170 |  |
| public.people_intelligence_events | ~3k | 1.2 MB | 720.0 KB | 448.0 KB | ~220 | ~180 | ~3.8k | 2026-12-22 |
| public.suppliers | ~1.9k | 1.1 MB | 464.0 KB | 536.0 KB | ~320 | ~780 | ~1.6M | 2026-12-25 |
| public.cidades | ~5.6k | 1.1 MB | 720.0 KB | 344.0 KB | 0 | ~60 | ~55.9k |  |
| public.crm_alerts | ~4k | 1.1 MB | 880.0 KB | 168.0 KB | 0 | ~7.6k | ~10 | 2026-12-11 |
| public.lead_score_recompute_queue | ~4k | 792.0 KB | 400.0 KB | 352.0 KB | 0 | ~8.9k | ~1.7k | 2026-12-30 |
| public.contact_analytical_profiles | ~260 | 760.0 KB | 536.0 KB | 32.0 KB | ~40 | ~12.8k | ~9.6k | 2026-12-30 |
| public.sync_log | ~1.5k | 688.0 KB | 360.0 KB | 232.0 KB | 0 | ~60 | ~20 |  |
| public.customer_events | ~40 | 608.0 KB | 24.0 KB | 544.0 KB | ~30 | ~140 | ~5.5k | 2026-12-26 |
| zapp_history.phone_to_contact | ~3k | 584.0 KB | 280.0 KB | 264.0 KB | 0 | ~50 | ~100 |  |
| public.contact_social_media | ~1k | 560.0 KB | 312.0 KB | 208.0 KB | ~180 | ~50 | ~10k | 2026-12-24 |
| public.alerts | ~810 | 552.0 KB | 288.0 KB | 224.0 KB | ~80 | ~60.2k | ~24.8k | 2026-12-13 |
| public.system_health_snapshots | ~1.2k | 496.0 KB | 296.0 KB | 160.0 KB | ~150 | ~60 | ~3.3k | 2026-12-24 |
| public.company_stakeholder_map | ~950 | 488.0 KB | 216.0 KB | 240.0 KB | 0 | ~1.1k | ~18.1k |  |
| public.customer_purchases | 0 | 464.0 KB | 8.0 KB | 432.0 KB | ~30 | ~837k | ~360 | 2026-12-26 |
| public.automation_logs | ~1.2k | 392.0 KB | 240.0 KB | 112.0 KB | 0 | ~149.2k | ~66.1k | 2027-01-02 |
| ops_backup.acl_snapshot | ~1.9k | 344.0 KB | 304.0 KB | 0 B | 0 | ~40 |  |  |
| public.grupos_economicos | ~1.3k | 336.0 KB | 136.0 KB | 160.0 KB | 6 | ~120 | ~27.6k | 2026-12-26 |
| public.sales_playbooks | ~100 | 288.0 KB | 208.0 KB | 40.0 KB | 0 | ~16.2k | 8 | 2026-12-26 |
| public.cnaes | ~1.3k | 280.0 KB | 184.0 KB | 56.0 KB | 0 | ~50 | ~26k |  |
| public.carriers | ~390 | 224.0 KB | 48.0 KB | 136.0 KB | ~40 | ~830 | ~86.6k | 2026-12-24 |
| public.rpc_plan_snapshots | 8 | 224.0 KB | 80.0 KB | 48.0 KB | ~30 | ~440 | ~17.1k | 2026-12-26 |
| public.rodizio_distribuicao_staging | 0 | 216.0 KB | 8.0 KB | 184.0 KB | ~20 | ~30.8k | ~2.9k | 2026-12-26 |
| public.battle_cards | ~50 | 208.0 KB | 152.0 KB | 16.0 KB | 0 | ~50 | 8 | 2026-12-26 |
| public.system_alerts | ~110 | 208.0 KB | 80.0 KB | 88.0 KB | 0 | ~3.9k | ~9k | 2026-12-26 |
| public.customer_ownership_history | ~10 | 200.0 KB | 8.0 KB | 152.0 KB | 0 | ~5.4k | 4 | 2026-12-26 |
| public.profiles | ~20 | 192.0 KB | 56.0 KB | 96.0 KB | 1 | ~2.6k | ~758.9k | 2026-12-26 |
| public.tasks | ~30 | 192.0 KB | 24.0 KB | 128.0 KB | 8 | ~180 | ~17.7k | 2026-12-26 |
| public.deals | 3 | 160.0 KB | 8.0 KB | 112.0 KB | 8 | ~3.5M | ~10 | 2026-12-26 |
| public.disc_profile_config | 4 | 160.0 KB | 48.0 KB | 32.0 KB | 0 | ~630 | ~30 |  |
| public.automation_rules | ~70 | 152.0 KB | 56.0 KB | 56.0 KB | ~20 | ~3.1k | ~266.4k | 2026-12-26 |
| public.lead_score_history | 1 | 144.0 KB | 8.0 KB | 96.0 KB | ~10 | ~12.2k | 0 | 2026-12-26 |
| public.offer_suggestions | ~140 | 144.0 KB | 40.0 KB | 64.0 KB | 0 | ~70 | ~3.7k |  |
| public.rfm_analysis | 0 | 144.0 KB | 8.0 KB | 112.0 KB | ~20 | ~11.4k | ~1.6k | 2026-12-26 |
| zapp_history.conversations | 0 | 144.0 KB | 8.0 KB | 112.0 KB | ~30 | ~260 | ~90 |  |
| public.hidden_objections | ~110 | 136.0 KB | 24.0 KB | 80.0 KB | 1 | ~110 | ~20.8k |  |
| public.insights | ~170 | 136.0 KB | 40.0 KB | 64.0 KB | 1 | ~650 | ~35.4k |  |
| zapp_history.product_dictionary | ~100 | 136.0 KB | 24.0 KB | 80.0 KB | 0 | ~60 | 0 |  |
| public.vak_analysis_history | 0 | 128.0 KB | 8.0 KB | 96.0 KB | ~20 | ~17.1k | 0 | 2026-12-26 |
| public.email_logs | ~180 | 120.0 KB | 40.0 KB | 48.0 KB | 0 | ~150 | ~14.4k |  |
| public.external_data_audit_log | ~150 | 120.0 KB | 40.0 KB | 48.0 KB | ~50 | ~60 | 2 |  |
| public.churn_predictions | 6 | 112.0 KB | 16.0 KB | 64.0 KB | 0 | ~11k | ~220 |  |
| public.commissions | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~30 | ~60 | 1 | 2026-12-26 |
| public.connector_log | 0 | 112.0 KB | 24.0 KB | 48.0 KB | 0 | ~60 | ~40 |  |
| public.contact_addresses | ~20 | 112.0 KB | 8.0 KB | 64.0 KB | ~10 | ~4.6k | ~5.5k | 2026-12-26 |
| public.cs_accounts | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~40 | ~11.8k | 0 | 2026-12-16 |
| public.disc_analysis_history | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~40 | ~122.7k | ~80 | 2026-12-26 |
| public.form_submissions | 0 | 112.0 KB | 8.0 KB | 80.0 KB | 7 | ~870 | ~6.5k | 2026-12-26 |
| public.nurturing_executions | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~20 | ~6.5k | ~760 | 2026-12-26 |
| public.proposals | 1 | 112.0 KB | 8.0 KB | 96.0 KB | 0 | ~7.9k | 0 |  |
| public.sales_activities | 5 | 112.0 KB | 8.0 KB | 64.0 KB | ~20 | ~1.9k | ~1.3k | 2026-12-26 |
| public.sequence_send_log | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~20 | ~11.3k | 0 | 2026-12-26 |
| public.sequence_steps | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~30 | ~18.7k | ~12.8k | 2026-12-26 |
| public.workspace_accounts | ~30 | 112.0 KB | 32.0 KB | 48.0 KB | 0 | ~5.4k | 1 |  |
| zapp_history.message_links | 2 | 112.0 KB | 8.0 KB | 96.0 KB | 0 | ~150 | 0 |  |
| zapp_history.message_media | 0 | 112.0 KB | 8.0 KB | 96.0 KB | 0 | ~40 | ~100 |  |
| public.cadastro_triagem | ~60 | 104.0 KB | 16.0 KB | 48.0 KB | ~40 | ~5k | ~6.2k | 2026-12-26 |
| public.notifications | ~10 | 104.0 KB | 16.0 KB | 48.0 KB | ~40 | ~8.6k | ~2.6k | 2026-12-26 |
| public.role_permissions | ~60 | 104.0 KB | 16.0 KB | 48.0 KB | 0 | ~660 | ~530 |  |
| public.supplier_evaluations | 0 | 104.0 KB | 0 B | 80.0 KB | 0 | ~2k | ~110 | 2026-12-26 |
| public.user_known_devices | ~10 | 104.0 KB | 32.0 KB | 32.0 KB | ~20 | ~50 | ~14.2k | 2026-12-15 |
| public.carrier_pracas | 0 | 96.0 KB | 8.0 KB | 64.0 KB | 9 | ~430 | ~8.9k | 2026-12-26 |
| public.company_regime_tributario | 0 | 96.0 KB | 8.0 KB | 64.0 KB | 6 | ~3.7k | ~3.2k | 2026-12-26 |
| public.contact_behavior | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~7.8k | ~3.1k | 2026-12-26 |
| public.contact_relatives | ~10 | 96.0 KB | 8.0 KB | 48.0 KB | ~10 | ~210.2k | ~1.4k | 2026-12-26 |
| public.contact_relatives_audit | ~30 | 96.0 KB | 40.0 KB | 16.0 KB | ~20 | ~7.2k | ~10 | 2026-12-26 |
| public.custom_field_values | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~11.2k | 0 | 2026-12-26 |
| public.custom_fields | 9 | 96.0 KB | 8.0 KB | 48.0 KB | 7 | ~5.4k | 0 | 2026-12-26 |
| public.customer_health_scores | 1 | 96.0 KB | 8.0 KB | 80.0 KB | 0 | ~84.2k | ~300 |  |
| public.customer_quotes | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~20 | ~2.8k | ~2k | 2026-12-25 |
| public.customer_sdr_history | 5 | 96.0 KB | 8.0 KB | 80.0 KB | 0 | ~4.2k | ~70 |  |
| public.entity_change_logs | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~10.4k | ~1.3k | 2026-12-23 |
| public.evento_inbox | 2 | 96.0 KB | 16.0 KB | 40.0 KB | ~30 | ~1.2k | ~1.2k | 2026-12-26 |
| public.favorites | 1 | 96.0 KB | 8.0 KB | 48.0 KB | ~40 | ~35.2k | 0 | 2026-12-26 |
| public.forms | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~20 | ~2.5k | ~1.2k | 2026-12-26 |
| public.metaprogram_analysis | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~17.6k | 0 | 2026-12-25 |
| public.mql_classifications | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~20 | ~4.4k | ~780 | 2026-12-16 |
| public.pipeline_stages | 8 | 96.0 KB | 8.0 KB | 48.0 KB | 6 | ~22.2k | ~60 | 2026-12-26 |
| public.pix_accounts | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~17.5k | ~100 | 2026-12-26 |
| public.rfm_history | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~50 | ~3.7k | ~1.2k | 2026-12-25 |
| public.rodizio_execucoes | 0 | 96.0 KB | 8.0 KB | 16.0 KB | 2 | ~1.2k | 0 |  |
| public.sales | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~10 | ~3.1k | ~3.4k | 2026-12-26 |
| public.sales_opportunities | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~10 | ~3.6k | ~1.4k | 2026-12-26 |
| public.salespeople | ~10 | 96.0 KB | 8.0 KB | 48.0 KB | ~40 | ~28.9k | ~30 | 2026-12-26 |
| public.sequence_events | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~13.3k | ~5.3k | 2026-12-26 |
| public.social_profiles | 0 | 96.0 KB | 8.0 KB | 80.0 KB | 0 | ~90 | ~3.7k |  |
| public.supplier_scores | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~20 | ~3.5k | ~1.8k | 2026-12-26 |
| public.xp_history | 2 | 96.0 KB | 8.0 KB | 48.0 KB | ~20 | ~2.4k | ~210 | 2026-12-26 |
| public.config_regras_negocio | ~40 | 88.0 KB | 16.0 KB | 32.0 KB | 0 | ~98.9k | ~1.1M | 2026-12-26 |
| public.daily_challenges | ~260 | 88.0 KB | 40.0 KB | 16.0 KB | 0 | ~60 | 0 |  |
| public.data_retention_policies | ~30 | 88.0 KB | 16.0 KB | 32.0 KB | ~40 | ~1k | ~430 | 2026-12-15 |
| public.integration_logs | 2 | 88.0 KB | 16.0 KB | 32.0 KB | ~40 | ~530 | 0 | 2026-12-26 |
| public.lead_sources | ~10 | 88.0 KB | 16.0 KB | 32.0 KB | 0 | ~20.2k | ~80 |  |
| public.sales_tasks | 0 | 88.0 KB | 0 B | 64.0 KB | 0 | ~70 | 0 |  |
| public.sequence_enrollments | 0 | 88.0 KB | 0 B | 64.0 KB | 0 | ~60.9k | ~47.6k | 2026-12-26 |
| public.supplier_homologations | 0 | 88.0 KB | 8.0 KB | 72.0 KB | 0 | ~50 | ~93.4k |  |
| public.trigger_bundles | 6 | 88.0 KB | 8.0 KB | 72.0 KB | 0 | ~80 | 0 |  |
| public.users | ~40 | 88.0 KB | 8.0 KB | 40.0 KB | 5 | ~917.6k | ~2.5k | 2026-12-26 |
| _dormant.alertas_inativacao | 0 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~100 | 0 |  |
| public.achievements | ~60 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~290 | ~320 |  |
| public.carrier_evaluations | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~50 | ~130 |  |
| public.carrier_homologations | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~60 | ~25.4k |  |
| public.carrier_scores | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~90 | ~40 |  |
| public.contact_education | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~5.9k | ~2.8k | 2026-12-23 |
| public.contact_professional_history | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~6.6k | ~2.1k | 2026-12-23 |
| public.conversation_topics_catalog | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~50 | ~3.6k | 2026-12-16 |
| public.cooperativa_indicadores_ifdata | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~5k | 3 | 2026-12-26 |
| public.csat_surveys | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~10 | ~45.7k | 0 | 2026-12-26 |
| public.deal_velocity_analysis | 1 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~10.9k | 0 |  |
| public.disc_analysis_history_audit | 0 | 80.0 KB | 32.0 KB | 16.0 KB | ~40 | ~7.2k | 0 | 2026-12-26 |
| public.forecast_periods | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~680 | ~300 | 2026-12-16 |
| public.health_alert_settings | ~30 | 80.0 KB | 8.0 KB | 32.0 KB | 0 | ~1.5k | ~32.5k | 2026-12-26 |
| public.lead_entradas | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 2 | ~220 | ~80 |  |
| public.lead_scores | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~30 | ~10.8k | ~2.1k | 2026-12-26 |
| public.nurturing_enrollments | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~870 | ~3.5k | 2026-12-26 |
| public.outbox | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~10 | ~15.6k | ~6.5k | 2026-12-26 |
| public.purchase_history | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~2.5k | ~4.9k |  |
| public.relationship_score_history | 7 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~330.7k | ~390 |  |
| public.reminders | 3 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~30.4k | 0 |  |
| public.rfm_metrics | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~50 | ~1.2k | 2026-12-25 |
| public.rpc_perf_samples | 8 | 80.0 KB | 8.0 KB | 32.0 KB | ~50 | ~11.3k | ~20 | 2026-12-24 |
| public.salesperson_preferences | ~10 | 80.0 KB | 8.0 KB | 32.0 KB | ~40 | ~370 | ~4k | 2026-12-25 |
| public.scheduled_visits | 3 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~3.7k | 0 |  |
| public.sdr_alert_history | ~90 | 80.0 KB | 32.0 KB | 16.0 KB | 0 | ~60 | 0 |  |
| public.sdr_closer_assignments | 4 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~100 | ~110 |  |
| public.sequence_email_reservations | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~22.1k | ~3.8k | 2026-12-26 |
| public.supplier_purchase_events | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~30 | ~320 | ~760 | 2026-12-26 |
| public.supplier_purchases | 0 | 80.0 KB | 8.0 KB | 48.0 KB | 9 | ~2.2k | ~1.4k | 2026-12-26 |
| public.supplier_score_history | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~380 | ~30 | 2026-12-26 |
| public.trigger_types | ~20 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~80 | ~130 |  |
| public.uapi_sessions | ~20 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~80 | 0 |  |
| zapp_history.async_request_log | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~60 | 0 |  |
| public.activity_goals | ~10 | 72.0 KB | 8.0 KB | 32.0 KB | 6 | ~370 | ~4.7k | 2026-12-26 |
| public.ai_gateway_metrics_2026_11 | 8 | 72.0 KB | 8.0 KB | 56.0 KB | 0 | ~140 | ~6.8k |  |
| public.ai_gateway_metrics_2027_01 | 0 | 72.0 KB | 8.0 KB | 56.0 KB | 0 | ~130 | ~21.7k |  |
| public.compatibility_settings | ~30 | 72.0 KB | 8.0 KB | 32.0 KB | 0 | ~970 | ~32.5k | 2026-12-26 |
| public.disc_approach_recommendations | ~10 | 72.0 KB | 24.0 KB | 16.0 KB | 0 | ~60 | 0 |  |
| public.feature_flags | 0 | 72.0 KB | 24.0 KB | 16.0 KB | 0 | ~660 | ~140 |  |
| public.salesperson_xp | ~10 | 72.0 KB | 8.0 KB | 32.0 KB | ~50 | ~370 | ~6.3k | 2026-12-26 |
| public.user_roles | ~10 | 72.0 KB | 8.0 KB | 32.0 KB | 0 | ~101.9k | ~27.5M | 2026-12-26 |
| public.ai_recommendation_audit_logs_v2 | ~60 | 64.0 KB | 16.0 KB | 16.0 KB | 0 | ~7.3k | 0 |  |
| public.behavioral_insight_feedback | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~20 | ~32.3k | ~30 | 2026-12-26 |
| public.connection_configs | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 8 | ~220 | ~20 |  |
| public.contact_automation_settings | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~50 | ~10.6k | 0 | 2026-12-26 |
| public.contact_sensitive_personal_data | ~20 | 64.0 KB | 8.0 KB | 16.0 KB | ~20 | ~6k | ~5.1k | 2026-12-25 |
| public.coop_sistemas | 8 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~70 | 0 |  |
| public.custom_reports | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~40 | ~3.3k | 0 | 2026-12-26 |
| public.data_quality_audits | 0 | 64.0 KB | 16.0 KB | 16.0 KB | 0 | ~80 | 0 |  |
| public.deal_stage_history | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~30 | ~210 | 0 | 2026-12-25 |
| public.documents | 1 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~10.9k | 0 |  |
| public.evento_destinos | 1 | 64.0 KB | 8.0 KB | 16.0 KB | ~20 | ~269.7k | ~660 | 2026-12-26 |
| public.landing_pages | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~1.1k | ~2.1k |  |
| public.lead_history | 0 | 64.0 KB | 8.0 KB | 32.0 KB | 9 | ~160 | ~220 | 2026-12-26 |
| public.lead_score_rules | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~20 | ~50 | ~20 |  |
| public.lead_score_threshold_automations | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~50 | ~2.7k | 0 | 2026-12-25 |
| public.meeting_summaries | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 1 | ~7.2k | ~3.6k |  |
| public.mql_criteria | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~50 | ~4.4k | ~40 | 2026-12-16 |
| public.notification_logs | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~3.7k | 3 |  |
| public.nurturing_workflows | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~30 | ~117.1k | 0 | 2026-12-26 |
| public.permissions | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~580 | ~2.8k |  |
| public.pipelines | 1 | 64.0 KB | 8.0 KB | 16.0 KB | ~10 | ~21.8k | 7 | 2026-12-26 |
| public.quick_notes | 1 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~3.6k | 0 |  |
| public.rate_limit_windows | 1 | 64.0 KB | 8.0 KB | 32.0 KB | ~30 | ~53.2k | ~118k | 2027-01-02 |
| public.rfm_segment_config | ~10 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~70 | ~80 |  |
| public.sales_team_members | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~620 | ~20 |  |
| public.seller_daily_metrics | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~50 | 5 |  |
| public.territories | 0 | 64.0 KB | 8.0 KB | 32.0 KB | 6 | ~620 | ~2.5k | 2026-12-26 |
| public.user_goals | 6 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~170 | 0 |  |
| public.whatsapp_instances | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~70 | 4 |  |
| public.win_loss_reasons | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~40 | ~60 | ~40 |  |
| singu_migration._checklist | ~50 | 64.0 KB | 16.0 KB | 16.0 KB | 0 | ~40 | 0 |  |
| public.abm_accounts | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~80 | ~290 |  |
| public.cadence_enrollments | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~50 | ~226k |  |
| public.campaign_members | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~50 | ~14.4k |  |
| public.carrier_score_history | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 0 | ~60 | 0 |  |
| public.carteira_protecoes | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~70 | ~176k |  |
| public.company_cadences | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~50 | ~3.6k |  |
| public.deal_rooms | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~80 | ~5.5k |  |
| public.entity_relationships | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~580 | 3 |  |
| public.handoff_requests | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~7.2k | ~3.6k |  |
| public.lead_assignments | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~2.5k | ~8.4k |  |
| public.lead_routing_rules | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 0 | ~70 | 0 |  |
| public.outbox_entregas | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~31.1k | ~410 | 2026-12-26 |
| public.pix_accounts_historico | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~2.2k | ~1.6k | 2026-12-26 |
| public.push_subscriptions | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 0 | ~60 | ~5.2k |  |
| public.score_history | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~50 | ~3.8k |  |
| public.search_products_cache | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~70 | 0 |  |
| public.sequences | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~108k | ~5.7k | 2026-12-26 |
| _dormant.disc_compatibility | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~50 | 0 |  |
| _dormant.inactivity_alerts | 0 | 48.0 KB | 8.0 KB | 16.0 KB | ~40 | ~150 | ~4k | 2026-12-26 |
| public.alert_rules | 6 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~80 | 0 |  |
| public.attribution_touchpoints | 0 | 48.0 KB | 8.0 KB | 16.0 KB | 7 | ~8.1k | 0 | 2026-12-26 |
| public.automations | 3 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | 0 |  |
| public.badges | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | 0 |  |
| public.calendar_events | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~70 | ~10.9k |  |
| public.carrier_qualification_config | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | 0 |  |
| public.churn_risk_factors | 4 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | 0 |  |
| public.closing_score_config | 5 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | 0 |  |
| public.cognitive_bias_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~70 | ~19.9k |  |
| public.competitive_losses | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~50 | ~4.8k |  |
| public.contact_decision_making | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | ~9.8k |  |
| public.contact_influence | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~50 | ~10.2k |  |
| public.contact_metaprograms | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~50 | ~10k |  |
| public.contact_next_actions | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~90 | ~7.5k |  |
| public.contact_personality | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | ~9.6k |  |
| public.contact_rapport_strategy | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | ~7.7k |  |
| public.disc_templates | 5 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | ~40 |  |
| public.document_signatures | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~7.3k | ~4.1k |  |
| public.emotional_states_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~70 | ~19.9k |  |
| public.eq_analysis_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~70 | ~45.5k |  |
| public.geo_allowed_countries | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~50 | 0 |  |
| public.inactivity_alerts | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~60 | ~14.5k |  |
| public.interaction_templates | 4 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | ~30 |  |
| public.knowledge_base_articles | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | 0 |  |
| public.lead_score_threshold_log | 0 | 48.0 KB | 8.0 KB | 16.0 KB | ~20 | ~8k | 0 | 2026-12-25 |
| public.lead_score_thresholds | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 4 | ~50 | 5 |  |
| public.loss_reasons | 8 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~240 | ~60 |  |
| public.meetings | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~70 | ~10.8k |  |
| public.migration_password_reset_log | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~60 | 0 |  |
| public.model_pricing_v2 | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | 0 |  |
| public.portfolio_settings | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | 0 |  |
| public.sales_goals | 1 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | 0 |  |
| public.sales_scripts | 3 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~80 | ~20 |  |
| public.script_sections | 1 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | 7 |  |
| public.sleight_of_mouth_examples | 2 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~140 | 0 |  |
| public.sleight_of_mouth_patterns | ~10 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~80 | ~70 |  |
| public.smart_segments | 4 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~70 | 0 |  |
| public.sms_campaign_recipients | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~80 | ~3.7k |  |
| public.sms_templates | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | 0 |  |
| public.social_life_events | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~60 | ~3.7k |  |
| public.supplier_qualification_config | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~1.1k | ~1k |  |
| public.trigger_ab_tests | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~90 | ~3.7k |  |
| public.trigger_channel_effectiveness | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~60 | ~3.7k |  |
| public.user_ui_preferences | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 5 | ~50 | ~4.8k |  |
| public.validacoes_ic | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~80 | ~3.9k |  |
| public.win_loss_records | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~60 | 0 |  |
| zapp_history.edge_function_templates | 0 | 48.0 KB | 8.0 KB | 16.0 KB | 0 | ~50 | 2 |  |
| zapp_history.location_dictionary | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~50 | 0 |  |
| zapp_history.whatsapp_connections | 1 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~50 | 0 |  |
| public.ai_chat_threads | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 0 | ~70 | 0 |  |
| public.ai_gateway_metrics_2026_09 | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~130 | ~6.8k |  |
| public.ai_gateway_metrics_2026_10 | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~130 | ~6.8k |  |
| public.ai_gateway_metrics_2027_02 | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | 6 | ~1.1k |  |
| public.campaign_recipients | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~70 | ~7.3k |  |
| public.carteira_alertas | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | ~2.4k |  |
| public.churn_risk_scores | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~2.5k | ~19.3k |  |
| public.conversational_search_cache | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | 3 |  |
| public.customer_surveys | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | ~14.4k |  |
| public.deal_competitors | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | 3 |  |
| public.disc_communication_logs | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~70 | ~19.5k |  |
| public.economic_group_members | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~50 | ~3.6k |  |
| public.email_campaigns | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 0 | ~90 | 0 |  |
| public.email_finder_results | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | ~7.3k |  |
| public.email_thread_summaries | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | 0 |  |
| public.empresa_fusoes | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~20 | 0 |  |
| public.estados | ~30 | 40.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | ~240 |  |
| public.evolution_webhook_dlq | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~10 | ~5.1k |  |
| public.favorite_templates | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~50 | ~20 |  |
| public.landing_page_submissions | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~80 | ~7.2k |  |
| public.lead_magnets | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~570 | ~720 |  |
| public.life_events | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~620 | ~209.2k |  |
| public.nps_surveys | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~50 | ~9.6k |  |
| public.playbook_usage_log | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~2.4k | ~1.2k |  |
| public.semantic_search_cache | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | 0 |  |
| public.smart_notifications | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~4.8k | ~39.5k |  |
| public.social_scraping_schedule | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~60 | ~3.7k |  |
| public.stakeholder_alerts | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~2.5k | ~4.9k |  |
| public.support_tickets | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 0 | ~5k | ~2.4k |  |
| public.tags | ~10 | 40.0 KB | 8.0 KB | 32.0 KB | 0 | ~60 | ~70 |  |
| public.trigger_intensity_history | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~12.1k | ~3.7k |  |
| public.trigger_usage_history | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~90 | ~3.6k |  |
| _dormant.client_values | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~100 |  |
| _dormant.rfm_analysis | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~100 |  |
| _dormant.trigger_channel_effectiveness | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~100 |  |
| public.abm_buying_committee | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~70 | 0 |  |
| public.ai_gateway_budget | 0 | 32.0 KB | 8.0 KB | 16.0 KB | ~40 | ~100 | ~1.3k |  |
| public.automation_executions | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~10.8k | 2 |  |
| public.campaigns | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | 3 |  |
| public.carteira_pesquisas_existencia | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | 1 |  |
| public.category_metrics | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~210 | ~20 |  |
| public.client_values | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~208.8k |  |
| public.closing_moment_analysis | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~7.7k | 0 |  |
| public.commission_rules | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~70 | 0 |  |
| public.communication_preferences | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~7.3k |  |
| public.compatibility_alerts | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~7.3k |  |
| public.competitors | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~70 | 0 |  |
| public.connection_anomalies | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | 0 |  |
| public.contact_eq_scores | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~8.5k | 0 |  |
| public.contact_notes | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~50 | ~7.3k |  |
| public.contact_objection_scripts | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~7.3k | 0 |  |
| public.contact_preferences | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~8k |  |
| public.contato_fusoes | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | 5 | 0 |  |
| public.contato_nao_contatar | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | 6 | 0 |  |
| public.contratos_produzidos | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 1 | ~10 | ~20 |  |
| public.conversation_analyses | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~4.8k | ~2.4k |  |
| public.crm_consent_audit_logs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~80 | ~7.3k |  |
| public.crm_objection_intelligence | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~7.3k |  |
| public.cs_health_signals | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~600 |  |
| public.cs_nps_responses | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~4.9k | ~2.4k |  |
| public.deal_items | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~50 | 3 |  |
| public.deal_room_documents | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | 0 |  |
| public.deal_room_milestones | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~4.5k | ~2.2k |  |
| public.deal_room_stakeholders | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~4.8k | ~2.4k |  |
| public.decision_criteria | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~70 | ~7.5k |  |
| public.digest_history | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 1 | ~80 | 0 |  |
| public.disc_conversion_metrics | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | 6 |  |
| public.document_templates | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~80 | 0 |  |
| public.document_views | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~80 | 0 |  |
| public.duplicate_candidates | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | 3 |  |
| public.embedding_configs | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~60 | 0 |  |
| public.emotional_anchors | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~208.5k |  |
| public.emotional_trend_snapshots | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~385.5k | 0 |  |
| public.eq_assessment_questions | ~10 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~60 | ~80 |  |
| public.equipe_trilha | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~10 | 0 |  |
| public.follow_up_approvals | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~7.2k | 0 |  |
| public.forecast_snapshots | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~50 | 0 |  |
| public.incoming_webhook_dlq | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~14k |  |
| public.lead_magnet_downloads | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~4.8k | ~2.4k |  |
| public.lead_vinculo_revisao | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | 5 | 0 |  |
| public.lux_intelligence | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~90 | ~11k |  |
| public.lux_webhook_config | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~80 | 0 |  |
| public.oauth_tokens | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~60 | 0 |  |
| public.objection_example_feedback | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~50 | 0 |  |
| public.password_reset_requests | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 2 | ~80 | 4 |  |
| public.pre_contact_briefings | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~3.8k | 0 |  |
| public.product_novelties | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~580 | 0 |  |
| public.revops_benchmarks | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~50 | 0 |  |
| public.revops_snapshots | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~50 | 0 |  |
| public.sales_forecasts | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | 3 |  |
| public.sla_rules | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~60 | 0 |  |
| public.sla_violations | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~4.8k | ~2.4k |  |
| public.smart_reminders | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~19.5k | 0 |  |
| public.sms_campaigns | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~70 | 0 |  |
| public.sms_opt_outs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~10.7k | ~1.2k |  |
| public.suggested_life_events | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~60 | ~3.7k |  |
| public.territory_assignments | 0 | 32.0 KB | 0 B | 32.0 KB | 0 | ~200 | ~400 |  |
| public.ticket_comments | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~70 | 3 |  |
| public.user_badges | 0 | 32.0 KB | 0 B | 32.0 KB | 0 | ~50 | 5 |  |
| public.vak_keywords | ~40 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~60 | ~250 |  |
| public.webauthn_credentials | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~50 | 0 |  |
| public.weekly_challenges | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~60 | 0 |  |
| public.whatsapp_ingestion_logs | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~3.6k | 1 |  |
| public.whatsapp_sync_cursor | 1 | 32.0 KB | 8.0 KB | 16.0 KB | 1 | ~10.9k | ~2.4k |  |
| zapp_history.admin_grants | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 3 | ~60 | 3 |  |
| zapp_history.ai_cost_log | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~100 |  |
| zapp_history.ai_training_dataset | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~100 |  |
| zapp_history.disc_playbook | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~50 | 0 |  |
| zapp_history.runtime_config | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~60 | ~10 |  |
| _dormant.blocked_ips | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.carrier_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.client_portfolio | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.cognitive_bias_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.collectible_badges | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.communication_cadence | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.communication_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.contact_cadence | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.contact_compatibility | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.contact_metaprograms | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.contact_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.contact_relationships | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~250 | 0 |  |
| _dormant.contact_rfm_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.contact_time_analysis | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~100 |  |
| _dormant.custom_field_values | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.custom_fields | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.customer_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.daily_streak_achievements | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.dashboard_layouts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 3 |  |
| _dormant.deal_products_catalog | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.deals | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~330 | 0 |  |
| _dormant.disc_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.disc_communication_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.disc_conversion_metrics | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.emotional_states_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.entity_versions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.eq_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.favorite_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.feed_reactions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.health_alert_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.hidden_objections | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.icp_data | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.influence_network | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.ip_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.lead_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.password_reset_requests | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.personalized_message_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.progressive_goals | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.prospect_cadences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.push_subscriptions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 3 |  |
| _dormant.quotes | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.rate_limit_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.rfm_metrics | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.sales_streaks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.saved_filters | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 3 |  |
| _dormant.score_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.social_behavior_analysis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.social_life_events | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.social_profiles | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.social_scraping_schedule | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.stakeholder_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.supplier_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.supplier_products | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.tournament_participants | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.trigger_ab_tests | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| _dormant.trigger_intensity_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.user_companies_link | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.user_favorite_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.user_mfa_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 3 |  |
| _dormant.vak_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | ~100 |  |
| _dormant.webauthn_credentials | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.weekly_report_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.weekly_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.whatsapp_instances | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.whatsapp_messages | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~100 |  |
| public.abm_account_plans | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | 0 |  |
| public.abm_campaigns | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | ~160 |  |
| public.access_security_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | ~50.4k |  |
| public.ai_chat_messages | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 0 |  |
| public.ai_tone_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | ~3.6k |  |
| public.attribution_models_cache | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.brain_dominance_analysis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | ~7.3k |  |
| public.call_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~32.8k | 0 |  |
| public.canned_responses | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.city_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.clients | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | 3 |  |
| public.cnpj_cache | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~200 |  |
| public.company_territories | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~50 | ~5.2k |  |
| public.connection_quotas | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~50 | ~20 |  |
| public.connection_test_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | ~310 |  |
| public.contact_business_context | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | ~7.4k |  |
| public.contact_family_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~560 | ~7.4k |  |
| public.contact_predictive_roadmap | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | ~7.5k |  |
| public.contact_report_overrides | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | ~7.2k |  |
| public.contact_time_analysis | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~50 | ~7.7k |  |
| public.contact_trigger_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~9.7k | 0 |  |
| public.crm_cadence_rules | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | ~180 |  |
| public.dashboard_layouts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 3 |  |
| public.deal_chat_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~210 | 0 |  |
| public.deal_forecasts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~11.5k | 0 |  |
| public.deal_outcomes | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~860 | 0 |  |
| public.deal_room_activities | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.deal_room_comments | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.device_login_notifications | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | 0 |  |
| public.economic_groups | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | ~3.6k |  |
| public.evento_inbox_erros | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10 | 8 |  |
| public.forecast_categories_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.forecast_quota_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | ~300 |  |
| public.import_jobs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | 3 |  |
| public.incoming_webhook_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~20 |  |
| public.incoming_webhook_nonces | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| public.incoming_webhooks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | 0 |  |
| public.integrations | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~70 | 3 |  |
| public.intent_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | ~250 |  |
| public.intent_tracking_pixels | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~190 | 0 |  |
| public.ip_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| public.lead_score_config | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| public.neuro_behavioral_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~4k |  |
| public.neuro_pnl_sessions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~4.8k | ~5k |  |
| public.notification_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.pipeline_stage_transitions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~570 | ~300 |  |
| public.proximo_passo_feedback | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | ~20 |  |
| public.redistribution_log | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~4.8k | ~2.4k |  |
| public.report_executions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.revops_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | ~300 |  |
| public.sales_cadences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 3 |  |
| public.scheduled_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 3 |  |
| public.schema_drift_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| public.secret_rotation_log | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.sentiment_annotations | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | ~2.4k |  |
| public.social_consent_audit | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3.7k |  |
| public.suggested_rapport_intel | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~560 | ~4.1k |  |
| public.user_contacts_link | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~20.7k | 0 |  |
| public.user_disc_profile | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.vak_profiles | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~5.1k | 0 |  |
| public.visit_checkins | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~4.8k | ~2.4k |  |
| public.webhook_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| public.webhooks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 3 |  |
| public.weekly_report_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~620 | 0 |  |
| public.weekly_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| public.whatsapp_kpis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| public.whatsapp_messages_index | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~2.4k | 0 |  |
| public.win_loss_insights | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| _dormant.access_denied_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.active_power_ups | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.active_sessions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.activity_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.alert_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.api_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.automation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.automation_rules | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.available_spins | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.battle_participants | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.bitrix24_sync_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.cadence_steps | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.cadence_tasks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.cadences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.challenge_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.chat_conversations | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.chat_messages | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.circuit_breaker_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.cognitive_biases | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.compatibility_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~140 | 0 |  |
| _dormant.compatibility_settings | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.competitive_chat_messages | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.competitive_seasons | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.contact_availability | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.contact_relatives | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.daily_challenge_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.daily_metrics | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.dashboard_widgets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.deal_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.deal_products | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.decision_criteria | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.demand_forecasts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.digital_signatures | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.disc_interaction_signals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.disc_questions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.document_signers | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.email_tracking_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.emotional_anchors | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.emotional_states | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.eq_pillar_details | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.feed_comments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.health_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.insights | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.inventory_levels | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.known_devices | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.kudos | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.lead_routing_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.life_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.login_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.login_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.lux_intelligence | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.metaprogram_analysis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.metaprogram_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.mfa_verification_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.notes | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.notification_preferences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.notifications | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.objection_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.objections_library | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.offer_suggestions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.performance_bets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.playbook_items | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.playbook_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.playbooks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.price_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.price_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.prize_wheel_spins | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.products | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.purchase_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.quote_sync_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.rank_change_notifications | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.rate_limit_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.reauthentication_requests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.rfm_calculations | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.rfm_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.sales_battles | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.sales_goals | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.sales_territories | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.salesperson_badges | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.salesperson_leagues | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.script_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.security_alert_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.security_alert_settings | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 3 |  |
| _dormant.sms_verification_codes | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.social_mentions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.3k | 0 |  |
| _dormant.stock_movements | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.supplier_orders | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.supplier_risk_assessments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.tasks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.team_closers | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.teams | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.template_performance | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | 0 |  |
| _dormant.territory_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.time_analysis | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~150 | 0 |  |
| _dormant.tournament_matches | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.tournaments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.trigger_suggestions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.2k | 0 |  |
| _dormant.trigger_usage_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.user_roles | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~50 | 4 |  |
| _dormant.vak_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.victory_feed | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.webauthn_challenges | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| _dormant.weekly_matchups | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.whatsapp_kpis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.workflow_action_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.workflow_actions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.workflow_executions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.workflow_rules | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.workflow_triggers | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.workflows | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public._stg_pac_nums | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.abm_whitespace_opportunities | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| public.access_blocked_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~110 | 0 |  |
| public.ai_recommendation_audit_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.2k | 0 |  |
| public.ai_recommendation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.2k | 0 |  |
| public.applied_objection_responses | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.asia_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 4 |  |
| public.coaching_scorecards | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~6.6k | 0 |  |
| public.contact_communication_style | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~8.1k | 0 |  |
| public.contact_preferences_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.2k | 0 |  |
| public.contact_time_analysis_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.2k | 0 |  |
| public.contact_values | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~19.4k | 0 |  |
| public.crm_automation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.4k | 0 |  |
| public.crm_automation_reprocess_queue | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.crm_metric_overrides | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.3k | 0 |  |
| public.cron_secrets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.cs_qbrs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| public.cs_renewals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~350 | 0 |  |
| public.disc_assessments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~8.1k | 0 |  |
| public.ficha360_conversation_summaries | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.2k | 0 |  |
| public.follow_up_approvals_v2 | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~36.6k | 0 |  |
| public.guardrail_ml_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.intent_signals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~10.9k | 0 |  |
| public.interaction_summaries | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~10.8k | 0 |  |
| public.life_events_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.2k | 0 |  |
| public.login_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| public.marketing_campaign_stats | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~10.8k | 0 |  |
| public.marketing_roi_data | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.mcp_tool_calls | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.message_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.nlp_extractions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| public.nlp_feedback | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~15.8k | 0 |  |
| public.notification_preferences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | ~42.2k |  |
| public.objections | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~15.8k | 0 |  |
| public.ragas_scores | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.rapport_score_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.5k | 0 |  |
| public.reframing_analysis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.8k | 0 |  |
| public.reframing_analysis_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.6k | 0 |  |
| public.rodizio_teto_historico | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 4 |  |
| public.satisfaction_scores | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~107.9k | 0 |  |
| public.shared_interests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~205.4k | 0 |  |
| public.sm_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| public.system_config | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~580 | ~10 |  |
| public.trigger_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~120 | 0 |  |
| public.trigger_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~15.8k | 0 |  |
| public.whatsapp_transcriptions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| public.xbz_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 4 |  |
| singu_migration._errors | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| singu_migration._source_schema | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.company_tags | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.contact_tags | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.interaction_participants | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.sla_configs | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| _dormant.supplier_order_items | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.ai_gateway_metrics | 0 | 0 B | 0 B | 0 B | 0 | 0 | 0 |  |


## Índices nunca usados (candidatos a remoção; ignore PK/UNIQUE)

| índice | tabela | tamanho |
|---|---|---|
| idx_cidades_uf | public.cidades | 80.0 KB |
| idx_companies_search | public.companies | 11.4 MB |
| idx_company_cnaes_canonico | public.company_cnaes | 18.8 MB |
| idx_company_rfm_scores_segment_id | public.company_rfm_scores | 344.0 KB |
| idx_contact_emails_email_minusculo | public.contact_emails | 296.0 KB |
| idx_events_customer | public.customer_events | 88.0 KB |
| idx_customer_purchases_customer_data | public.customer_purchases | 136.0 KB |
| idx_email_verif_email | public.email_verifications | 168.0 KB |
| idx_leads_company_id | public.leads | 168.0 KB |
| idx_leads_contact | public.leads | 224.0 KB |
| idx_leads_criador_criado | public.leads | 816.0 KB |
| social_insights_contact_id_idx | public.social_insights | 304.0 KB |
| idx_suppliers_homologado_score | public.suppliers | 136.0 KB |
| idx_whatsapp_messages_user_company_ts | public.whatsapp_messages | 6.6 MB |
| idx_cds_embedding | zapp_history.conversation_daily_summaries | 1.6 MB |
| idx_cds_embedding_1024 | zapp_history.conversation_daily_summaries | 1.6 MB |
| idx_ma_embedding | zapp_history.message_audio | 1.6 MB |
| idx_ma_embedding_1024 | zapp_history.message_audio | 1.6 MB |
| idx_me_vector | zapp_history.message_embeddings | 1.6 MB |
| idx_me_vector_1024 | zapp_history.message_embeddings | 1.6 MB |
| idx_messages_content_fts | zapp_history.messages | 72.0 KB |


## Storage

| bucket | objetos (~) | tamanho |
|---|---|---|
| logos | ~49.5k | 6.0 GB |


## Auth (agregados)

| métrica | valor |
|---|---|
| usuários (~) | ~20 |
| confirmados (~) | ~20 |
| criados últimos 30d (~) | 0 |

| provider | usuários (~) |
|---|---|
| email | ~20 |


## Consultas mais custosas (pg_stat_statements, desde o último reset)
| role | chamadas (~) | total ms (~) | média ms | query |
|---|---|---|---|---|
| postgres | ~5.8k | ~173.5M | 30025.48 | `SELECT pg_sleep($1)` |
| authenticated | ~24.5k | ~61.4M | 2501.91 | `WITH pgrst_source AS ( SELECT "public"."companies"."id", "public"."companies"."nome_crm", "public"."companies"."nome_fantasia", "public"."companies"."razao_social", "public"."companies"."cnpj", "public"."companies"."cnpj` |
| authenticated | ~26.5k | ~54.9M | 2070.63 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM "public"."get_overdue_tasks"() pgrst_call) SELECT $3::bigint AS total_result_set, pg_catalog.count(_postgrest_t) AS page_total, coalesce(json_agg(_postgrest_t), $4) AS bod` |
| service_role | ~22.3k | ~29.9M | 1340.09 | `WITH pgrst_source AS ( SELECT "public"."companies"."id", "public"."companies"."nome_crm", "public"."companies"."razao_social", "public"."companies"."nome_fantasia", "public"."companies"."cnpj", "public"."companies"."webs` |
| postgres | ~2.6k | ~28.7M | 11121.05 | `SELECT pg_advisory_xact_lock(hashtext($1))` |
| service_role | ~16.6k | ~13.6M | 819.81 | `WITH pgrst_source AS ( SELECT "public"."contacts"."id", "public"."contacts"."company_id", "public"."contacts"."first_name", "public"."contacts"."last_name", "public"."contacts"."full_name", "public"."contacts"."cargo", "` |
| service_role | ~33.5k | ~8.7M | 260.05 | `WITH pgrst_source AS ( SELECT "public"."interactions"."contact_id", "public"."interactions"."created_at", "public"."interactions"."user_id" FROM "public"."interactions" WHERE "public"."interactions"."user_id" = ANY ($1) ` |
| service_role | ~58.2k | ~7.3M | 125.26 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_bucket", "p_window_seconds", "p_max" FROM json_to_record(pgrst_payload.json_data) AS _("p_bucket" text, "p_windo` |
| authenticated | ~2.9k | ~6.8M | 2361.34 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_limit" FROM json_to_record(pgrst_payload.json_data) AS _("p_limit" integer) LIMIT $4) pgrst_body , LATERAL "publ` |
| service_role | ~2.2k | ~5.8M | 2600.41 | `WITH pgrst_source AS (SELECT pgrst_call.pgrst_scalar FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_messages" FROM json_to_record(pgrst_payload.json_data) AS _("p_messages" jsonb) LIMIT $4) pgrst_body , ` |
| authenticated | ~3k | ~4.6M | 1521.72 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_days_ahead" FROM json_to_record(pgrst_payload.json_data) AS _("p_days_ahead" integer) LIMIT $4) pgrst_body , LAT` |
| postgres | ~440 | ~2.8M | 6337.91 | `SELECT pg_advisory_lock(hashtext($1))` |
| service_role | ~13.7k | ~2.8M | 202.75 | `WITH pgrst_source AS ( SELECT "public"."contacts"."id", "public"."contacts"."first_name", "public"."contacts"."last_name", "public"."contacts"."full_name", "public"."contacts"."relationship_score", "public"."contacts"."s` |
| service_role | ~4.4k | ~2.6M | 591.85 | `WITH pgrst_source AS ( SELECT "public"."health_alerts"."contact_id", "public"."health_alerts"."user_id", "public"."health_alerts"."alert_type" FROM "public"."health_alerts" WHERE ( "public"."health_alerts"."dismissed" = ` |
| postgres | ~42.7k | ~2.6M | 59.96 | `SELECT net.http_post( url := $1, headers := jsonb_build_object( $2, $3, $4, coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = $5), $6) ), body := $7::jsonb, timeout_milliseconds := $8 )` |


## Conexões
| usuário | estado | n |
|---|---|---|
| authenticator | idle | 21 |
| pgbouncer | idle | 1 |
| postgres | active | 1 |
| postgres |  | 1 |
| supabase_admin | idle | 2 |
| supabase_admin |  | 1 |
