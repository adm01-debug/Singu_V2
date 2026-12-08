# Métricas (voláteis — mudam sem alteração de schema)

Valores aproximados de propósito, para não gerar commits a cada coleta. Fora de `snapshot.json`; o bruto está em `stats.json`.

## Banco

| métrica | valor |
|---|---|
| tamanho | 3.4 GB |
| schema public | 3.2 GB |
| schema zapp_history | 13.4 MB |
| schema _dormant | 3.7 MB |
| schema ops_backup | 344.0 KB |
| schema singu_migration | 96.0 KB |
| schema reporting | 80.0 KB |


## Tabelas (ordenadas por tamanho)

| tabela | linhas (~) | total | heap | índices | linhas mortas (~) | seq scans (~) | idx scans (~) | último autovacuum |
|---|---|---|---|---|---|---|---|---|
| public.audit_log | ~359.3k | 1.8 GB | 699.6 MB | 54.4 MB | ~37.4k | ~15.6k | ~10.1k | 2026-12-02 |
| public.companies | ~57.5k | 888.2 MB | 117.4 MB | 770.7 MB | ~900 | ~351.3k | ~41.7M | 2026-12-07 |
| public.health_alerts | ~173.2k | 164.4 MB | 137.3 MB | 27.0 MB | ~680 | ~780 | ~77.3k | 2026-12-07 |
| public.company_cnaes | ~300.2k | 80.8 MB | 29.7 MB | 51.1 MB | ~530 | ~320 | ~1.1M | 2026-10-19 |
| public.company_addresses | ~91.2k | 55.8 MB | 27.0 MB | 28.8 MB | ~580 | ~2k | ~7.3M | 2026-12-06 |
| public.customers | ~48.7k | 39.1 MB | 24.9 MB | 14.1 MB | ~210 | ~8.1k | ~9.9M | 2026-12-07 |
| public.company_phones | ~88k | 36.3 MB | 14.5 MB | 21.7 MB | ~700 | ~215.4k | ~16.7M | 2026-12-06 |
| public.company_social_media | ~99.1k | 32.3 MB | 18.0 MB | 14.3 MB | ~390 | ~280 | ~189.7k | 2026-03-21 |
| public.company_emails | ~56.9k | 32.3 MB | 9.5 MB | 22.8 MB | ~420 | ~560 | ~16.8M | 2026-12-07 |
| public.interactions_audit | ~2.6k | 25.0 MB | 23.5 MB | 1.4 MB | ~420 | ~16.7k | ~20 | 2026-12-07 |
| public.error_logs | ~23.3k | 19.2 MB | 18.1 MB | 1.1 MB | ~2.3k | ~150 | ~20 | 2026-11-26 |
| public.customer_rotation_state | ~48.6k | 17.5 MB | 11.1 MB | 6.4 MB | 6 | ~757.1k | ~10.3M | 2026-12-08 |
| public.contacts | ~3.9k | 16.0 MB | 11.1 MB | 4.8 MB | ~10 | ~11.6k | ~27.2M | 2026-12-08 |
| public.interactions | ~11.1k | 15.7 MB | 8.5 MB | 7.2 MB | ~500 | ~83.4k | ~37.8M | 2026-12-06 |
| public.company_rfm_scores | ~48.6k | 14.0 MB | 7.8 MB | 6.1 MB | ~3.2k | ~810 | ~176.2k |  |
| public.activities | ~8.5k | 9.6 MB | 8.4 MB | 1.2 MB | ~430 | ~31k | ~36.6k | 2026-12-07 |
| public.products | ~8k | 7.1 MB | 6.6 MB | 520.0 KB | 0 | ~160 | ~8.1k | 2026-11-25 |
| zapp_history.conversation_daily_summaries | 0 | 3.3 MB | 8.0 KB | 3.2 MB | 7 | ~600 | ~7.9k |  |
| zapp_history.message_audio | 0 | 3.2 MB | 8.0 KB | 3.2 MB | 7 | ~480 | ~690 |  |
| zapp_history.message_embeddings | 0 | 3.2 MB | 0 B | 3.2 MB | 0 | ~80 | ~520 |  |
| public.contact_emails | ~3.1k | 1.6 MB | 552.0 KB | 1016.0 KB | ~640 | ~260 | ~2.6M | 2026-12-07 |
| public.staging_portal_sicoob | ~4.4k | 1.5 MB | 1.1 MB | 296.0 KB | 0 | ~5.1k | ~9.9k | 2026-03-22 |
| public.contact_phones | ~3.1k | 1.4 MB | 488.0 KB | 872.0 KB | ~600 | ~8.6k | ~400.7k | 2026-12-04 |
| zapp_history.messages | 0 | 1.2 MB | 0 B | 1.1 MB | 0 | ~684.6k | ~1.3M | 2026-04-10 |
| public.psychographic_audit_log | ~2.2k | 1.2 MB | 1.1 MB | 104.0 KB | 2 | ~8.5k | 0 | 2026-11-27 |
| public.cidades | ~5.6k | 1.1 MB | 720.0 KB | 344.0 KB | 0 | ~90 | ~33.4k |  |
| public.social_insights | ~660 | 768.0 KB | 504.0 KB | 232.0 KB | 2 | ~90 | ~4.8k |  |
| public.social_behavior_analysis | ~2.1k | 752.0 KB | 472.0 KB | 240.0 KB | 0 | ~180 | ~10.8k | 2026-11-28 |
| public.sync_log | ~1.5k | 688.0 KB | 360.0 KB | 232.0 KB | 4 | ~90 | ~40 |  |
| public.customer_events | ~40 | 608.0 KB | 24.0 KB | 544.0 KB | ~40 | ~10.6k | ~11.6k | 2026-12-07 |
| zapp_history.phone_to_contact | ~3k | 584.0 KB | 280.0 KB | 264.0 KB | ~220 | ~120 | ~4k | 2026-04-08 |
| public.contact_social_media | ~1k | 552.0 KB | 312.0 KB | 200.0 KB | ~110 | ~140 | ~25.7k | 2026-03-21 |
| public.suppliers | ~750 | 552.0 KB | 152.0 KB | 360.0 KB | ~30 | ~1.2k | ~23.4M | 2026-03-31 |
| public.social_sync_queue | ~2.3k | 496.0 KB | 304.0 KB | 152.0 KB | ~290 | ~8.5k | ~12.3k | 2026-11-29 |
| public.customer_purchases | 0 | 360.0 KB | 8.0 KB | 328.0 KB | 2 | ~2.5M | ~2.7M | 2026-09-25 |
| ops_backup.acl_snapshot | ~1.9k | 344.0 KB | 304.0 KB | 0 B | 0 | ~70 |  | 2026-10-06 |
| public.grupos_economicos | ~1.3k | 336.0 KB | 136.0 KB | 160.0 KB | ~60 | ~320 | ~5.6k |  |
| public.sales_playbooks | ~90 | 320.0 KB | 264.0 KB | 16.0 KB | ~40 | ~700 | 1 | 2026-12-08 |
| public.rpc_plan_snapshots | 6 | 288.0 KB | 144.0 KB | 48.0 KB | ~50 | ~4.8k | ~44.3k | 2026-12-07 |
| public.cnaes | ~1.3k | 280.0 KB | 184.0 KB | 56.0 KB | 2 | ~80 | ~599.8k |  |
| public.system_health_snapshots | ~640 | 280.0 KB | 144.0 KB | 96.0 KB | ~70 | ~260 | ~3k | 2026-12-07 |
| public.battle_cards | ~50 | 232.0 KB | 176.0 KB | 16.0 KB | ~50 | ~110 | 2 | 2026-12-08 |
| public.whatsapp_messages | 0 | 192.0 KB | 8.0 KB | 176.0 KB | 2 | ~300 | ~16.8k |  |
| public.deals | 3 | 160.0 KB | 8.0 KB | 112.0 KB | ~30 | ~114.2M | ~30 | 2026-12-07 |
| public.disc_profile_config | 4 | 160.0 KB | 48.0 KB | 32.0 KB | ~20 | ~750 | 1 |  |
| public.profiles | ~20 | 160.0 KB | 72.0 KB | 48.0 KB | ~10 | ~8.7k | ~58.1k | 2026-12-08 |
| public.offer_suggestions | ~140 | 144.0 KB | 40.0 KB | 64.0 KB | 0 | ~180 | ~8.4k | 2026-11-25 |
| public.rfm_analysis | 0 | 144.0 KB | 8.0 KB | 112.0 KB | ~20 | ~20.5k | ~4.3k | 2026-12-07 |
| public.tasks | 0 | 144.0 KB | 8.0 KB | 128.0 KB | ~10 | ~140 | ~17.7k |  |
| public.activity_feed | 7 | 136.0 KB | 16.0 KB | 80.0 KB | ~50 | ~23.9k | ~520 | 2026-12-07 |
| public.carriers | ~110 | 136.0 KB | 32.0 KB | 64.0 KB | ~40 | ~1.2k | ~18k | 2026-03-31 |
| public.email_verifications | 1 | 136.0 KB | 16.0 KB | 80.0 KB | ~20 | ~18.9k | ~8k | 2026-12-07 |
| public.outbox | 0 | 136.0 KB | 56.0 KB | 48.0 KB | ~40 | ~30 | ~60 |  |
| public.phone_validations | 1 | 136.0 KB | 16.0 KB | 80.0 KB | 6 | ~12.8k | ~9.5k | 2026-12-07 |
| zapp_history.conversations | 0 | 136.0 KB | 0 B | 112.0 KB | 0 | ~4.3k | ~1.3M | 2026-04-10 |
| zapp_history.product_dictionary | ~100 | 136.0 KB | 24.0 KB | 80.0 KB | ~10 | ~310 | ~160 |  |
| public.alerts | 1 | 128.0 KB | 8.0 KB | 112.0 KB | ~30 | ~126.4k | 2 |  |
| public.customer_ownership_history | ~10 | 128.0 KB | 8.0 KB | 80.0 KB | ~40 | ~24.2k | 1 | 2026-12-07 |
| public.lead_score_history | 0 | 128.0 KB | 8.0 KB | 96.0 KB | ~20 | ~24.1k | ~4.3k | 2026-12-07 |
| public.vak_analysis_history | 0 | 128.0 KB | 8.0 KB | 96.0 KB | ~40 | ~11.7k | ~70 | 2026-12-07 |
| public.email_logs | ~180 | 120.0 KB | 40.0 KB | 48.0 KB | 0 | ~51.9k | ~33.5k |  |
| public.people_intelligence_events | ~10 | 120.0 KB | 16.0 KB | 64.0 KB | ~50 | ~13.7k | ~3k | 2026-12-07 |
| public.system_alerts | 0 | 120.0 KB | 8.0 KB | 88.0 KB | ~30 | ~19.9k | ~170 | 2026-12-07 |
| public.automation_rules | ~60 | 112.0 KB | 40.0 KB | 32.0 KB | ~40 | ~270 | ~14.4k | 2026-12-08 |
| public.behavioral_profile_regen_queue | 1 | 112.0 KB | 8.0 KB | 64.0 KB | 8 | ~106.2k | ~32.5k | 2026-12-08 |
| public.churn_predictions | 6 | 112.0 KB | 16.0 KB | 64.0 KB | ~20 | ~40.4k | ~4.1k |  |
| public.commissions | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~30 | ~120 | ~70 | 2026-12-07 |
| public.company_stakeholder_map | ~10 | 112.0 KB | 8.0 KB | 96.0 KB | ~10 | ~58.5k | 0 |  |
| public.connector_log | 0 | 112.0 KB | 24.0 KB | 48.0 KB | ~30 | ~370 | ~600 | 2026-04-10 |
| public.contact_addresses | ~20 | 112.0 KB | 8.0 KB | 64.0 KB | 5 | ~24.8k | ~150 | 2026-12-07 |
| public.cs_accounts | 0 | 112.0 KB | 8.0 KB | 80.0 KB | 4 | ~28.4k | ~80 | 2026-12-07 |
| public.disc_analysis_history | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~20 | ~31k | ~5.3k | 2026-12-07 |
| public.nurturing_executions | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~50 | ~12k | ~1.2k | 2026-12-06 |
| public.pix_accounts | 0 | 112.0 KB | 8.0 KB | 64.0 KB | ~30 | ~590 | ~8.2k | 2026-12-07 |
| public.proposals | 1 | 112.0 KB | 8.0 KB | 96.0 KB | ~10 | ~17.8k | 2 |  |
| public.sales_activities | 5 | 112.0 KB | 8.0 KB | 64.0 KB | 0 | ~3.9k | ~3.1k | 2026-12-08 |
| public.sequence_send_log | 0 | 112.0 KB | 8.0 KB | 80.0 KB | ~20 | ~27k | ~170 | 2026-12-07 |
| public.validation_queue | 4 | 112.0 KB | 8.0 KB | 64.0 KB | ~40 | ~59.4k | ~790 | 2026-12-07 |
| public.workspace_accounts | ~30 | 112.0 KB | 32.0 KB | 48.0 KB | ~30 | ~11k | ~380 |  |
| zapp_history.message_links | 2 | 112.0 KB | 8.0 KB | 96.0 KB | ~10 | ~690 | ~920 |  |
| zapp_history.message_media | 0 | 112.0 KB | 8.0 KB | 96.0 KB | 9 | ~700 | ~690 |  |
| public.user_known_devices | 4 | 104.0 KB | 32.0 KB | 32.0 KB | ~40 | ~20.1k | ~38k | 2026-12-08 |
| public.contact_behavior | 0 | 96.0 KB | 8.0 KB | 64.0 KB | 9 | ~18.2k | ~6.5k | 2026-12-07 |
| public.contact_cadence_audit | ~10 | 96.0 KB | 40.0 KB | 16.0 KB | ~40 | ~16.7k | 9 | 2026-12-07 |
| public.contact_relatives | 4 | 96.0 KB | 8.0 KB | 48.0 KB | ~40 | ~1.6k | ~14.6k | 2026-12-07 |
| public.custom_field_values | 0 | 96.0 KB | 8.0 KB | 64.0 KB | 5 | ~24.9k | ~710 | 2026-12-07 |
| public.custom_fields | 9 | 96.0 KB | 8.0 KB | 48.0 KB | ~40 | ~12.2k | ~20 | 2026-12-07 |
| public.customer_sdr_history | 5 | 96.0 KB | 8.0 KB | 80.0 KB | ~40 | ~24.7k | ~70 |  |
| public.favorites | 1 | 96.0 KB | 8.0 KB | 48.0 KB | ~10 | ~26.4k | 5 | 2026-12-07 |
| public.metaprogram_analysis | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~10 | ~11.9k | ~520 | 2026-12-07 |
| public.mql_classifications | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~50 | ~11.7k | ~2.3k | 2026-12-07 |
| public.rfm_history | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~10k | ~1.7k | 2026-12-07 |
| public.role_permissions | ~60 | 96.0 KB | 16.0 KB | 48.0 KB | ~20 | ~8k | ~370 | 2026-11-25 |
| public.sales | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~30 | ~5k | ~7.7k | 2026-12-07 |
| public.salespeople | ~10 | 96.0 KB | 8.0 KB | 48.0 KB | ~30 | ~21.1k | ~4.9k | 2026-12-07 |
| public.sequence_enrollments | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~142.5k | ~106.9k | 2026-12-07 |
| public.sequence_events | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~30 | ~32.8k | ~12.7k | 2026-12-07 |
| public.sequence_steps | 0 | 96.0 KB | 8.0 KB | 64.0 KB | ~40 | ~46.2k | ~30.1k | 2026-12-07 |
| public.social_profiles | 0 | 96.0 KB | 8.0 KB | 80.0 KB | 1 | ~120 | ~8.4k |  |
| public.config_regras_negocio | ~30 | 88.0 KB | 16.0 KB | 32.0 KB | ~20 | ~6.5M | ~50.1k | 2026-12-06 |
| public.crm_relationship_audit_logs | ~20 | 88.0 KB | 32.0 KB | 16.0 KB | ~40 | ~20k | ~20 | 2026-12-07 |
| public.daily_challenges | ~260 | 88.0 KB | 40.0 KB | 16.0 KB | ~10 | ~110 | ~260 |  |
| public.health_alert_settings | ~20 | 88.0 KB | 16.0 KB | 32.0 KB | ~10 | ~2.6k | ~8.3k | 2026-12-08 |
| public.sales_opportunities | 0 | 88.0 KB | 0 B | 64.0 KB | 0 | ~140 | ~8.7k | 2026-12-08 |
| public.sales_tasks | 0 | 88.0 KB | 0 B | 64.0 KB | 0 | ~180 | ~90 | 2026-06-16 |
| public.supplier_homologations | 0 | 88.0 KB | 8.0 KB | 72.0 KB | ~20 | ~130 | ~117.6k |  |
| public.trigger_bundles | 6 | 88.0 KB | 8.0 KB | 72.0 KB | 2 | ~130 | 0 |  |
| _dormant.alertas_inativacao | 0 | 80.0 KB | 16.0 KB | 32.0 KB | ~40 | ~14k | 0 |  |
| public.achievements | ~60 | 80.0 KB | 16.0 KB | 32.0 KB | ~50 | ~250 | ~80 |  |
| public.behavioral_insight_feedback | 0 | 80.0 KB | 8.0 KB | 32.0 KB | ~30 | ~25k | ~120 | 2026-12-07 |
| public.carrier_evaluations | 0 | 80.0 KB | 8.0 KB | 64.0 KB | ~20 | ~140 | ~280 |  |
| public.carrier_homologations | 0 | 80.0 KB | 8.0 KB | 64.0 KB | ~20 | ~130 | ~13.2k |  |
| public.carrier_pracas | 0 | 80.0 KB | 8.0 KB | 64.0 KB | ~30 | ~10 | ~220 |  |
| public.carrier_scores | 0 | 80.0 KB | 8.0 KB | 64.0 KB | ~30 | ~170 | ~3k |  |
| public.company_regime_tributario | 0 | 80.0 KB | 8.0 KB | 64.0 KB | ~20 | ~10 | ~160 |  |
| public.contact_analytical_profile_versions | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~40 | ~22.7k | ~680 | 2026-12-07 |
| public.contact_analytical_profiles | 1 | 80.0 KB | 8.0 KB | 32.0 KB | ~20 | ~41k | ~8.6k | 2026-12-07 |
| public.contact_cadence | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~16.9k | ~7.9k | 2026-12-07 |
| public.conversation_topics_catalog | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~10 | ~100 | ~13.4k | 2026-12-07 |
| public.csat_surveys | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~50 | ~79.2k | ~1.7k | 2026-12-07 |
| public.custom_reports | 0 | 80.0 KB | 8.0 KB | 32.0 KB | ~40 | ~80 | ~90 | 2026-12-07 |
| public.data_retention_policies | ~30 | 80.0 KB | 16.0 KB | 32.0 KB | 6 | ~60 | ~90 |  |
| public.deal_velocity_analysis | 1 | 80.0 KB | 8.0 KB | 64.0 KB | ~20 | ~38.3k | 0 |  |
| public.entity_change_logs | 0 | 80.0 KB | 8.0 KB | 64.0 KB | ~20 | ~20 | ~660 |  |
| public.forecast_periods | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~50 | ~2.3k | ~1.2k | 2026-12-06 |
| public.lead_score_recompute_queue | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~22.3k | ~2.8k | 2026-12-07 |
| public.lead_score_threshold_automations | 0 | 80.0 KB | 8.0 KB | 32.0 KB | ~30 | ~6.4k | ~150 | 2026-12-07 |
| public.lead_scores | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~20 | ~22.4k | ~5.5k | 2026-12-07 |
| public.notifications | 0 | 80.0 KB | 8.0 KB | 48.0 KB | 1 | ~15.1k | ~960 | 2026-12-07 |
| public.nurturing_workflows | 0 | 80.0 KB | 8.0 KB | 32.0 KB | ~20 | ~8.3k | ~260 | 2026-12-07 |
| public.pix_accounts_historico | 0 | 80.0 KB | 16.0 KB | 32.0 KB | ~50 | ~70 | ~130 | 2026-12-07 |
| public.purchase_history | 0 | 80.0 KB | 8.0 KB | 64.0 KB | 1 | ~7.5k | ~8.6k |  |
| public.relationship_score_history | 7 | 80.0 KB | 8.0 KB | 64.0 KB | 8 | ~69.5k | 4 |  |
| public.reminders | 3 | 80.0 KB | 8.0 KB | 64.0 KB | 8 | ~25.1k | ~70 |  |
| public.rfm_metrics | 0 | 80.0 KB | 8.0 KB | 48.0 KB | 3 | ~100 | ~70 | 2026-12-07 |
| public.scheduled_visits | 3 | 80.0 KB | 8.0 KB | 64.0 KB | 3 | ~8.7k | 8 |  |
| public.sdr_alert_history | ~90 | 80.0 KB | 32.0 KB | 16.0 KB | 0 | ~90 | ~90 |  |
| public.sdr_closer_assignments | 4 | 80.0 KB | 8.0 KB | 64.0 KB | ~30 | ~170 | ~430 |  |
| public.sequence_email_reservations | 0 | 80.0 KB | 8.0 KB | 48.0 KB | ~30 | ~41k | ~9.8k | 2026-12-07 |
| public.supplier_evaluations | 0 | 80.0 KB | 8.0 KB | 64.0 KB | ~20 | ~140 | ~70 |  |
| public.territories | 0 | 80.0 KB | 8.0 KB | 32.0 KB | ~20 | ~4.5k | ~970 | 2026-12-07 |
| public.trigger_types | ~20 | 80.0 KB | 16.0 KB | 32.0 KB | 1 | ~150 | 0 |  |
| public.uapi_sessions | ~20 | 80.0 KB | 16.0 KB | 32.0 KB | 5 | ~650 | ~100 |  |
| public.compatibility_settings | ~20 | 72.0 KB | 8.0 KB | 32.0 KB | ~10 | ~2.3k | ~8.3k | 2026-12-08 |
| public.contact_relatives_audit | 8 | 72.0 KB | 16.0 KB | 16.0 KB | ~10 | ~16.7k | 2 | 2026-12-07 |
| public.disc_approach_recommendations | ~10 | 72.0 KB | 24.0 KB | 16.0 KB | ~10 | ~110 | 0 |  |
| public.feature_flags | 0 | 72.0 KB | 24.0 KB | 16.0 KB | ~50 | ~720 | ~60 |  |
| public.supplier_scores | 0 | 72.0 KB | 8.0 KB | 56.0 KB | ~40 | ~160 | ~13.1k |  |
| public.user_roles | ~10 | 72.0 KB | 8.0 KB | 32.0 KB | ~20 | ~773.4k | ~1.1M | 2026-12-07 |
| zapp_history.async_request_log | 0 | 72.0 KB | 0 B | 48.0 KB | 0 | ~160 | ~20 | 2026-04-10 |
| public.ai_gateway_metrics_2026_11 | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~120 | ~55.3k |  |
| public.ai_gateway_metrics_2026_12 | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~120 | ~60.4k |  |
| public.ai_recommendation_audit_logs_v2 | ~60 | 64.0 KB | 16.0 KB | 16.0 KB | 1 | ~16.8k | ~30 |  |
| public.contact_automation_settings | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~30 | ~23.9k | ~290 | 2026-12-07 |
| public.contact_education | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~10 | ~10 | ~350 |  |
| public.contact_professional_history | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~10 | ~10 | ~350 |  |
| public.coop_sistemas | 8 | 64.0 KB | 8.0 KB | 48.0 KB | ~20 | ~150 | 0 |  |
| public.cooperativa_indicadores_ifdata | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~20 | ~10 | ~140 |  |
| public.customer_health_scores | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~90 | ~8.5k |  |
| public.data_quality_audits | 0 | 64.0 KB | 16.0 KB | 16.0 KB | 0 | ~110 | 7 |  |
| public.disc_analysis_history_audit | 0 | 64.0 KB | 16.0 KB | 16.0 KB | ~20 | ~16.7k | 1 | 2026-12-07 |
| public.documents | 1 | 64.0 KB | 8.0 KB | 48.0 KB | ~10 | ~24.3k | 1 |  |
| public.external_data_audit_log | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 4 | ~150 | 6 |  |
| public.landing_pages | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 1 | ~1.4k | ~5.7k |  |
| public.lead_score_threshold_log | 0 | 64.0 KB | 16.0 KB | 16.0 KB | ~50 | ~18.5k | 0 | 2026-12-06 |
| public.mql_criteria | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~50 | ~2.9k | ~100 | 2026-12-07 |
| public.notification_logs | 0 | 64.0 KB | 8.0 KB | 48.0 KB | ~10 | ~8.9k | ~20 |  |
| public.permissions | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~730 | ~88.1k |  |
| public.pipeline_stages | 8 | 64.0 KB | 8.0 KB | 48.0 KB | ~10 | ~230 | 0 |  |
| public.quick_notes | 1 | 64.0 KB | 8.0 KB | 48.0 KB | ~10 | ~8.7k | 1 |  |
| public.rfm_segment_config | ~10 | 64.0 KB | 8.0 KB | 48.0 KB | 2 | ~130 | 0 |  |
| public.rodizio_distribuicao_staging | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~20 | ~10.4k | ~4k | 2026-12-07 |
| public.rpc_perf_samples | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~40 | ~27.8k | ~2k | 2026-12-07 |
| public.sales_team_members | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 3 | ~1.9k | ~50 |  |
| public.seller_daily_metrics | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 0 | ~100 | ~50 |  |
| public.sequences | 0 | 64.0 KB | 8.0 KB | 32.0 KB | ~20 | ~291.6k | ~340 | 2026-12-07 |
| public.user_goals | 6 | 64.0 KB | 8.0 KB | 48.0 KB | ~10 | ~510 | ~310 |  |
| public.whatsapp_instances | 0 | 64.0 KB | 8.0 KB | 48.0 KB | 3 | ~150 | ~10 |  |
| singu_migration._checklist | ~50 | 64.0 KB | 16.0 KB | 16.0 KB | 7 | ~110 | ~20 |  |
| public.abm_accounts | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~130 | ~7.1k |  |
| public.cadence_enrollments | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~100 | ~25.3k |  |
| public.campaign_members | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~100 | ~33.4k |  |
| public.carrier_score_history | 0 | 56.0 KB | 8.0 KB | 40.0 KB | ~30 | ~140 | ~10 |  |
| public.carteira_protecoes | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~20 | ~940 |  |
| public.company_cadences | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~120 | ~8.7k |  |
| public.deal_rooms | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~120 | ~13.9k |  |
| public.entity_relationships | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~730 | 0 |  |
| public.handoff_requests | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~16.2k | ~8.1k |  |
| public.lead_assignments | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~5.2k | ~19.1k |  |
| public.lead_routing_rules | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 1 | ~110 | 1 |  |
| public.meeting_summaries | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 1 | ~16.2k | ~8.1k |  |
| public.push_subscriptions | 0 | 56.0 KB | 8.0 KB | 40.0 KB | 2 | ~140 | ~30 |  |
| public.score_history | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~2.4k | ~6.1k |  |
| public.search_products_cache | 0 | 56.0 KB | 0 B | 48.0 KB | 0 | ~120 | ~100 |  |
| public.supplier_score_history | 0 | 56.0 KB | 8.0 KB | 40.0 KB | ~40 | ~110 | 8 |  |
| _dormant.disc_compatibility | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~80 | 0 |  |
| _dormant.inactivity_alerts | 0 | 48.0 KB | 8.0 KB | 16.0 KB | ~30 | ~14.9k | ~8.1k | 2026-12-07 |
| public.alert_rules | 6 | 48.0 KB | 8.0 KB | 32.0 KB | 3 | ~230 | 0 |  |
| public.automations | 3 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~190 | 4 |  |
| public.badges | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~100 | ~80 |  |
| public.calendar_events | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~120 | ~25.3k |  |
| public.carrier_qualification_config | 0 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~160 | ~60 |  |
| public.churn_risk_factors | 4 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~160 | 0 |  |
| public.closing_score_config | 5 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~160 | 0 |  |
| public.cognitive_bias_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~330 | ~16.2k |  |
| public.competitive_losses | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~100 | ~11.2k |  |
| public.contact_decision_making | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~110 | ~22.5k |  |
| public.contact_influence | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~110 | ~22.6k |  |
| public.contact_metaprograms | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~100 | ~22.6k |  |
| public.contact_next_actions | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~110 | ~16.9k |  |
| public.contact_personality | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~110 | ~22.5k |  |
| public.contact_rapport_strategy | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 2 | ~100 | ~17k |  |
| public.disc_templates | 5 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~130 | 0 |  |
| public.document_signatures | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~16.3k | ~8.6k |  |
| public.emotional_states_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~320 | ~18k |  |
| public.eq_analysis_history | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~330 | ~30.5k |  |
| public.form_submissions | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~100 | ~16.6k |  |
| public.geo_allowed_countries | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~90 | 4 |  |
| public.hidden_objections | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~320 | ~17.9k |  |
| public.inactivity_alerts | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~120 | ~33.5k |  |
| public.interaction_templates | 4 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~130 | 7 |  |
| public.knowledge_base_articles | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~110 | 3 |  |
| public.lead_sources | ~10 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~110 | 0 |  |
| public.loss_reasons | 8 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~110 | 0 |  |
| public.meetings | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~100 | ~25.3k |  |
| public.model_pricing_v2 | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~150 | ~20 |  |
| public.portfolio_settings | 0 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~100 | 4 |  |
| public.rodizio_execucoes | 0 | 48.0 KB | 8.0 KB | 16.0 KB | ~50 | ~980 | ~190 | 2026-09-24 |
| public.sales_goals | 1 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~140 | 0 |  |
| public.sales_scripts | 3 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~150 | 0 |  |
| public.script_sections | 1 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~120 | 0 |  |
| public.sleight_of_mouth_examples | 2 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~140 | 0 |  |
| public.sleight_of_mouth_patterns | ~10 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~120 | 0 |  |
| public.smart_segments | 4 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~130 | 4 |  |
| public.sms_campaign_recipients | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~110 | ~8.4k |  |
| public.sms_templates | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 1 | ~100 | 1 |  |
| public.social_life_events | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~110 | ~8.4k |  |
| public.supplier_qualification_config | 0 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~170 | ~40 |  |
| public.trigger_ab_tests | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~110 | ~8.4k |  |
| public.trigger_channel_effectiveness | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~110 | ~8.4k |  |
| public.user_ui_preferences | 0 | 48.0 KB | 8.0 KB | 32.0 KB | ~20 | ~100 | ~11k |  |
| public.validacoes_ic | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~20 | ~500 |  |
| public.win_loss_records | 0 | 48.0 KB | 0 B | 40.0 KB | 0 | ~140 | 0 |  |
| zapp_history.edge_function_templates | 0 | 48.0 KB | 8.0 KB | 16.0 KB | 0 | ~80 | ~20 |  |
| zapp_history.location_dictionary | 0 | 48.0 KB | 8.0 KB | 32.0 KB | 0 | ~320 | ~40 |  |
| zapp_history.whatsapp_connections | 1 | 48.0 KB | 8.0 KB | 32.0 KB | ~10 | ~740 | ~390 |  |
| public.ai_chat_threads | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 1 | ~110 | ~90 |  |
| public.automation_logs | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~110 | ~260 |  |
| public.campaign_recipients | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~100 | ~16.8k |  |
| public.carteira_alertas | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~10 | ~130 |  |
| public.churn_risk_scores | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~5.2k | ~43k |  |
| public.conversational_search_cache | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~90 | 3 |  |
| public.customer_surveys | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~120 | ~33.3k |  |
| public.deal_competitors | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~100 | ~10 |  |
| public.disc_communication_logs | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~320 | ~17.8k |  |
| public.economic_group_members | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~90 | ~8.6k |  |
| public.email_campaigns | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 1 | ~110 | 3 |  |
| public.email_finder_results | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~110 | ~17.6k |  |
| public.email_thread_summaries | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~100 | 0 |  |
| public.estados | ~30 | 40.0 KB | 8.0 KB | 32.0 KB | 0 | ~110 | 0 |  |
| public.favorite_templates | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~100 | ~40 |  |
| public.forms | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~1.9k | ~3.4k |  |
| public.insights | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~780 | ~74.1k |  |
| public.lead_magnets | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~1.3k | ~2.3k |  |
| public.life_events | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~770 | ~17.8k |  |
| public.nps_surveys | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~100 | ~22.3k |  |
| public.playbook_usage_log | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~5.6k | ~2.8k |  |
| public.semantic_search_cache | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~100 | 3 |  |
| public.smart_notifications | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~10.7k | ~41.7k |  |
| public.social_scraping_schedule | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~110 | ~8.4k |  |
| public.stakeholder_alerts | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~5.8k | ~10.9k |  |
| public.support_tickets | 0 | 40.0 KB | 8.0 KB | 24.0 KB | 1 | ~11.4k | ~5.3k |  |
| public.tags | ~10 | 40.0 KB | 8.0 KB | 32.0 KB | 0 | ~100 | 0 |  |
| public.trigger_intensity_history | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~3.6k | ~6k |  |
| public.trigger_usage_history | 0 | 40.0 KB | 0 B | 32.0 KB | 0 | ~2.4k | ~6k |  |
| _dormant.client_values | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~80 | ~3k |  |
| _dormant.rfm_analysis | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~80 | ~3k |  |
| _dormant.trigger_channel_effectiveness | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~80 | ~3k |  |
| public.abm_buying_committee | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | ~30 |  |
| public.ai_gateway_metrics_2026_09 | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~17.8k |  |
| public.ai_gateway_metrics_2026_10 | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~34.5k |  |
| public.ai_gateway_metrics_2027_01 | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~60.4k |  |
| public.automation_executions | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~24.3k | ~80 |  |
| public.campaigns | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~100 |  |
| public.carteira_pesquisas_existencia | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~10 | 0 |  |
| public.client_values | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~16.9k |  |
| public.closing_moment_analysis | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 2 | ~14.1k | 0 |  |
| public.commission_rules | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~100 | ~50 |  |
| public.communication_preferences | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~15k |  |
| public.compatibility_alerts | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~320 | ~16.7k |  |
| public.competitors | 0 | 32.0 KB | 8.0 KB | 16.0 KB | ~10 | ~130 | ~20 |  |
| public.connection_anomalies | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 0 |  |
| public.connection_configs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~140 | 1 |  |
| public.contact_eq_scores | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 2 | ~14.3k | 0 |  |
| public.contact_notes | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | ~16.7k |  |
| public.contact_objection_scripts | 0 | 32.0 KB | 8.0 KB | 16.0 KB | ~10 | ~17k | 2 |  |
| public.contact_preferences | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~130 | ~17.2k |  |
| public.contact_sensitive_personal_data | 0 | 32.0 KB | 8.0 KB | 16.0 KB | ~10 | 8 | ~450 |  |
| public.conversation_analyses | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~11.2k | ~5.5k |  |
| public.crm_alerts | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 2 | ~16.9k | 0 |  |
| public.crm_consent_audit_logs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | ~16.7k |  |
| public.crm_objection_intelligence | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~16.7k |  |
| public.cs_health_signals | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~90 | ~2.2k |  |
| public.cs_nps_responses | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~11.2k | ~5.5k |  |
| public.deal_items | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~90 | ~10 |  |
| public.deal_room_documents | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~90 | 0 |  |
| public.deal_room_milestones | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | 0 |  |
| public.deal_room_stakeholders | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~11.2k | ~5.5k |  |
| public.decision_criteria | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~16.7k |  |
| public.disc_conversion_metrics | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~40 |  |
| public.document_templates | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 5 |  |
| public.document_views | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 4 |  |
| public.duplicate_candidates | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~90 | 3 |  |
| public.embedding_configs | 0 | 32.0 KB | 8.0 KB | 16.0 KB | ~10 | ~140 | 4 |  |
| public.emotional_anchors | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | ~16.7k |  |
| public.emotional_trend_snapshots | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 1 | ~71.9k | 0 |  |
| public.eq_assessment_questions | ~10 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~100 | 0 |  |
| public.follow_up_approvals | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 8 | ~16.7k | 8 |  |
| public.forecast_snapshots | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 0 |  |
| public.incoming_webhook_dlq | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | ~7.6k |  |
| public.landing_page_submissions | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~10.9k | ~5.8k |  |
| public.lead_magnet_downloads | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~11.2k | ~5.5k |  |
| public.lead_score_rules | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | 0 |  |
| public.lux_intelligence | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~130 | ~24.4k |  |
| public.lux_webhook_config | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | 4 |  |
| public.nurturing_enrollments | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~120 | ~8.3k |  |
| public.oauth_tokens | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 6 | ~100 | ~4.4k |  |
| public.objection_example_feedback | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 0 |  |
| public.pipelines | 1 | 32.0 KB | 8.0 KB | 16.0 KB | ~10 | ~160 | 0 |  |
| public.pre_contact_briefings | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 3 | ~6.3k | 0 |  |
| public.product_novelties | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~740 | 2 |  |
| public.revops_benchmarks | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 0 |  |
| public.revops_snapshots | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 0 |  |
| public.sales_forecasts | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | 4 |  |
| public.sla_rules | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~90 | 5 |  |
| public.sla_violations | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~10.7k | ~5.3k |  |
| public.smart_reminders | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 4 | ~22k | 0 |  |
| public.sms_campaigns | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | 0 |  |
| public.sms_opt_outs | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~5.7k | ~2.8k |  |
| public.suggested_life_events | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | ~8.4k |  |
| public.territory_assignments | 0 | 32.0 KB | 0 B | 32.0 KB | 0 | ~100 | ~20 |  |
| public.user_badges | 0 | 32.0 KB | 0 B | 32.0 KB | 0 | ~100 | ~20 |  |
| public.users | ~20 | 32.0 KB | 8.0 KB | 16.0 KB | ~20 | ~5.3M | ~5.7k |  |
| public.vak_keywords | ~40 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~100 | 0 |  |
| public.webauthn_credentials | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~100 | 2 |  |
| public.weekly_challenges | 0 | 32.0 KB | 8.0 KB | 16.0 KB | ~10 | ~110 | 6 |  |
| public.whatsapp_ingestion_logs | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 1 | ~8.4k | 0 |  |
| public.win_loss_reasons | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~110 | 0 |  |
| zapp_history.admin_grants | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~120 | 8 |  |
| zapp_history.ai_cost_log | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~210 | ~120 |  |
| zapp_history.ai_training_dataset | 0 | 32.0 KB | 0 B | 24.0 KB | 0 | ~330 | ~210 |  |
| zapp_history.disc_playbook | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 0 | ~80 | 9 |  |
| zapp_history.runtime_config | 0 | 32.0 KB | 8.0 KB | 16.0 KB | 2 | ~80 | ~33.6k |  |
| _dormant.blocked_ips | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.carrier_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.category_metrics | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.client_portfolio | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~30 |  |
| _dormant.cognitive_bias_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.collectible_badges | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.communication_cadence | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.communication_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.contact_cadence | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.contact_compatibility | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.contact_metaprograms | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.contact_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.contact_relationships | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~6.4k | 0 |  |
| _dormant.contact_rfm_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.contact_time_analysis | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~80 | ~3k |  |
| _dormant.custom_field_values | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.custom_fields | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.customer_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.daily_streak_achievements | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.dashboard_layouts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 2 |  |
| _dormant.deal_products_catalog | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.deals | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~13.9k | 0 |  |
| _dormant.disc_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.disc_communication_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.disc_conversion_metrics | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.emotional_states_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.entity_versions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.eq_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.favorite_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.feed_reactions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.health_alert_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 1 |  |
| _dormant.hidden_objections | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.icp_data | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.influence_network | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.ip_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.lead_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~20 |  |
| _dormant.password_reset_requests | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.personalized_message_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.progressive_goals | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.prospect_cadences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~20 |  |
| _dormant.push_subscriptions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 2 |  |
| _dormant.quotes | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 0 |  |
| _dormant.rate_limit_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.rfm_metrics | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.sales_streaks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.salesperson_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.saved_filters | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 2 |  |
| _dormant.score_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.social_behavior_analysis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.social_life_events | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.social_profiles | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.social_scraping_schedule | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.stakeholder_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3k | ~3k |  |
| _dormant.supplier_contacts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.supplier_products | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 2 |  |
| _dormant.tournament_participants | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.trigger_ab_tests | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| _dormant.trigger_intensity_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.user_companies_link | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10.7k | 0 |  |
| _dormant.user_favorite_templates | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| _dormant.user_mfa_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 2 |  |
| _dormant.vak_analysis_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~1.4k | ~3k |  |
| _dormant.webauthn_credentials | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 1 |  |
| _dormant.weekly_report_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 1 |  |
| _dormant.weekly_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| _dormant.whatsapp_instances | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | 1 |  |
| _dormant.whatsapp_messages | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~3k |  |
| public.abm_account_plans | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~120 | ~50 |  |
| public.abm_campaigns | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~3.6k |  |
| public.access_security_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~47.7k |  |
| public.ai_chat_messages | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~100 |  |
| public.ai_tone_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~7.6k |  |
| public.attribution_models_cache | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 6 |  |
| public.brain_dominance_analysis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~16.7k |  |
| public.call_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~25k | 0 |  |
| public.canned_responses | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~110 |  |
| public.city_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | ~20 |  |
| public.clients | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~130 | ~40 |  |
| public.cnpj_cache | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~40 |  |
| public.company_territories | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~100 | ~11.2k |  |
| public.connection_quotas | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~100 | 3 |  |
| public.connection_test_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~1.1k |  |
| public.contact_business_context | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~16.8k |  |
| public.contact_family_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~710 | ~16.7k |  |
| public.contact_predictive_roadmap | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~16.7k |  |
| public.contact_report_overrides | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~16.6k |  |
| public.contact_time_analysis | 0 | 24.0 KB | 0 B | 24.0 KB | 0 | ~130 | ~15.7k |  |
| public.contact_trigger_preferences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~11.3k | 0 |  |
| public.crm_cadence_rules | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 2 |  |
| public.dashboard_layouts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10 | 0 |  |
| public.deal_forecasts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~26.6k | 0 |  |
| public.deal_room_activities | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| public.deal_room_comments | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| public.device_login_notifications | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 6 |  |
| public.economic_groups | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~8.6k |  |
| public.evento_inbox | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10 | 0 |  |
| public.forecast_categories_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 2 |  |
| public.forecast_quota_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~1.1k |  |
| public.import_jobs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| public.incoming_webhook_nonces | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~60 | 0 |  |
| public.incoming_webhooks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~130 | 0 |  |
| public.integration_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 2 |  |
| public.integrations | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | 2 |  |
| public.intent_scores | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | ~7k |  |
| public.intent_tracking_pixels | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~3.7k | 0 |  |
| public.ip_whitelist | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 2 |  |
| public.lead_score_config | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 1 |  |
| public.lead_score_thresholds | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 0 |  |
| public.leads | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~25.9k | 0 |  |
| public.neuro_behavioral_history | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~8.5k |  |
| public.neuro_pnl_sessions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10.9k | ~11.1k |  |
| public.notification_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | 0 |  |
| public.outbox_entregas | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10 | 0 |  |
| public.pipeline_stage_transitions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~720 | ~1.1k |  |
| public.proximo_passo_feedback | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 3 |  |
| public.query_telemetry | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 3 |  |
| public.rate_limit_windows | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10 | ~100 |  |
| public.redistribution_log | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~10.7k | ~5.3k |  |
| public.report_executions | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 2 |  |
| public.revops_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | ~1.1k |  |
| public.sales_cadences | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~110 | 2 |  |
| public.scheduled_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| public.schema_drift_alerts | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~120 | 1 |  |
| public.secret_rotation_log | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 3 |  |
| public.sentiment_annotations | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~5.5k |  |
| public.social_consent_audit | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~8.4k |  |
| public.suggested_rapport_intel | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~720 | ~8.5k |  |
| public.ticket_comments | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~100 | 7 |  |
| public.user_contacts_link | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~25.4k | 0 |  |
| public.user_disc_profile | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| public.vak_profiles | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~7.3k | 0 |  |
| public.visit_checkins | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~11.4k | ~5.3k |  |
| public.webhook_logs | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 2 |  |
| public.webhooks | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 2 |  |
| public.weekly_report_settings | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~740 | 2 |  |
| public.weekly_reports | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 3 |  |
| public.whatsapp_kpis | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| public.whatsapp_messages_index | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~5.6k | 0 |  |
| public.win_loss_insights | 0 | 24.0 KB | 0 B | 16.0 KB | 0 | ~90 | 0 |  |
| _dormant.access_denied_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.active_power_ups | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 1 |  |
| _dormant.active_sessions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.activity_goals | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.activity_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.alert_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.api_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.automation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.automation_rules | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 2 |  |
| _dormant.available_spins | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.battle_participants | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.bitrix24_sync_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.cadence_steps | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.cadence_tasks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 1 |  |
| _dormant.cadences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.challenge_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.chat_conversations | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.chat_messages | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.circuit_breaker_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.cognitive_biases | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.6k | 0 |  |
| _dormant.compatibility_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.1k | 0 |  |
| _dormant.compatibility_settings | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | 7 |  |
| _dormant.competitive_chat_messages | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.competitive_seasons | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.contact_availability | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.contact_relatives | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.daily_challenge_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.daily_metrics | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.dashboard_widgets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.deal_chat_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~120 | 1 |  |
| _dormant.deal_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.deal_outcomes | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~120 | 1 |  |
| _dormant.deal_products | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.deal_stage_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.decision_criteria | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.6k | 0 |  |
| _dormant.demand_forecasts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.digital_signatures | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.disc_interaction_signals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.6k | 0 |  |
| _dormant.disc_questions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.document_signers | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.email_tracking_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 1 |  |
| _dormant.emotional_anchors | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.6k | 0 |  |
| _dormant.emotional_states | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.6k | 0 |  |
| _dormant.eq_pillar_details | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.feed_comments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.health_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~13.8k | 0 |  |
| _dormant.insights | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~15.1k | 0 |  |
| _dormant.inventory_levels | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | 0 |  |
| _dormant.known_devices | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.kudos | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~130 | 0 |  |
| _dormant.lead_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.lead_routing_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~130 | 0 |  |
| _dormant.life_events | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.login_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.login_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.lux_intelligence | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.metaprogram_analysis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.metaprogram_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.mfa_verification_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.notes | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.notification_preferences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.notifications | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16k | 0 |  |
| _dormant.objection_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.objections_library | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.offer_suggestions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.performance_bets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~130 | 0 |  |
| _dormant.playbook_items | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.playbook_progress | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~100 | ~20 |  |
| _dormant.playbooks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.price_alerts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.price_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.prize_wheel_spins | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.products | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.purchase_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~13.8k | 0 |  |
| _dormant.quote_sync_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.rank_change_notifications | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.rate_limit_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 1 |  |
| _dormant.reauthentication_requests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.rfm_calculations | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.rfm_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.sales_battles | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.sales_goals | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.sales_territories | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.salesperson_badges | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.salesperson_leagues | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.salesperson_xp | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.script_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.security_alert_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.security_alert_settings | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | 2 |  |
| _dormant.sms_verification_codes | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.social_mentions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.7k | 0 |  |
| _dormant.stock_movements | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.supplier_orders | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.supplier_risk_assessments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.tasks | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~13.8k | 0 |  |
| _dormant.team_closers | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | ~30 |  |
| _dormant.teams | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.template_performance | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.territory_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~130 | 0 |  |
| _dormant.time_analysis | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~3.2k | 0 |  |
| _dormant.tournament_matches | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~160 | 0 |  |
| _dormant.tournaments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.trigger_suggestions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~4.6k | 0 |  |
| _dormant.trigger_usage_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.user_roles | 0 | 16.0 KB | 0 B | 16.0 KB | 0 | ~80 | 4 |  |
| _dormant.vak_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.victory_feed | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| _dormant.webauthn_challenges | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.weekly_matchups | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~160 | 0 |  |
| _dormant.whatsapp_kpis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 1 |  |
| _dormant.workflow_action_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.workflow_actions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.workflow_executions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.workflow_rules | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| _dormant.workflow_triggers | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.workflows | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.xp_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 1 |  |
| public._stg_pac_nums | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~60 | 0 |  |
| public.abm_whitespace_opportunities | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~110 | ~40 |  |
| public.access_blocked_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~150 | ~170 |  |
| public.ai_gateway_budget | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | 9 | 0 |  |
| public.ai_recommendation_audit_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.7k | ~20 |  |
| public.ai_recommendation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.7k | 7 |  |
| public.applied_objection_responses | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 6 |  |
| public.asia_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | ~80 |  |
| public.attribution_touchpoints | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~17.8k | 4 |  |
| public.coaching_scorecards | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| public.contact_communication_style | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~9.4k | 0 |  |
| public.contact_preferences_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.7k | 2 |  |
| public.contact_time_analysis_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.7k | 3 |  |
| public.contact_values | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~10.6k | 0 |  |
| public.crm_automation_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.8k | 0 |  |
| public.crm_automation_reprocess_queue | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| public.crm_metric_overrides | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.8k | 0 |  |
| public.cron_secrets | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| public.cs_qbrs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 0 |  |
| public.cs_renewals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~1.2k | 0 |  |
| public.digest_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~110 | 0 |  |
| public.disc_assessments | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~9.9k | 0 |  |
| public.evento_destinos | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~50 | 0 |  |
| public.ficha360_conversation_summaries | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.7k | 0 |  |
| public.follow_up_approvals_v2 | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~17.5k | 1 |  |
| public.guardrail_ml_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~120 | 1 |  |
| public.incoming_webhook_logs | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~110 | 0 |  |
| public.intent_signals | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~27.8k | 0 |  |
| public.interaction_summaries | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~24.3k | 0 |  |
| public.life_events_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~16.7k | 1 |  |
| public.login_attempts | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 1 |  |
| public.marketing_campaign_stats | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~24.3k | 0 |  |
| public.marketing_roi_data | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| public.mcp_tool_calls | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| public.message_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~110 | 4 |  |
| public.nlp_extractions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~130 | 1 |  |
| public.nlp_feedback | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~9.6k | 0 |  |
| public.notification_preferences | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | ~1.5k |  |
| public.objections | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.6k | 0 |  |
| public.password_reset_requests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~100 | 1 |  |
| public.ragas_scores | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~120 | 2 |  |
| public.rapport_score_history | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~11.2k | 0 |  |
| public.reframing_analysis | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~8.4k | 1 |  |
| public.reframing_analysis_audit | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~8.4k | 0 |  |
| public.satisfaction_scores | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~34.1k | 0 |  |
| public.shared_interests | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~30.8k | 0 |  |
| public.sm_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| public.system_config | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~720 | 2 |  |
| public.trigger_templates | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| public.trigger_usage_log | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~7.6k | 0 |  |
| public.whatsapp_sync_cursor | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | 9 | 0 |  |
| public.whatsapp_transcriptions | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| public.xbz_upload_mapping | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| singu_migration._errors | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 4 |  |
| singu_migration._source_schema | 0 | 16.0 KB | 0 B | 8.0 KB | 0 | ~70 | 4 |  |
| _dormant.company_tags | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.contact_tags | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.interaction_participants | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~90 | 0 |  |
| _dormant.sla_configs | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~80 | 0 |  |
| _dormant.supplier_order_items | 0 | 8.0 KB | 0 B | 8.0 KB | 0 | ~70 | 0 |  |
| public.ai_gateway_metrics | 0 | 0 B | 0 B | 0 B | 0 | 0 | 0 |  |


