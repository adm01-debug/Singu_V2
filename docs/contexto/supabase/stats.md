# Métricas (voláteis — mudam sem alteração de schema)

Valores aproximados de propósito, para não gerar commits a cada coleta. Fora de `snapshot.json`; o bruto está em `stats.json`.

## Banco

| métrica | valor |
|---|---|
| tamanho | 4.5 GB |
| schema public | 4.4 GB |
| schema zapp_history | 13.4 MB |
| schema _dormant | 3.6 MB |
| schema ops_backup | 344.0 KB |
| schema singu_migration | 96.0 KB |
| schema reporting | 80.0 KB |


## Tabelas (ordenadas por tamanho)

| tabela | linhas (~) | total | heap | índices | linhas mortas (~) | seq scans (~) | idx scans (~) | último autovacuum |
|---|---|---|---|---|---|---|---|---|
| public.audit_log | ~602k | 2.5 GB | 957.5 MB | 67.4 MB | ~25k | ~550 | ~4.3k | 2026-12-15 |
| public.companies | ~61.7k | 895.4 MB | 117.4 MB | 777.9 MB | ~9.3k | ~35.1k | ~55M | 2026-12-12 |
| public.health_alerts | ~173.2k | 164.5 MB | 137.3 MB | 27.1 MB | 0 | ~2.1k | ~38.6k |  |
| public.interactions | ~66.7k | 131.8 MB | 74.5 MB | 27.4 MB | ~2.5k | ~38k | ~1.6M | 2026-12-10 |
| public.contacts | ~25.1k | 92.9 MB | 62.6 MB | 30.2 MB | ~100 | ~30k | ~7.7M | 2026-12-16 |
| public.company_cnaes | ~300.2k | 85.7 MB | 31.2 MB | 54.5 MB | 0 | ~30 | ~15.1k |  |
| public.interactions_audit | ~27.1k | 66.6 MB | 40.5 MB | 1.4 MB | ~2.5k | ~23.4k | ~90 | 2026-12-10 |
| public.company_addresses | ~96.7k | 56.1 MB | 27.0 MB | 29.0 MB | ~50 | ~50 | ~864.1k | 2026-12-16 |
| public.whatsapp_messages | ~76k | 54.6 MB | 24.1 MB | 30.4 MB | ~130 | ~40 | ~103.8k | 2026-12-14 |
| public.customers | ~48.5k | 39.1 MB | 24.9 MB | 14.1 MB | ~360 | ~1.9k | ~785.7k | 2026-12-15 |
| public.company_phones | ~94.4k | 36.3 MB | 14.5 MB | 21.7 MB | ~90 | ~430 | ~38k | 2026-12-16 |
| public.company_emails | ~59.5k | 32.4 MB | 9.5 MB | 22.9 MB | ~620 | ~50 | ~38.8k | 2026-12-15 |
| public.company_social_media | ~99.1k | 32.3 MB | 18.0 MB | 14.3 MB | 0 | ~40 | ~2.2k |  |
| public.leads | ~20k | 22.2 MB | 19.2 MB | 2.9 MB | ~4k | ~8.6k | ~28.9k | 2026-12-09 |
| public.error_logs | ~23.3k | 19.6 MB | 18.4 MB | 1.1 MB | ~270 | ~40 | 1 |  |
| public.customer_rotation_state | ~48.6k | 17.5 MB | 11.1 MB | 6.4 MB | ~60 | ~4.7k | ~780.2k | 2026-12-16 |
| public.company_rfm_scores | ~48.6k | 14.0 MB | 7.8 MB | 6.1 MB | ~10 | ~300 | ~2.9k |  |
| public.activities | ~8k | 9.6 MB | 8.4 MB | 1.2 MB | ~310 | ~4.9k | ~21.3k | 2026-12-15 |
| public.crm_relationship_audit_logs | ~36.9k | 9.6 MB | 7.2 MB | 2.3 MB | ~4.6k | ~4.8k | 1 | 2026-12-13 |
| public.contact_cadence_audit | ~9.8k | 9.2 MB | 8.8 MB | 456.0 KB | ~60 | ~4.3k | ~90 | 2026-12-16 |
| public.contact_phones | ~21.4k | 8.5 MB | 3.7 MB | 4.7 MB | ~2.7k | ~4.6k | ~170.3k | 2026-12-09 |
| public.phone_validations | ~12.4k | 7.2 MB | 4.7 MB | 2.4 MB | 0 | ~60 | ~3.5k | 2026-12-16 |
| public.products | ~8k | 7.1 MB | 6.6 MB | 520.0 KB | 0 | ~30 | 3 |  |
| public.validation_queue | ~19.7k | 5.7 MB | 3.0 MB | 2.6 MB | 0 | ~3.5k | ~70.3k | 2026-12-16 |
| public.ai_gateway_metrics_2026_12 | ~12.5k | 5.3 MB | 3.5 MB | 1.8 MB | 0 | ~210 | ~10.2k | 2026-12-14 |
| public.behavioral_profile_regen_queue | ~3.6k | 4.2 MB | 1.9 MB | 2.4 MB | ~480 | ~9.8k | ~248.3k | 2026-12-16 |
| zapp_history.conversation_daily_summaries | 0 | 3.3 MB | 8.0 KB | 3.2 MB | 0 | ~30 | ~12.1k |  |
| zapp_history.message_audio | 0 | 3.2 MB | 8.0 KB | 3.2 MB | 0 | ~30 | 0 |  |
| zapp_history.message_embeddings | 0 | 3.2 MB | 0 B | 3.2 MB | 0 | ~30 | 0 |  |
| public.social_insights | ~3.5k | 2.7 MB | 1.8 MB | 816.0 KB | 4 | ~30 | ~5.1k | 2026-12-13 |
| public.activity_feed | ~12k | 2.6 MB | 1.8 MB | 744.0 KB | ~1k | ~4.6k | ~1.8k | 2026-12-15 |
| public.contact_emails | ~5k | 2.3 MB | 976.0 KB | 1.3 MB | ~960 | ~850 | ~45.9k | 2026-12-15 |
| public.psychographic_audit_log | ~5.1k | 2.2 MB | 2.0 MB | 240.0 KB | 2 | ~2.2k | 1 | 2026-12-14 |
| public.contact_cadence | ~2.3k | 1.9 MB | 1.3 MB | 632.0 KB | ~320 | ~660 | ~15.8k | 2026-12-15 |
| public.social_behavior_analysis | ~5k | 1.9 MB | 1.3 MB | 576.0 KB | 6 | ~40 | ~5.3k | 2026-12-14 |
| public.staging_portal_sicoob | ~4.4k | 1.5 MB | 1.1 MB | 296.0 KB | 0 | ~1.5k | 2 |  |
| public.email_verifications | ~2k | 1.3 MB | 800.0 KB | 512.0 KB | ~170 | ~280 | ~4.6k | 2026-12-10 |
| zapp_history.messages | 0 | 1.2 MB | 0 B | 1.1 MB | 0 | ~40 | 0 |  |
| public.people_intelligence_events | ~3k | 1.2 MB | 768.0 KB | 432.0 KB | ~410 | ~160 | ~2.1k | 2026-12-09 |
| public.suppliers | ~1.9k | 1.1 MB | 464.0 KB | 536.0 KB | ~120 | ~320 | ~1.1M | 2026-12-16 |
| public.cidades | ~5.6k | 1.1 MB | 720.0 KB | 344.0 KB | 0 | ~30 | ~55.9k |  |
| public.social_sync_queue | ~5.3k | 1.1 MB | 704.0 KB | 352.0 KB | ~810 | ~2.2k | ~11.7k | 2026-12-16 |
| public.crm_alerts | ~2.9k | 832.0 KB | 640.0 KB | 152.0 KB | 0 | ~4.3k | 1 | 2026-12-11 |
| public.sync_log | ~1.5k | 688.0 KB | 360.0 KB | 232.0 KB | 0 | ~30 | 1 |  |
| public.customer_events | ~40 | 608.0 KB | 24.0 KB | 544.0 KB | ~40 | ~40 | ~3.3k | 2026-12-16 |
| zapp_history.phone_to_contact | ~3k | 584.0 KB | 280.0 KB | 264.0 KB | 0 | ~30 | 0 |  |
| public.contact_social_media | ~1k | 560.0 KB | 312.0 KB | 208.0 KB | ~90 | ~30 | ~5.6k | 2026-12-15 |
| public.company_stakeholder_map | ~950 | 488.0 KB | 216.0 KB | 240.0 KB | 0 | ~1k | ~10.6k |  |
| public.customer_purchases | 0 | 360.0 KB | 8.0 KB | 328.0 KB | 0 | ~267.8k | 0 |  |
| public.system_health_snapshots | ~800 | 360.0 KB | 208.0 KB | 112.0 KB | ~180 | ~30 | ~930 | 2026-12-15 |
| ops_backup.acl_snapshot | ~1.9k | 344.0 KB | 304.0 KB | 0 B | 0 | ~30 |  |  |
| public.grupos_economicos | ~1.3k | 336.0 KB | 136.0 KB | 160.0 KB | 0 | ~50 | ~800 |  |
| public.cnaes | ~1.3k | 280.0 KB | 184.0 KB | 56.0 KB | 0 | ~30 | ~26k |  |
| public.sales_playbooks | ~90 | 256.0 KB | 184.0 KB | 32.0 KB | 0 | ~6.9k | 1 | 2026-12-16 |
| public.carriers | ~390 | 224.0 KB | 48.0 KB | 136.0 KB | ~90 | ~310 | ~52.1k | 2026-12-14 |
| public.battle_cards | ~50 | 208.0 KB | 152.0 KB | 16.0 KB | 0 | ~30 | 2 | 2026-12-16 |
| public.rpc_plan_snapshots | 8 | 200.0 KB | 80.0 KB | 48.0 KB | 0 | ~260 | ~6.2k | 2026-12-16 |
| public.alerts | ~90 | 184.0 KB | 32.0 KB | 112.0 KB | 0 | ~60k | ~3.6k | 2026-12-13 |
| public.lead_score_recompute_queue | 0 | 176.0 KB | 8.0 KB | 144.0 KB | ~40 | ~5.6k | ~710 | 2026-12-16 |
| public.deals | 3 | 160.0 KB | 8.0 KB | 112.0 KB | 0 | ~1.8M | 0 | 2026-12-16 |
| public.disc_profile_config | 4 | 160.0 KB | 48.0 KB | 32.0 KB | 0 | ~280 | ~30 |  |
| public.system_alerts | ~70 | 152.0 KB | 24.0 KB | 88.0 KB | ~20 | ~3.2k | ~3.9k | 2026-12-16 |
| public.lead_score_history | 1 | 144.0 KB | 8.0 KB | 96.0 KB | ~30 | ~7.2k | 0 | 2026-12-16 |
| public.offer_suggestions | ~140 | 144.0 KB | 40.0 KB | 64.0 KB | 0 | ~30 | ~2.1k |  |
| public.profiles | ~20 | 144.0 KB | 56.0 KB | 48.0 KB | ~30 | ~900 | ~30.4k | 2026-12-16 |
| public.rfm_analysis | 0 | 144.0 KB | 8.0 KB | 112.0 KB | ~40 | ~6.7k | ~870 | 2026-12-16 |
| public.tasks | 0 | 144.0 KB | 8.0 KB | 128.0 KB | 0 | ~40 | ~6.7k |  |
| zapp_history.conversations | 0 | 136.0 KB | 0 B | 112.0 KB | 0 | ~40 | 0 |  |
| zapp_history.product_dictionary | ~100 | 136.0 KB | 24.0 KB | 80.0 KB | 0 | ~30 | 0 |  |
| public.customer_ownership_history | ~10 | 128.0 KB | 8.0 KB | 80.0 KB | ~20 | ~2.6k | 1 | 2026-12-16 |
| public.hidden_objections | ~50 | 128.0 KB | 16.0 KB | 80.0 KB | 1 | ~80 | ~16.4k |  |
| public.vak_analysis_history | 0 | 128.0 KB | 8.0 KB | 96.0 KB | ~40 | ~14.8k | 0 | 2026-12-15 |
| public.automation_rules | ~60 | 120.0 KB | 48.0 KB | 32.0 KB | ~20 | ~2.3k | ~37.4k | 2026-12-16 |
| public.email_logs | ~180 | 120.0 KB | 40.0 KB | 48.0 KB | 0 | ~90 | ~8.5k |  |
| public.automation_logs | ~50 | 112.0 KB | 16.0 KB | 64.0 KB | 1 | ~4.4k | ~13.7k |  |
| public.churn_predictions | 6 | 112.0 KB | 16.0 KB | 64.0 KB | 0 | ~6.5k | ~60 |  |
| public.commissions | 0 | 112.0 KB | 8.0 KB | 80.0 KB | 8 | ~40 | 1 | 2026-12-16 |
| public.connector_log | 0 | 112.0 KB | 24.0 KB | 48.0 KB | 0 | ~30 | 4 |  |
| public.contact_addresses | ~20 | 112.0 KB | 8.0 KB | 64.0 KB | ~20 | ~2.7k | ~3k | 2026-12-16 |
| public.cs_accounts | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~30 | ~7.2k | 0 | 2026-12-16 |
| public.disc_analysis_history | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~20 | ~17.4k | ~80 | 2026-12-16 |
| public.entity_change_logs | 0 | 112.0 KB | 8.0 KB | 64.0 KB | ~20 | ~5.7k | ~1.3k | 2026-12-15 |
| public.nurturing_executions | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~10 | ~2.9k | ~440 | 2026-12-16 |
| public.proposals | 1 | 112.0 KB | 8.0 KB | 96.0 KB | 0 | ~4.6k | 0 |  |
| public.sales_activities | 5 | 112.0 KB | 8.0 KB | 64.0 KB | 0 | ~1.2k | ~740 | 2026-12-16 |
| public.sequence_send_log | 0 | 112.0 KB | 8.0 KB | 80.0 KB | 8 | ~6.4k | 0 | 2026-12-16 |
| public.supplier_evaluations | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~20 | ~1.1k | ~60 | 2026-12-16 |
| public.workspace_accounts | ~30 | 112.0 KB | 32.0 KB | 48.0 KB | 0 | ~3.1k | 1 |  |
| zapp_history.message_links | 2 | 112.0 KB | 8.0 KB | 96.0 KB | 0 | ~30 | 0 |  |
| zapp_history.message_media | 0 | 112.0 KB | 8.0 KB | 96.0 KB | 0 | ~30 | 0 |  |
| public.role_permissions | ~60 | 104.0 KB | 16.0 KB | 48.0 KB | 0 | ~350 | ~530 |  |
| public.sequence_steps | 0 | 104.0 KB | 0 B | 80.0 KB | 0 | ~10.2k | ~7.2k | 2026-12-16 |
| public.user_known_devices | ~10 | 104.0 KB | 32.0 KB | 32.0 KB | 4 | ~30 | ~13.6k | 2026-12-15 |
| public.carrier_pracas | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~50 | ~390 | ~5.4k | 2026-12-16 |
| public.company_regime_tributario | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~50 | ~2.2k | ~2k | 2026-12-16 |
| public.contact_behavior | 0 | 96.0 KB | 8.0 KB | 64.0 KB | 8 | ~4.6k | ~1.4k | 2026-12-16 |
| public.contact_relatives | 6 | 96.0 KB | 8.0 KB | 48.0 KB | ~20 | ~4.5k | ~1.3k | 2026-12-16 |
| public.cooperativa_indicadores_ifdata | 0 | 96.0 KB | 8.0 KB | 48.0 KB | ~40 | ~3k | 3 | 2026-12-15 |
| public.custom_field_values | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~50 | ~6.7k | 0 | 2026-12-16 |
| public.custom_fields | 9 | 96.0 KB | 8.0 KB | 48.0 KB | ~40 | ~3.1k | 0 | 2026-12-15 |
| public.customer_health_scores | 1 | 96.0 KB | 8.0 KB | 80.0 KB | 0 | ~8.9k | ~300 |  |
| public.customer_sdr_history | 5 | 96.0 KB | 8.0 KB | 80.0 KB | 0 | ~2.2k | 0 |  |
| public.favorites | 1 | 96.0 KB | 8.0 KB | 48.0 KB | ~50 | ~22.5k | 0 | 2026-12-16 |
| public.metaprogram_analysis | 0 | 96.0 KB | 8.0 KB | 64.0 KB | 6 | ~14.8k | 0 | 2026-12-16 |
| public.mql_classifications | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~10 | ~2.8k | ~720 | 2026-12-16 |
| public.pix_accounts | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~10.8k | 0 | 2026-12-16 |
| public.rfm_history | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~20 | ~2.1k | ~700 | 2026-12-16 |
| public.sales | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~30 | ~2k | ~2k | 2026-12-16 |
| public.sales_opportunities | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~30 | ~2.1k | ~850 | 2026-12-16 |
| public.salespeople | ~10 | 96.0 KB | 8.0 KB | 48.0 KB | ~20 | ~18.3k | ~30 | 2026-12-16 |
| public.social_profiles | 0 | 96.0 KB | 8.0 KB | 80.0 KB | 0 | ~40 | ~2.1k |  |
| public.supplier_scores | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~1.6k | ~970 | 2026-12-16 |
| public.xp_history | 2 | 96.0 KB | 8.0 KB | 48.0 KB | ~30 | ~1.5k | ~30 | 2026-12-16 |
| public.config_regras_negocio | ~40 | 88.0 KB | 16.0 KB | 32.0 KB | ~40 | ~98.5k | ~306.7k | 2026-12-16 |
| public.contact_relatives_audit | ~10 | 88.0 KB | 32.0 KB | 16.0 KB | ~10 | ~4.3k | 2 | 2026-12-16 |
| public.daily_challenges | ~260 | 88.0 KB | 40.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.data_retention_policies | ~30 | 88.0 KB | 16.0 KB | 32.0 KB | 5 | ~640 | ~210 | 2026-12-15 |
| public.lead_sources | ~10 | 88.0 KB | 16.0 KB | 32.0 KB | 0 | ~20k | ~80 |  |
| public.sales_tasks | 0 | 88.0 KB | 0 B | 64.0 KB | 0 | ~40 | 0 |  |
| public.sequence_enrollments | 0 | 88.0 KB | 0 B | 64.0 KB | 0 | ~31.5k | ~25.6k | 2026-12-16 |
| public.sequence_events | 0 | 88.0 KB | 0 B | 64.0 KB | 0 | ~7.5k | ~2.9k | 2026-12-16 |
| public.supplier_homologations | 0 | 88.0 KB | 8.0 KB | 72.0 KB | 0 | ~30 | ~3.9k |  |
| public.trigger_bundles | 6 | 88.0 KB | 8.0 KB | 72.0 KB | 0 | ~30 | 0 |  |
| _dormant.alertas_inativacao | 0 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~40 | 0 |  |
| public.achievements | ~60 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~260 | ~150 |  |
| public.carrier_evaluations | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~40 | 2 |  |
| public.carrier_homologations | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~30 | ~780 |  |
| public.carrier_scores | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~40 | 2 |  |
| public.contact_analytical_profile_versions | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~5.8k | ~700 | 2026-12-16 |
| public.contact_analytical_profiles | 1 | 80.0 KB | 8.0 KB | 32.0 KB | ~30 | ~10.3k | ~2.8k | 2026-12-16 |
| public.contact_education | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~3.2k | ~2k | 2026-12-15 |
| public.contact_professional_history | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~3.5k | ~1.6k | 2026-12-15 |
| public.conversation_topics_catalog | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~30 | ~3.2k | 2026-12-16 |
| public.csat_surveys | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~30 | ~32.9k | 0 | 2026-12-16 |
| public.deal_velocity_analysis | 1 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~6.4k | 0 |  |
| public.forecast_periods | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~10 | ~580 | ~270 | 2026-12-16 |
| public.health_alert_settings | ~20 | 80.0 KB | 8.0 KB | 32.0 KB | ~30 | ~730 | ~13.8k | 2026-12-16 |
| public.insights | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 1 | ~180 | ~21.8k |  |
| public.lead_score_threshold_automations | 0 | 80.0 KB | 8.0 KB | 32.0 KB | ~30 | ~1.5k | 0 | 2026-12-15 |
| public.lead_scores | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~30 | ~6.9k | ~1.2k | 2026-12-16 |
| public.notifications | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~4k | ~340 | 2026-12-15 |
| public.outbox | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~50 | ~9.4k | ~1.3k | 2026-12-16 |
| public.purchase_history | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~1.5k | ~2.8k |  |
| public.rate_limit_windows | 0 | 80.0 KB | 8.0 KB | 32.0 KB | ~40 | ~2.6k | ~1.9k | 2026-12-16 |
| public.relationship_score_history | 7 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~52.4k | 0 |  |
| public.reminders | 3 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~19.8k | 0 |  |
| public.rpc_perf_samples | ~10 | 80.0 KB | 8.0 KB | 32.0 KB | ~10 | ~3.2k | ~10 | 2026-12-16 |
| public.salesperson_preferences | ~10 | 80.0 KB | 8.0 KB | 32.0 KB | ~20 | ~180 | ~3.3k | 2026-12-16 |
| public.scheduled_visits | 3 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~2.2k | 0 |  |
| public.sdr_alert_history | ~90 | 80.0 KB | 32.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.sdr_closer_assignments | 4 | 80.0 KB | 8.0 KB | 64.0 KB | 0 | ~40 | 0 |  |
| public.sequence_email_reservations | 0 | 80.0 KB | 8.0 KB | 48.0 KB | 4 | ~10.4k | ~2.1k | 2026-12-16 |
| public.supplier_score_history | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~190 | ~10 | 2026-12-16 |
| public.trigger_types | ~20 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~40 | ~130 |  |
| public.uapi_sessions | ~20 | 80.0 KB | 16.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.activity_goals | ~10 | 72.0 KB | 8.0 KB | 32.0 KB | ~30 | ~180 | ~3.6k | 2026-12-16 |
| public.compatibility_settings | ~20 | 72.0 KB | 8.0 KB | 32.0 KB | ~30 | ~600 | ~13.8k | 2026-12-16 |
| public.disc_analysis_history_audit | 0 | 72.0 KB | 24.0 KB | 16.0 KB | ~20 | ~4.3k | 0 | 2026-12-16 |
| public.disc_approach_recommendations | ~10 | 72.0 KB | 24.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.feature_flags | 0 | 72.0 KB | 24.0 KB | 16.0 KB | 0 | ~380 | ~50 |  |
| public.rfm_metrics | 0 | 72.0 KB | 0 B | 48.0 KB | 0 | ~30 | ~720 | 2026-12-16 |
| public.salesperson_xp | ~10 | 72.0 KB | 8.0 KB | 32.0 KB | ~10 | ~180 | ~4.6k | 2026-12-16 |
| public.user_roles | ~10 | 72.0 KB | 8.0 KB | 32.0 KB | ~20 | ~43.8k | ~11.7M | 2026-12-16 |
| zapp_history.async_request_log | 0 | 72.0 KB | 0 B | 48.0 KB | 0 | ~30 | 0 |  |
| public.ai_gateway_metrics_2026_11 | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~40 | ~2.6k |  |
| public.ai_recommendation_audit_logs_v2 | ~60 | 64.0 KB | 16.0 KB | 16.0 KB | 0 | ~4.3k | 0 |  |
| public.behavioral_insight_feedback | 0 | 64.0 KB | 8.0 KB | 32.0 KB | 9 | ~20.1k | ~20 | 2026-12-16 |
| public.contact_sensitive_personal_data | ~20 | 64.0 KB | 8.0 KB | 16.0 KB | ~10 | ~3.2k | ~3.3k | 2026-12-16 |
| public.coop_sistemas | 8 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~30 | 0 |  |
| public.custom_reports | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~20 | ~2k | 0 | 2026-12-16 |
| public.data_quality_audits | 0 | 64.0 KB | 16.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.deal_stage_history | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~50 | ~190 | 0 | 2026-12-15 |
| public.documents | 1 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~6.5k | 0 |  |
| public.evento_destinos | 1 | 64.0 KB | 8.0 KB | 16.0 KB | ~20 | ~23.9k | ~490 | 2026-12-16 |
| public.external_data_audit_log | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~30 | 0 |  |
| public.landing_pages | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~550 | ~1.4k |  |
| public.lead_score_rules | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~20 | ~40 | ~20 |  |
| public.meeting_summaries | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 1 | ~4.3k | ~2.1k |  |
| public.mql_criteria | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~10 | ~2.5k | ~40 | 2026-12-16 |
| public.notification_logs | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~2.2k | 2 |  |
| public.permissions | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~290 | ~2.1k |  |
| public.pipeline_stages | 8 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~20.1k | ~60 |  |
| public.query_telemetry | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~20 | ~110 | 0 | 2026-12-16 |
| public.quick_notes | 1 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~2.2k | 0 |  |
| public.rfm_segment_config | ~10 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~30 | ~80 |  |
| public.rodizio_distribuicao_staging | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~20 | ~3.7k | ~970 | 2026-12-16 |
| public.sales_team_members | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~300 | 0 |  |
| public.seller_daily_metrics | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~30 | 0 |  |
| public.user_goals | 6 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~140 | 0 |  |
| public.whatsapp_instances | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~40 | 0 |  |
| public.win_loss_reasons | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~20 | ~40 | ~20 |  |
| singu_migration._checklist | ~50 | 64.0 KB | 16.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.abm_accounts | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~40 | ~120 |  |
| public.cadence_enrollments | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~40 | ~24.4k |  |
| public.campaign_members | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~30 | ~8.5k |  |
| public.carrier_score_history | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 0 | ~30 | 0 |  |
| public.carteira_protecoes | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~40 | ~4.1k |  |
| public.company_cadences | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~40 | ~2.2k |  |
| public.contact_automation_settings | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~6.2k | 0 | 2026-12-16 |
| public.deal_rooms | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~30 | ~3k |  |
| public.entity_relationships | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~290 | 0 |  |
| public.evento_publicacao_falha | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~20 | 0 | 2026-12-16 |
| public.handoff_requests | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~4.3k | ~2.1k |  |
| public.lead_assignments | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~1.5k | ~5k |  |
| public.lead_routing_rules | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 0 | ~40 | 0 |  |
| public.nurturing_workflows | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~98.7k | 0 | 2026-12-16 |
| public.pix_accounts_historico | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~1.4k | ~970 | 2026-12-16 |
| public.push_subscriptions | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 0 | ~30 | 0 |  |
| public.score_history | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~30 | ~2.1k |  |
| public.search_products_cache | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~30 | 0 |  |
| public.sequences | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~60.7k | ~2.8k | 2026-12-16 |
| public.territories | 0 | 56.0 KB | 0 B | 32.0 KB | 0 | ~310 | ~1.3k | 2026-12-16 |
| _dormant.disc_compatibility | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| _dormant.inactivity_alerts | 0 | 48.0 KB | 8.0 KB | 16.0 KB | ~20 | ~30 | ~2.4k | 2026-12-16 |
| public.alert_rules | 6 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | 0 |  |
| public.automations | 3 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | 0 |  |
| public.badges | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.calendar_events | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~6.4k |  |
| public.carrier_qualification_config | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | 0 |  |
| public.churn_risk_factors | 4 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.closing_score_config | 5 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.cognitive_bias_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~16.3k |  |
| public.competitive_losses | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~30 | ~2.9k |  |
| public.contact_decision_making | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | ~5.7k |  |
| public.contact_influence | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~5.7k |  |
| public.contact_metaprograms | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~5.7k |  |
| public.contact_next_actions | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~4.3k |  |
| public.contact_personality | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~5.7k |  |
| public.contact_rapport_strategy | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~4.3k |  |
| public.disc_templates | 5 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~40 |  |
| public.document_signatures | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~4.3k | ~2.4k |  |
| public.emotional_states_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~16.3k |  |
| public.eq_analysis_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~16.3k |  |
| public.form_submissions | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~30 | ~4.3k |  |
| public.geo_allowed_countries | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.inactivity_alerts | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~30 | ~8.5k |  |
| public.interaction_templates | 4 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | ~30 |  |
| public.knowledge_base_articles | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.lead_score_threshold_log | 0 | 48.0 KB | 8.0 KB | 16.0 KB | 6 | ~4.7k | 0 | 2026-12-16 |
| public.lead_score_thresholds | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 4 | ~40 | 5 |  |
| public.loss_reasons | 8 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | ~60 |  |
| public.meetings | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~30 | ~6.4k |  |
| public.migration_password_reset_log | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | 0 |  |
| public.model_pricing_v2 | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.outbox_entregas | 0 | 48.0 KB | 0 B | 24.0 KB | 0 | ~3.9k | ~410 | 2026-12-16 |
| public.portfolio_settings | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.rodizio_execucoes | 0 | 48.0 KB | 8.0 KB | 16.0 KB | 0 | ~290 | 0 |  |
| public.sales_goals | 1 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | 0 |  |
| public.sales_scripts | 3 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~20 |  |
| public.script_sections | 1 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 7 |  |
| public.sleight_of_mouth_examples | 2 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.sleight_of_mouth_patterns | ~10 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~70 |  |
| public.smart_segments | 4 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.sms_campaign_recipients | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~2.1k |  |
| public.sms_templates | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.social_life_events | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~2.1k |  |
| public.supplier_qualification_config | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~550 | ~520 |  |
| public.trigger_ab_tests | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~30 | ~2.1k |  |
| public.trigger_channel_effectiveness | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~30 | ~2.1k |  |
| public.user_ui_preferences | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~3k |  |
| public.validacoes_ic | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | ~2.2k |  |
| public.win_loss_records | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~40 | 0 |  |
| zapp_history.edge_function_templates | 0 | 48.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| zapp_history.location_dictionary | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| zapp_history.whatsapp_connections | 1 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | 0 |  |
| public.ai_chat_threads | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 0 | ~40 | 0 |  |
| public.campaign_recipients | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~40 | ~4.3k |  |
| public.carteira_alertas | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~40 | ~1.4k |  |
| public.churn_risk_scores | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~1.5k | ~11.9k |  |
| public.conversational_search_cache | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | 0 |  |
| public.customer_surveys | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | ~8.5k |  |
| public.deal_competitors | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | 0 |  |
| public.disc_communication_logs | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~40 | ~16.3k |  |
| public.economic_group_members | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | ~2.2k |  |
| public.email_campaigns | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 0 | ~40 | 0 |  |
| public.email_finder_results | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | ~4.3k |  |
| public.email_thread_summaries | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | 0 |  |
| public.estados | ~30 | 40.0 KB | 8.0 KB | 32.0 KB | 0 | ~40 | ~240 |  |
| public.favorite_templates | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | 7 |  |
| public.forms | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~530 | ~740 |  |
| public.landing_page_submissions | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~40 | ~4.3k |  |
| public.lead_magnets | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~290 | ~510 |  |
| public.life_events | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~190 | ~4.3k |  |
| public.nps_surveys | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | ~5.7k |  |
| public.playbook_usage_log | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~1.4k | ~710 |  |
| public.semantic_search_cache | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | 0 |  |
| public.smart_notifications | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~2.9k | ~27.4k |  |
| public.social_scraping_schedule | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | ~2.1k |  |
| public.stakeholder_alerts | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~1.5k | ~2.8k |  |
| public.support_tickets | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.tags | ~10 | 40.0 KB | 8.0 KB | 32.0 KB | 0 | ~30 | ~70 |  |
| public.trigger_intensity_history | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~12.1k | ~2.1k |  |
| public.trigger_usage_history | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~30 | ~2.1k |  |
| _dormant.client_values | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| _dormant.rfm_analysis | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| _dormant.trigger_channel_effectiveness | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.abm_buying_committee | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | 0 |  |
| public.ai_gateway_metrics_2026_09 | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~2.6k |  |
| public.ai_gateway_metrics_2026_10 | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~2.6k |  |
| public.ai_gateway_metrics_2027_01 | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~7.1k |  |
| public.automation_executions | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~6.4k | 2 |  |
| public.campaigns | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.carteira_pesquisas_existencia | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | 0 |  |
| public.category_metrics | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~190 | 1 |  |
| public.client_values | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~4.3k |  |
| public.closing_moment_analysis | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~4.3k | 0 |  |
| public.commission_rules | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.communication_preferences | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~4.3k |  |
| public.compatibility_alerts | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~4.3k |  |
| public.competitors | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.connection_anomalies | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.connection_configs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.contact_eq_scores | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~4.3k | 0 |  |
| public.contact_notes | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~4.3k |  |
| public.contact_objection_scripts | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~4.3k | 0 |  |
| public.contact_preferences | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~4.3k |  |
| public.conversation_analyses | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.crm_consent_audit_logs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~4.3k |  |
| public.crm_objection_intelligence | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~4.3k |  |
| public.cs_health_signals | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~540 |  |
| public.cs_nps_responses | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.deal_items | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.deal_room_documents | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.deal_room_milestones | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~2.5k | ~1.2k |  |
| public.deal_room_stakeholders | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.decision_criteria | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~4.3k |  |
| public.digest_history | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 1 | ~40 | 0 |  |
| public.disc_conversion_metrics | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.document_templates | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.document_views | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.duplicate_candidates | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | 0 |  |
| public.embedding_configs | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.emotional_anchors | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~4.3k |  |
| public.emotional_trend_snapshots | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~4.3k | 0 |  |
| public.eq_assessment_questions | ~10 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | ~80 |  |
| public.follow_up_approvals | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~4.3k | 0 |  |
| public.forecast_snapshots | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.incoming_webhook_dlq | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~5.6k |  |
| public.lead_magnet_downloads | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.lux_intelligence | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~6.4k |  |
| public.lux_webhook_config | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.nurturing_enrollments | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | ~2.2k |  |
| public.oauth_tokens | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.objection_example_feedback | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.pipelines | 1 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~20.1k | 7 |  |
| public.pre_contact_briefings | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~2.2k | 0 |  |
| public.product_novelties | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~290 | 0 |  |
| public.revops_benchmarks | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.revops_snapshots | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.sales_forecasts | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | 0 |  |
| public.sla_rules | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.sla_violations | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.smart_reminders | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~16.4k | 0 |  |
| public.sms_campaigns | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | 0 |  |
| public.sms_opt_outs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~1.4k | ~710 |  |
| public.suggested_life_events | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~2.1k |  |
| public.territory_assignments | 0 | 32.0 KB | 0 B | 32.0 KB | 0 | ~90 | ~210 |  |
| public.ticket_comments | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~40 | 0 |  |
| public.user_badges | 0 | 32.0 KB | 0 B | 32.0 KB | 0 | ~40 | 0 |  |
| public.users | ~20 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~302.5k | ~180 |  |
| public.vak_keywords | ~40 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | ~250 |  |
| public.webauthn_credentials | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| public.weekly_challenges | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| public.whatsapp_ingestion_logs | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~2.2k | 1 |  |
| public.whatsapp_sync_cursor | 1 | 32.0 KB | 8.0 KB | 16.0 KB | ~10 | ~2.8k | ~880 |  |
| zapp_history.admin_grants | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| zapp_history.ai_cost_log | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| zapp_history.ai_training_dataset | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| zapp_history.disc_playbook | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 0 |  |
| zapp_history.runtime_config | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~30 | 1 |  |
| _dormant.blocked_ips | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.carrier_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.client_portfolio | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.cognitive_bias_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.collectible_badges | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.communication_cadence | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.communication_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_cadence | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_compatibility | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_metaprograms | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_relationships | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_rfm_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_time_analysis | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~30 | 0 |  |
| _dormant.custom_field_values | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.custom_fields | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.customer_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.daily_streak_achievements | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.dashboard_layouts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.deal_products_catalog | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.deals | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| _dormant.disc_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.disc_communication_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.disc_conversion_metrics | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.emotional_states_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.entity_versions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.eq_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.favorite_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.feed_reactions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.health_alert_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.hidden_objections | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.icp_data | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.influence_network | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.ip_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.lead_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.password_reset_requests | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.personalized_message_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.progressive_goals | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.prospect_cadences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.push_subscriptions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.quotes | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.rate_limit_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.rfm_metrics | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.sales_streaks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.saved_filters | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.score_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.social_behavior_analysis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.social_life_events | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.social_profiles | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.social_scraping_schedule | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.stakeholder_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.supplier_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.supplier_products | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.tournament_participants | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.trigger_ab_tests | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.trigger_intensity_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.user_companies_link | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.user_favorite_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.user_mfa_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.vak_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.webauthn_credentials | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.weekly_report_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.weekly_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.whatsapp_instances | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.whatsapp_messages | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.abm_account_plans | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.abm_campaigns | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~60 |  |
| public.access_security_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~35.7k |  |
| public.ai_chat_messages | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 0 |  |
| public.ai_tone_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~2.2k |  |
| public.attribution_models_cache | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.brain_dominance_analysis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~4.3k |  |
| public.call_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~20.5k | 0 |  |
| public.canned_responses | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.city_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.clients | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.cnpj_cache | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~200 |  |
| public.company_territories | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~3.1k |  |
| public.connection_quotas | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~30 | 7 |  |
| public.connection_test_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~270 |  |
| public.contact_business_context | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~4.3k |  |
| public.contact_family_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~280 | ~4.3k |  |
| public.contact_predictive_roadmap | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~4.3k |  |
| public.contact_report_overrides | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~4.3k |  |
| public.contact_time_analysis | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~30 | ~4.3k |  |
| public.contact_trigger_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~5.7k | 0 |  |
| public.crm_cadence_rules | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.dashboard_layouts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.deal_chat_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~190 | 0 |  |
| public.deal_forecasts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~7k | 0 |  |
| public.deal_outcomes | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~490 | 0 |  |
| public.deal_room_activities | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.deal_room_comments | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.device_login_notifications | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.economic_groups | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~2.2k |  |
| public.evento_inbox | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.forecast_categories_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.forecast_quota_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~270 |  |
| public.import_jobs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.incoming_webhook_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~50 | 5 |  |
| public.incoming_webhook_nonces | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.incoming_webhooks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.integration_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.integrations | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.intent_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~100 |  |
| public.intent_tracking_pixels | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| public.ip_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.lead_score_config | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.neuro_behavioral_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~2.1k |  |
| public.neuro_pnl_sessions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~2.9k | ~2.8k |  |
| public.notification_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.pipeline_stage_transitions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~290 | ~270 |  |
| public.proximo_passo_feedback | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.redistribution_log | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.report_executions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.revops_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~270 |  |
| public.sales_cadences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.scheduled_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.schema_drift_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| public.secret_rotation_log | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.sentiment_annotations | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | ~1.4k |  |
| public.social_consent_audit | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | ~2.1k |  |
| public.suggested_rapport_intel | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~280 | ~2.1k |  |
| public.user_contacts_link | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~7.3k | 0 |  |
| public.user_disc_profile | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.vak_profiles | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~2.9k | 0 |  |
| public.visit_checkins | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~2.9k | ~1.4k |  |
| public.webhook_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.webhooks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.weekly_report_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~200 | 0 |  |
| public.weekly_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| public.whatsapp_kpis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~40 | 0 |  |
| public.whatsapp_messages_index | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | 0 |  |
| public.win_loss_insights | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.access_denied_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.active_power_ups | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.active_sessions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.activity_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.alert_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.api_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.automation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.automation_rules | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.available_spins | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.battle_participants | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.bitrix24_sync_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.cadence_steps | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.cadence_tasks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.cadences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.challenge_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.chat_conversations | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.chat_messages | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.circuit_breaker_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.cognitive_biases | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.compatibility_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.compatibility_settings | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.competitive_chat_messages | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.competitive_seasons | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_availability | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_relatives | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.daily_challenge_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.daily_metrics | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.dashboard_widgets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.deal_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.deal_products | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.decision_criteria | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.demand_forecasts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.digital_signatures | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.disc_interaction_signals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.disc_questions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.document_signers | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.email_tracking_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.emotional_anchors | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.emotional_states | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.eq_pillar_details | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.feed_comments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.health_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.insights | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.inventory_levels | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.known_devices | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.kudos | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.lead_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.lead_routing_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.life_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.login_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.login_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.lux_intelligence | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.metaprogram_analysis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.metaprogram_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.mfa_verification_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.notes | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.notification_preferences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.notifications | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.objection_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.objections_library | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.offer_suggestions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.performance_bets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.playbook_items | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.playbook_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.playbooks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.price_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.price_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.prize_wheel_spins | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.products | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.purchase_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.quote_sync_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.rank_change_notifications | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.rate_limit_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.reauthentication_requests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.rfm_calculations | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.rfm_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.sales_battles | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.sales_goals | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.sales_territories | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.salesperson_badges | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.salesperson_leagues | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.script_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.security_alert_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.security_alert_settings | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.sms_verification_codes | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.social_mentions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.stock_movements | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.supplier_orders | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.supplier_risk_assessments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.tasks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.team_closers | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.teams | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.template_performance | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.territory_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.time_analysis | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.tournament_matches | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.tournaments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.trigger_suggestions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~12.1k | 0 |  |
| _dormant.trigger_usage_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.user_roles | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~30 | 0 |  |
| _dormant.vak_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.victory_feed | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.webauthn_challenges | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.weekly_matchups | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.whatsapp_kpis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.workflow_action_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.workflow_actions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.workflow_executions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.workflow_rules | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.workflow_triggers | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.workflows | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public._stg_pac_nums | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.abm_whitespace_opportunities | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.access_blocked_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| public.ai_gateway_budget | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.ai_recommendation_audit_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.ai_recommendation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.applied_objection_responses | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.asia_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.attribution_touchpoints | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.6k | 0 |  |
| public.coaching_scorecards | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.7k | 0 |  |
| public.contact_communication_style | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.contact_preferences_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.contact_time_analysis_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.contact_values | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.4k | 0 |  |
| public.crm_automation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.crm_automation_reprocess_queue | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.crm_metric_overrides | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.cron_secrets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.cs_qbrs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.cs_renewals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~300 | 0 |  |
| public.disc_assessments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.ficha360_conversation_summaries | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.follow_up_approvals_v2 | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~25.2k | 0 |  |
| public.guardrail_ml_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.intent_signals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~6.5k | 0 |  |
| public.interaction_summaries | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~6.4k | 0 |  |
| public.life_events_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.login_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.marketing_campaign_stats | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~6.4k | 0 |  |
| public.marketing_roi_data | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.mcp_tool_calls | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.message_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.nlp_extractions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.nlp_feedback | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~14.2k | 0 |  |
| public.notification_preferences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | ~25.9k |  |
| public.objections | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~14.2k | 0 |  |
| public.password_reset_requests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.ragas_scores | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~40 | 0 |  |
| public.rapport_score_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~2.2k | 0 |  |
| public.reframing_analysis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~2.2k | 0 |  |
| public.reframing_analysis_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~2.2k | 0 |  |
| public.rodizio_teto_historico | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | 3 | 0 |  |
| public.satisfaction_scores | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.3k | 0 |  |
| public.shared_interests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~2.2k | 0 |  |
| public.sm_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.system_config | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~290 | 8 |  |
| public.trigger_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| public.trigger_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~14.2k | 0 |  |
| public.whatsapp_transcriptions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.xbz_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| singu_migration._errors | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| singu_migration._source_schema | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.company_tags | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.contact_tags | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.interaction_participants | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.sla_configs | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| _dormant.supplier_order_items | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~30 | 0 |  |
| public.ai_gateway_metrics | 0 | 0 B | 0 B | 0 B | 0 | 0 | 0 |  |


## Índices nunca usados (candidatos a remoção; ignore PK/UNIQUE)

| índice | tabela | tamanho |
|---|---|---|
| idx_activities_created_at | public.activities | 264.0 KB |
| ai_gateway_metrics_2026_12_function_name_created_at_idx | public.ai_gateway_metrics_2026_12 | 696.0 KB |
| idx_bpr_queue_trigger_source | public.behavioral_profile_regen_queue | 648.0 KB |
| idx_bpr_queue_updated_at_desc | public.behavioral_profile_regen_queue | 592.0 KB |
| idx_cidades_uf | public.cidades | 80.0 KB |
| idx_companies_bitrix_requisite_id | public.companies | 1.6 MB |
| idx_companies_cnpj_base | public.companies | 41.0 MB |
| idx_companies_nome_crm_trgm | public.companies | 65.3 MB |
| idx_companies_razao_social_trgm | public.companies | 70.4 MB |
| idx_companies_search | public.companies | 57.9 MB |
| idx_company_addresses_cep | public.company_addresses | 2.2 MB |
| idx_company_addresses_cidade | public.company_addresses | 1.4 MB |
| idx_company_addresses_created_at | public.company_addresses | 2.2 MB |
| idx_company_addresses_primary | public.company_addresses | 4.5 MB |
| idx_company_addresses_tipo_logradouro | public.company_addresses | 1.4 MB |
| idx_company_cnaes_canonico | public.company_cnaes | 18.8 MB |
| idx_company_phones_whatsapp | public.company_phones | 368.0 KB |
| idx_company_rfm_scores_segment_id | public.company_rfm_scores | 344.0 KB |
| idx_company_rfm_segment | public.company_rfm_scores | 560.0 KB |
| idx_company_social_active | public.company_social_media | 3.9 MB |
| idx_company_social_plataforma | public.company_social_media | 696.0 KB |
| idx_contact_phones_whatsapp_key | public.contact_phones | 664.0 KB |
| idx_contacts_email_trgm | public.contacts | 6.0 MB |
| idx_contacts_first_name_trgm | public.contacts | 5.6 MB |
| idx_contacts_last_name_trgm | public.contacts | 3.5 MB |
| idx_events_customer | public.customer_events | 88.0 KB |
| idx_customer_purchases_customer_data | public.customer_purchases | 136.0 KB |
| idx_email_verif_email | public.email_verifications | 168.0 KB |
| idx_interactions_channel | public.interactions | 632.0 KB |
| idx_phone_val_e164 | public.phone_validations | 552.0 KB |
| social_insights_contact_id_idx | public.social_insights | 168.0 KB |
| social_insights_created_at_idx | public.social_insights | 160.0 KB |
| idx_staging_portal_chave | public.staging_portal_sicoob | 184.0 KB |
| idx_suppliers_homologado_score | public.suppliers | 136.0 KB |
| idx_sync_log_created | public.sync_log | 80.0 KB |
| idx_whatsapp_messages_msg_id | public.whatsapp_messages | 5.6 MB |
| idx_whatsapp_messages_remote_jid | public.whatsapp_messages | 880.0 KB |
| idx_whatsapp_messages_user_company_ts | public.whatsapp_messages | 5.9 MB |
| idx_cds_embedding | zapp_history.conversation_daily_summaries | 1.6 MB |
| idx_cds_embedding_1024 | zapp_history.conversation_daily_summaries | 1.6 MB |
| idx_ma_embedding | zapp_history.message_audio | 1.6 MB |
| idx_ma_embedding_1024 | zapp_history.message_audio | 1.6 MB |
| idx_me_vector | zapp_history.message_embeddings | 1.6 MB |
| idx_me_vector_1024 | zapp_history.message_embeddings | 1.6 MB |
| idx_messages_content_fts | zapp_history.messages | 72.0 KB |
| idx_ptc_contact | zapp_history.phone_to_contact | 104.0 KB |