## Índices nunca usados (candidatos a remoção; ignore PK/UNIQUE)

| índice | tabela | tamanho |
|---|---|---|
| idx_companies_cnpj_digitos | public.companies | 1.5 MB |
| idx_company_cnaes_canonico | public.company_cnaes | 16.9 MB |
| idx_company_rfm_scores_segment_id | public.company_rfm_scores | 344.0 KB |
| idx_contacts_last_name_trgm | public.contacts | 344.0 KB |
| idx_cds_embedding | zapp_history.conversation_daily_summaries | 1.6 MB |
| idx_cds_embedding_1024 | zapp_history.conversation_daily_summaries | 1.6 MB |
| idx_ma_embedding | zapp_history.message_audio | 1.6 MB |
| idx_ma_embedding_1024 | zapp_history.message_audio | 1.6 MB |
| idx_me_vector | zapp_history.message_embeddings | 1.6 MB |
| idx_me_vector_1024 | zapp_history.message_embeddings | 1.6 MB |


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
| service_role | ~15.7M | ~320.2M | 20.34 | `WITH pgrst_source AS (UPDATE "public"."companies" SET "cnpj_normalizado_em" = "pgrst_body"."cnpj_normalizado_em" FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "cnpj_normalizado_em" FROM json_to_record(pgrs` |
| service_role | ~15.8M | ~308.6M | 19.56 | `WITH pgrst_source AS (UPDATE "public"."companies" SET "address" = "pgrst_body"."address", "city" = "pgrst_body"."city", "email" = "pgrst_body"."email", "phone" = "pgrst_body"."phone", "state" = "pgrst_body"."state" FROM ` |
| postgres | ~48.9k | ~94.6M | 1936.23 | `SELECT pg_advisory_xact_lock(hashtext($1))` |
| authenticated | ~27.5k | ~39.1M | 1419.05 | `WITH pgrst_source AS ( SELECT "public"."companies"."id", "public"."companies"."nome_crm", "public"."companies"."nome_fantasia", "public"."companies"."razao_social", "public"."companies"."cnpj", "public"."companies"."cnpj` |
| postgres | ~662.3k | ~11M | 16.54 | `SELECT zapp_history.reconcile_nlp_responses()` |
| postgres | ~5.6k | ~6.6M | 1174.37 | `with f as ( -- CTE with sane arg_modes, arg_names, and arg_types. -- All three are always of the same length. -- All three include all args, including OUT and TABLE args. with functions as ( select *, -- proargmodes is n` |
| service_role | ~4.2k | ~6.1M | 1455.42 | `WITH pgrst_source AS (SELECT pgrst_call.pgrst_scalar FROM (SELECT $1 AS json_data) pgrst_payload, LATERAL (SELECT "p_phones" FROM json_to_record(pgrst_payload.json_data) AS _("p_phones" text[]) LIMIT $4) pgrst_body , LAT` |
| postgres | ~5.7k | ~5M | 881.31 | `SELECT tbl.schemaname, tbl.tablename, tbl.quoted_name, tbl.is_table, json_agg(a) as columns FROM ( SELECT n.nspname as schemaname, c.relname as tablename, (quote_ident(n.nspname) \|\| $1 \|\| quote_ident(c.relname)) as quote` |
| authenticated | ~16.5k | ~3.9M | 236.41 | `WITH pgrst_source AS (SELECT "pgrst_call".* FROM "public"."get_overdue_tasks"() pgrst_call) SELECT $3::bigint AS total_result_set, pg_catalog.count(_postgrest_t) AS page_total, coalesce(json_agg(_postgrest_t), $4) AS bod` |
| service_role | ~13.1k | ~3.6M | 274.55 | `WITH pgrst_source AS ( SELECT "public"."companies".* FROM "public"."companies" WHERE "public"."companies"."is_customer" = $1 AND "public"."companies"."deleted_at" IS NULL ORDER BY "public"."companies"."razao_social" ASC ` |
| service_role | ~9.1k | ~3.6M | 392.08 | `WITH pgrst_source AS ( SELECT "public"."companies".*, row_to_json("companies_customers_1".*)::jsonb AS "customers", COALESCE( "companies_contacts_1"."companies_contacts_1", $9) AS "contacts" FROM "public"."companies" LEF` |
| postgres | ~120 | ~3.4M | 29461.80 | `SELECT string_agg( format($1, id, table_name, record_id, action, CASE WHEN old_data IS NULL THEN $2 ELSE quote_literal(old_data::text) \|\|$3 END, CASE WHEN new_data IS NULL THEN $4 ELSE quote_literal(new_data::text) \|\|$5 ` |
| postgres | ~100.9k | ~2.7M | 26.57 | `WITH rows AS ( SELECT ctid FROM net._http_response WHERE created < now() - $1 ORDER BY created LIMIT $2 ) DELETE FROM net._http_response r USING rows WHERE r.ctid = rows.ctid` |
| service_role | ~11.2k | ~2.4M | 211.58 | `WITH pgrst_source AS ( SELECT "public"."companies"."id", "public"."companies"."razao_social", "public"."companies"."nome_fantasia", "public"."companies"."ramo_atividade", "public"."companies"."cnpj", "public"."companies"` |
| service_role | ~64.2M | ~2.1M | 0.03 | `select set_config('?', $1, true), set_config($2, $3, true), set_config('?', $4, true), set_config('?', $5, true), set_config('?', $6, true), set_config('?', $7, true)` |


## Conexões
| usuário | estado | n |
|---|---|---|
| authenticator | idle | 12 |
| pgbouncer | idle | 1 |
| postgres | active | 1 |
| postgres |  | 1 |
| supabase_admin | idle | 2 |
| supabase_admin |  | 1 |