## Storage

| bucket | objetos (~) | tamanho |
|---|---|---|
| logos | ~49.5k | 6.0 GB |


## Auth (agregados)

| métrica | valor |
|---|---|
| usuários (~) | ~20 |
| confirmados (~) | ~20 |
| criados últimos 30d (~) | 2 |

| provider | usuários (~) |
|---|---|
| email | ~20 |


## Consultas mais custosas (pg_stat_statements, desde o último reset)
| role | chamadas (~) | total ms (~) | média ms | query |
|---|---|---|---|---|
| postgres | ~3.3k | ~98M | 30022.78 | `SELECT pg_sleep($1)` |
| authenticated | ~16.8k | ~40.1M | 2388.18 | `WITH pgrst_source AS ( SELECT "public"."companies"."id", "public"."companies"."nome_crm", "public"."companies"."nome_fantasia", "public"."companies"."razao_social", "public"."companies"."cnpj", "public"."companies"."cnpj` |
| authenticated | ~17.5k | ~33.2M | 1893.47 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM "public"."get_overdue_tasks"() pgrst_call) SELECT $3::bigint AS total_result_set, pg_catalog.count(_postgrest_t) AS page_total, coalesce(json_agg(_postgrest_t), $4) AS bod` |
| postgres | ~2.6k | ~28.7M | 11121.05 | `SELECT pg_advisory_xact_lock(hashtext($1))` |
| service_role | ~5.3k | ~7.8M | 1484.92 | `WITH pgrst_source AS ( SELECT "public"."companies"."id", "public"."companies"."nome_crm", "public"."companies"."razao_social", "public"."companies"."nome_fantasia", "public"."companies"."cnpj", "public"."companies"."webs` |
| authenticated | ~1.8k | ~4M | 2224.53 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_limit" FROM json_to_record(pgrst_payload.json_data) AS _("p_limit" integer) LIMIT $4) pgrst_body , LATERAL "publ` |
| service_role | ~3.9k | ~3.2M | 824.10 | `WITH pgrst_source AS ( SELECT "public"."contacts"."id", "public"."contacts"."company_id", "public"."contacts"."first_name", "public"."contacts"."last_name", "public"."contacts"."full_name", "public"."contacts"."cargo", "` |
| authenticated | ~1.9k | ~2.7M | 1400.63 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_days_ahead" FROM json_to_record(pgrst_payload.json_data) AS _("p_days_ahead" integer) LIMIT $4) pgrst_body , LAT` |
| postgres | ~290 | ~2.6M | 9128.08 | `SELECT pg_advisory_lock(hashtext($1))` |
| service_role | ~8k | ~2.1M | 261.65 | `WITH pgrst_source AS ( SELECT "public"."interactions"."contact_id", "public"."interactions"."created_at", "public"."interactions"."user_id" FROM "public"."interactions" WHERE "public"."interactions"."user_id" = ANY ($1) ` |
| authenticated | ~26.6k | ~2.1M | 78.02 | `WITH pgrst_source AS (SELECT pgrst_call.pgrst_scalar FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "_user_id", "_role" FROM json_to_record(pgrst_payload.json_data) AS _("_user_id" uuid, "_role" public.app_` |
| service_role | ~730 | ~2.1M | 2804.57 | `WITH pgrst_source AS (SELECT pgrst_call.pgrst_scalar FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_messages" FROM json_to_record(pgrst_payload.json_data) AS _("p_messages" jsonb) LIMIT $4) pgrst_body , ` |
| postgres | ~12.4k | ~1.7M | 136.69 | `SELECT net.http_post( url := $1, headers := jsonb_build_object( $2, $3, $4, coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = $5), $6) ), body := $7::jsonb, timeout_milliseconds := $8 )` |
| service_role | ~6.6k | ~1.6M | 249.42 | `WITH pgrst_source AS (UPDATE "public"."user_known_devices" SET "last_used_at" = "pgrst_body"."last_used_at" FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "last_used_at" FROM json_to_record(pgrst_payload.js` |
| pgbouncer | ~16.8k | ~1.3M | 78.82 | `SELECT * FROM pgbouncer.get_auth($1)` |


## Conexões
| usuário | estado | n |
|---|---|---|
| authenticator | idle | 21 |
| pgbouncer | idle | 2 |
| postgres | active | 1 |
| postgres |  | 1 |
| supabase_admin | active | 1 |
| supabase_admin | idle | 8 |
| supabase_admin |  | 1 |
| supabase_auth_admin | idle | 3 |
| supabase_storage_admin | idle | 1 |
