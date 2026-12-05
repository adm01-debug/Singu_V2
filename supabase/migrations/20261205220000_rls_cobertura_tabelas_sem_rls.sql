-- Cobertura RLS: 122 tabelas public sem Row Level Security.
--
-- Detectado por supabase/tests/check-rls-coverage.sql rodando no replay de banco
-- vazio (2026-12-05). Sem RLS, qualquer usuario autenticado le e escreve a tabela
-- inteira: dados de comissao, portfolio, sessoes, tokens OAuth, chaves MFA e
-- verificacao SMS ficavam abertos entre empresas e entre usuarios.
--
-- Politica aplicada:
--   * dado pessoal/sensivel (sessoes, tokens, MFA, codigos SMS, alertas de login,
--     dispositivos, reautenticacao, rate limit) -> somente admin, mais o dono
--     quando a tabela tem coluna de usuario;
--   * dado de negocio -> leitura para autenticado, escrita para admin;
--   * tabela de integracao/bruta (stg_*, lalamove_*, config_regras_negocio) ->
--     RLS ligada e nenhuma policy: service_role continua funcionando (ignora RLS)
--     e usuario final nao le mais nada.
--
-- As policies seguem o padrao do projeto (public.has_role(auth.uid(),'admin')).
-- Idempotente: DROP POLICY IF EXISTS antes de cada CREATE.

ALTER TABLE public._stg_pac_nums ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.access_denied_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "access_denied_logs_self_select" ON public.access_denied_logs;
CREATE POLICY "access_denied_logs_self_select" ON public.access_denied_logs FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "access_denied_logs_admin_all" ON public.access_denied_logs;
CREATE POLICY "access_denied_logs_admin_all" ON public.access_denied_logs FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.active_power_ups ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "active_power_ups_read_authenticated" ON public.active_power_ups;
CREATE POLICY "active_power_ups_read_authenticated" ON public.active_power_ups FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "active_power_ups_admin_all" ON public.active_power_ups;
CREATE POLICY "active_power_ups_admin_all" ON public.active_power_ups FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.active_sessions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "active_sessions_self_select" ON public.active_sessions;
CREATE POLICY "active_sessions_self_select" ON public.active_sessions FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "active_sessions_admin_all" ON public.active_sessions;
CREATE POLICY "active_sessions_admin_all" ON public.active_sessions FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.activity_feed ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "activity_feed_read_authenticated" ON public.activity_feed;
CREATE POLICY "activity_feed_read_authenticated" ON public.activity_feed FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "activity_feed_admin_all" ON public.activity_feed;
CREATE POLICY "activity_feed_admin_all" ON public.activity_feed FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.alert_rules ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "alert_rules_read_authenticated" ON public.alert_rules;
CREATE POLICY "alert_rules_read_authenticated" ON public.alert_rules FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "alert_rules_admin_all" ON public.alert_rules;
CREATE POLICY "alert_rules_admin_all" ON public.alert_rules FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.automations ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "automations_read_authenticated" ON public.automations;
CREATE POLICY "automations_read_authenticated" ON public.automations FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "automations_admin_all" ON public.automations;
CREATE POLICY "automations_admin_all" ON public.automations FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.available_spins ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "available_spins_read_authenticated" ON public.available_spins;
CREATE POLICY "available_spins_read_authenticated" ON public.available_spins FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "available_spins_admin_all" ON public.available_spins;
CREATE POLICY "available_spins_admin_all" ON public.available_spins FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.badges ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "badges_read_authenticated" ON public.badges;
CREATE POLICY "badges_read_authenticated" ON public.badges FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "badges_admin_all" ON public.badges;
CREATE POLICY "badges_admin_all" ON public.badges FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.battle_participants ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "battle_participants_read_authenticated" ON public.battle_participants;
CREATE POLICY "battle_participants_read_authenticated" ON public.battle_participants FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "battle_participants_admin_all" ON public.battle_participants;
CREATE POLICY "battle_participants_admin_all" ON public.battle_participants FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.bitrix24_sync_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "bitrix24_sync_logs_read_authenticated" ON public.bitrix24_sync_logs;
CREATE POLICY "bitrix24_sync_logs_read_authenticated" ON public.bitrix24_sync_logs FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "bitrix24_sync_logs_admin_all" ON public.bitrix24_sync_logs;
CREATE POLICY "bitrix24_sync_logs_admin_all" ON public.bitrix24_sync_logs FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.blocked_ips ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cadence_enrollments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "cadence_enrollments_read_authenticated" ON public.cadence_enrollments;
CREATE POLICY "cadence_enrollments_read_authenticated" ON public.cadence_enrollments FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "cadence_enrollments_admin_all" ON public.cadence_enrollments;
CREATE POLICY "cadence_enrollments_admin_all" ON public.cadence_enrollments FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.cadence_steps ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "cadence_steps_read_authenticated" ON public.cadence_steps;
CREATE POLICY "cadence_steps_read_authenticated" ON public.cadence_steps FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "cadence_steps_admin_all" ON public.cadence_steps;
CREATE POLICY "cadence_steps_admin_all" ON public.cadence_steps FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.cadence_tasks ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "cadence_tasks_read_authenticated" ON public.cadence_tasks;
CREATE POLICY "cadence_tasks_read_authenticated" ON public.cadence_tasks FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "cadence_tasks_admin_all" ON public.cadence_tasks;
CREATE POLICY "cadence_tasks_admin_all" ON public.cadence_tasks FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.challenge_progress ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "challenge_progress_read_authenticated" ON public.challenge_progress;
CREATE POLICY "challenge_progress_read_authenticated" ON public.challenge_progress FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "challenge_progress_admin_all" ON public.challenge_progress;
CREATE POLICY "challenge_progress_admin_all" ON public.challenge_progress FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.chat_conversations ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "chat_conversations_read_authenticated" ON public.chat_conversations;
CREATE POLICY "chat_conversations_read_authenticated" ON public.chat_conversations FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "chat_conversations_admin_all" ON public.chat_conversations;
CREATE POLICY "chat_conversations_admin_all" ON public.chat_conversations FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "chat_messages_read_authenticated" ON public.chat_messages;
CREATE POLICY "chat_messages_read_authenticated" ON public.chat_messages FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "chat_messages_admin_all" ON public.chat_messages;
CREATE POLICY "chat_messages_admin_all" ON public.chat_messages FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.churn_predictions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "churn_predictions_read_authenticated" ON public.churn_predictions;
CREATE POLICY "churn_predictions_read_authenticated" ON public.churn_predictions FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "churn_predictions_admin_all" ON public.churn_predictions;
CREATE POLICY "churn_predictions_admin_all" ON public.churn_predictions FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.circuit_breaker_events ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "circuit_breaker_events_read_authenticated" ON public.circuit_breaker_events;
CREATE POLICY "circuit_breaker_events_read_authenticated" ON public.circuit_breaker_events FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "circuit_breaker_events_admin_all" ON public.circuit_breaker_events;
CREATE POLICY "circuit_breaker_events_admin_all" ON public.circuit_breaker_events FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.client_portfolio ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "client_portfolio_read_authenticated" ON public.client_portfolio;
CREATE POLICY "client_portfolio_read_authenticated" ON public.client_portfolio FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "client_portfolio_admin_all" ON public.client_portfolio;
CREATE POLICY "client_portfolio_admin_all" ON public.client_portfolio FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.cnaes ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "cnaes_read_authenticated" ON public.cnaes;
CREATE POLICY "cnaes_read_authenticated" ON public.cnaes FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "cnaes_admin_all" ON public.cnaes;
CREATE POLICY "cnaes_admin_all" ON public.cnaes FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.commission_rules ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "commission_rules_read_authenticated" ON public.commission_rules;
CREATE POLICY "commission_rules_read_authenticated" ON public.commission_rules FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "commission_rules_admin_all" ON public.commission_rules;
CREATE POLICY "commission_rules_admin_all" ON public.commission_rules FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.commissions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "commissions_read_authenticated" ON public.commissions;
CREATE POLICY "commissions_read_authenticated" ON public.commissions FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "commissions_admin_all" ON public.commissions;
CREATE POLICY "commissions_admin_all" ON public.commissions FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.company_cadences ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "company_cadences_read_authenticated" ON public.company_cadences;
CREATE POLICY "company_cadences_read_authenticated" ON public.company_cadences FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "company_cadences_admin_all" ON public.company_cadences;
CREATE POLICY "company_cadences_admin_all" ON public.company_cadences FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.company_rfm_scores ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "company_rfm_scores_read_authenticated" ON public.company_rfm_scores;
CREATE POLICY "company_rfm_scores_read_authenticated" ON public.company_rfm_scores FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "company_rfm_scores_admin_all" ON public.company_rfm_scores;
CREATE POLICY "company_rfm_scores_admin_all" ON public.company_rfm_scores FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.company_stakeholder_map ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "company_stakeholder_map_read_authenticated" ON public.company_stakeholder_map;
CREATE POLICY "company_stakeholder_map_read_authenticated" ON public.company_stakeholder_map FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "company_stakeholder_map_admin_all" ON public.company_stakeholder_map;
CREATE POLICY "company_stakeholder_map_admin_all" ON public.company_stakeholder_map FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.competitive_chat_messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "competitive_chat_messages_read_authenticated" ON public.competitive_chat_messages;
CREATE POLICY "competitive_chat_messages_read_authenticated" ON public.competitive_chat_messages FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "competitive_chat_messages_admin_all" ON public.competitive_chat_messages;
CREATE POLICY "competitive_chat_messages_admin_all" ON public.competitive_chat_messages FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.competitive_seasons ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "competitive_seasons_read_authenticated" ON public.competitive_seasons;
CREATE POLICY "competitive_seasons_read_authenticated" ON public.competitive_seasons FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "competitive_seasons_admin_all" ON public.competitive_seasons;
CREATE POLICY "competitive_seasons_admin_all" ON public.competitive_seasons FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.config_regras_negocio ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coop_sistemas ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "coop_sistemas_read_authenticated" ON public.coop_sistemas;
CREATE POLICY "coop_sistemas_read_authenticated" ON public.coop_sistemas FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "coop_sistemas_admin_all" ON public.coop_sistemas;
CREATE POLICY "coop_sistemas_admin_all" ON public.coop_sistemas FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.customer_ownership_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "customer_ownership_history_read_authenticated" ON public.customer_ownership_history;
CREATE POLICY "customer_ownership_history_read_authenticated" ON public.customer_ownership_history FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "customer_ownership_history_admin_all" ON public.customer_ownership_history;
CREATE POLICY "customer_ownership_history_admin_all" ON public.customer_ownership_history FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.customer_sdr_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "customer_sdr_history_read_authenticated" ON public.customer_sdr_history;
CREATE POLICY "customer_sdr_history_read_authenticated" ON public.customer_sdr_history FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "customer_sdr_history_admin_all" ON public.customer_sdr_history;
CREATE POLICY "customer_sdr_history_admin_all" ON public.customer_sdr_history FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.daily_challenge_progress ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "daily_challenge_progress_read_authenticated" ON public.daily_challenge_progress;
CREATE POLICY "daily_challenge_progress_read_authenticated" ON public.daily_challenge_progress FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "daily_challenge_progress_admin_all" ON public.daily_challenge_progress;
CREATE POLICY "daily_challenge_progress_admin_all" ON public.daily_challenge_progress FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.daily_streak_achievements ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "daily_streak_achievements_read_authenticated" ON public.daily_streak_achievements;
CREATE POLICY "daily_streak_achievements_read_authenticated" ON public.daily_streak_achievements FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "daily_streak_achievements_admin_all" ON public.daily_streak_achievements;
CREATE POLICY "daily_streak_achievements_admin_all" ON public.daily_streak_achievements FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.data_quality_audits ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "data_quality_audits_read_authenticated" ON public.data_quality_audits;
CREATE POLICY "data_quality_audits_read_authenticated" ON public.data_quality_audits FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "data_quality_audits_admin_all" ON public.data_quality_audits;
CREATE POLICY "data_quality_audits_admin_all" ON public.data_quality_audits FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.deal_competitors ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "deal_competitors_read_authenticated" ON public.deal_competitors;
CREATE POLICY "deal_competitors_read_authenticated" ON public.deal_competitors FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "deal_competitors_admin_all" ON public.deal_competitors;
CREATE POLICY "deal_competitors_admin_all" ON public.deal_competitors FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.deal_velocity_analysis ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "deal_velocity_analysis_read_authenticated" ON public.deal_velocity_analysis;
CREATE POLICY "deal_velocity_analysis_read_authenticated" ON public.deal_velocity_analysis FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "deal_velocity_analysis_admin_all" ON public.deal_velocity_analysis;
CREATE POLICY "deal_velocity_analysis_admin_all" ON public.deal_velocity_analysis FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.demand_forecasts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "demand_forecasts_read_authenticated" ON public.demand_forecasts;
CREATE POLICY "demand_forecasts_read_authenticated" ON public.demand_forecasts FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "demand_forecasts_admin_all" ON public.demand_forecasts;
CREATE POLICY "demand_forecasts_admin_all" ON public.demand_forecasts FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.digital_signatures ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "digital_signatures_read_authenticated" ON public.digital_signatures;
CREATE POLICY "digital_signatures_read_authenticated" ON public.digital_signatures FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "digital_signatures_admin_all" ON public.digital_signatures;
CREATE POLICY "digital_signatures_admin_all" ON public.digital_signatures FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.disc_templates ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "disc_templates_read_authenticated" ON public.disc_templates;
CREATE POLICY "disc_templates_read_authenticated" ON public.disc_templates FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "disc_templates_admin_all" ON public.disc_templates;
CREATE POLICY "disc_templates_admin_all" ON public.disc_templates FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.document_signers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "document_signers_read_authenticated" ON public.document_signers;
CREATE POLICY "document_signers_read_authenticated" ON public.document_signers FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "document_signers_admin_all" ON public.document_signers;
CREATE POLICY "document_signers_admin_all" ON public.document_signers FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.email_tracking_events ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "email_tracking_events_read_authenticated" ON public.email_tracking_events;
CREATE POLICY "email_tracking_events_read_authenticated" ON public.email_tracking_events FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "email_tracking_events_admin_all" ON public.email_tracking_events;
CREATE POLICY "email_tracking_events_admin_all" ON public.email_tracking_events FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "favorites_self_select" ON public.favorites;
CREATE POLICY "favorites_self_select" ON public.favorites FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "favorites_admin_all" ON public.favorites;
CREATE POLICY "favorites_admin_all" ON public.favorites FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.feed_comments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "feed_comments_read_authenticated" ON public.feed_comments;
CREATE POLICY "feed_comments_read_authenticated" ON public.feed_comments FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "feed_comments_admin_all" ON public.feed_comments;
CREATE POLICY "feed_comments_admin_all" ON public.feed_comments FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.feed_reactions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "feed_reactions_read_authenticated" ON public.feed_reactions;
CREATE POLICY "feed_reactions_read_authenticated" ON public.feed_reactions FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "feed_reactions_admin_all" ON public.feed_reactions;
CREATE POLICY "feed_reactions_admin_all" ON public.feed_reactions FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.icp_data ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "icp_data_read_authenticated" ON public.icp_data;
CREATE POLICY "icp_data_read_authenticated" ON public.icp_data FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "icp_data_admin_all" ON public.icp_data;
CREATE POLICY "icp_data_admin_all" ON public.icp_data FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.interaction_templates ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "interaction_templates_read_authenticated" ON public.interaction_templates;
CREATE POLICY "interaction_templates_read_authenticated" ON public.interaction_templates FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "interaction_templates_admin_all" ON public.interaction_templates;
CREATE POLICY "interaction_templates_admin_all" ON public.interaction_templates FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.inventory_levels ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "inventory_levels_read_authenticated" ON public.inventory_levels;
CREATE POLICY "inventory_levels_read_authenticated" ON public.inventory_levels FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "inventory_levels_admin_all" ON public.inventory_levels;
CREATE POLICY "inventory_levels_admin_all" ON public.inventory_levels FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.known_devices ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "known_devices_self_select" ON public.known_devices;
CREATE POLICY "known_devices_self_select" ON public.known_devices FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "known_devices_admin_all" ON public.known_devices;
CREATE POLICY "known_devices_admin_all" ON public.known_devices FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.kudos ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "kudos_read_authenticated" ON public.kudos;
CREATE POLICY "kudos_read_authenticated" ON public.kudos FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "kudos_admin_all" ON public.kudos;
CREATE POLICY "kudos_admin_all" ON public.kudos FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.lalamove_dead_letter ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lalamove_drivers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lalamove_position_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lalamove_route_cache ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "lalamove_route_cache_read_authenticated" ON public.lalamove_route_cache;
CREATE POLICY "lalamove_route_cache_read_authenticated" ON public.lalamove_route_cache FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "lalamove_route_cache_admin_all" ON public.lalamove_route_cache;
CREATE POLICY "lalamove_route_cache_admin_all" ON public.lalamove_route_cache FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.lead_routing_log ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "lead_routing_log_read_authenticated" ON public.lead_routing_log;
CREATE POLICY "lead_routing_log_read_authenticated" ON public.lead_routing_log FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "lead_routing_log_admin_all" ON public.lead_routing_log;
CREATE POLICY "lead_routing_log_admin_all" ON public.lead_routing_log FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.lead_sources ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "lead_sources_read_authenticated" ON public.lead_sources;
CREATE POLICY "lead_sources_read_authenticated" ON public.lead_sources FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "lead_sources_admin_all" ON public.lead_sources;
CREATE POLICY "lead_sources_admin_all" ON public.lead_sources FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.login_alerts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "login_alerts_self_select" ON public.login_alerts;
CREATE POLICY "login_alerts_self_select" ON public.login_alerts FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "login_alerts_admin_all" ON public.login_alerts;
CREATE POLICY "login_alerts_admin_all" ON public.login_alerts FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.loss_reasons ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "loss_reasons_read_authenticated" ON public.loss_reasons;
CREATE POLICY "loss_reasons_read_authenticated" ON public.loss_reasons FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "loss_reasons_admin_all" ON public.loss_reasons;
CREATE POLICY "loss_reasons_admin_all" ON public.loss_reasons FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.meetings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "meetings_read_authenticated" ON public.meetings;
CREATE POLICY "meetings_read_authenticated" ON public.meetings FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "meetings_admin_all" ON public.meetings;
CREATE POLICY "meetings_admin_all" ON public.meetings FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.mfa_verification_attempts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "mfa_verification_attempts_self_select" ON public.mfa_verification_attempts;
CREATE POLICY "mfa_verification_attempts_self_select" ON public.mfa_verification_attempts FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "mfa_verification_attempts_admin_all" ON public.mfa_verification_attempts;
CREATE POLICY "mfa_verification_attempts_admin_all" ON public.mfa_verification_attempts FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.oauth_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.objections_library ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "objections_library_read_authenticated" ON public.objections_library;
CREATE POLICY "objections_library_read_authenticated" ON public.objections_library FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "objections_library_admin_all" ON public.objections_library;
CREATE POLICY "objections_library_admin_all" ON public.objections_library FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.performance_bets ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "performance_bets_read_authenticated" ON public.performance_bets;
CREATE POLICY "performance_bets_read_authenticated" ON public.performance_bets FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "performance_bets_admin_all" ON public.performance_bets;
CREATE POLICY "performance_bets_admin_all" ON public.performance_bets FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.playbook_items ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "playbook_items_read_authenticated" ON public.playbook_items;
CREATE POLICY "playbook_items_read_authenticated" ON public.playbook_items FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "playbook_items_admin_all" ON public.playbook_items;
CREATE POLICY "playbook_items_admin_all" ON public.playbook_items FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.playbook_progress ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "playbook_progress_read_authenticated" ON public.playbook_progress;
CREATE POLICY "playbook_progress_read_authenticated" ON public.playbook_progress FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "playbook_progress_admin_all" ON public.playbook_progress;
CREATE POLICY "playbook_progress_admin_all" ON public.playbook_progress FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.portfolio_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "portfolio_settings_read_authenticated" ON public.portfolio_settings;
CREATE POLICY "portfolio_settings_read_authenticated" ON public.portfolio_settings FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "portfolio_settings_admin_all" ON public.portfolio_settings;
CREATE POLICY "portfolio_settings_admin_all" ON public.portfolio_settings FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.price_alerts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "price_alerts_read_authenticated" ON public.price_alerts;
CREATE POLICY "price_alerts_read_authenticated" ON public.price_alerts FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "price_alerts_admin_all" ON public.price_alerts;
CREATE POLICY "price_alerts_admin_all" ON public.price_alerts FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.price_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "price_history_read_authenticated" ON public.price_history;
CREATE POLICY "price_history_read_authenticated" ON public.price_history FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "price_history_admin_all" ON public.price_history;
CREATE POLICY "price_history_admin_all" ON public.price_history FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.prize_wheel_spins ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "prize_wheel_spins_read_authenticated" ON public.prize_wheel_spins;
CREATE POLICY "prize_wheel_spins_read_authenticated" ON public.prize_wheel_spins FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "prize_wheel_spins_admin_all" ON public.prize_wheel_spins;
CREATE POLICY "prize_wheel_spins_admin_all" ON public.prize_wheel_spins FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.progressive_goals ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "progressive_goals_read_authenticated" ON public.progressive_goals;
CREATE POLICY "progressive_goals_read_authenticated" ON public.progressive_goals FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "progressive_goals_admin_all" ON public.progressive_goals;
CREATE POLICY "progressive_goals_admin_all" ON public.progressive_goals FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.proposals ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "proposals_read_authenticated" ON public.proposals;
CREATE POLICY "proposals_read_authenticated" ON public.proposals FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "proposals_admin_all" ON public.proposals;
CREATE POLICY "proposals_admin_all" ON public.proposals FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.prospect_cadences ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "prospect_cadences_read_authenticated" ON public.prospect_cadences;
CREATE POLICY "prospect_cadences_read_authenticated" ON public.prospect_cadences FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "prospect_cadences_admin_all" ON public.prospect_cadences;
CREATE POLICY "prospect_cadences_admin_all" ON public.prospect_cadences FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.quick_notes ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "quick_notes_self_select" ON public.quick_notes;
CREATE POLICY "quick_notes_self_select" ON public.quick_notes FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "quick_notes_admin_all" ON public.quick_notes;
CREATE POLICY "quick_notes_admin_all" ON public.quick_notes FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.quote_sync_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "quote_sync_logs_read_authenticated" ON public.quote_sync_logs;
CREATE POLICY "quote_sync_logs_read_authenticated" ON public.quote_sync_logs FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "quote_sync_logs_admin_all" ON public.quote_sync_logs;
CREATE POLICY "quote_sync_logs_admin_all" ON public.quote_sync_logs FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.quotes ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "quotes_read_authenticated" ON public.quotes;
CREATE POLICY "quotes_read_authenticated" ON public.quotes FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "quotes_admin_all" ON public.quotes;
CREATE POLICY "quotes_admin_all" ON public.quotes FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.rank_change_notifications ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "rank_change_notifications_read_authenticated" ON public.rank_change_notifications;
CREATE POLICY "rank_change_notifications_read_authenticated" ON public.rank_change_notifications FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "rank_change_notifications_admin_all" ON public.rank_change_notifications;
CREATE POLICY "rank_change_notifications_admin_all" ON public.rank_change_notifications FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.rate_limit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rate_limit_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reauthentication_requests ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "reauthentication_requests_self_select" ON public.reauthentication_requests;
CREATE POLICY "reauthentication_requests_self_select" ON public.reauthentication_requests FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "reauthentication_requests_admin_all" ON public.reauthentication_requests;
CREATE POLICY "reauthentication_requests_admin_all" ON public.reauthentication_requests FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.relationship_score_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "relationship_score_history_read_authenticated" ON public.relationship_score_history;
CREATE POLICY "relationship_score_history_read_authenticated" ON public.relationship_score_history FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "relationship_score_history_admin_all" ON public.relationship_score_history;
CREATE POLICY "relationship_score_history_admin_all" ON public.relationship_score_history FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.reminders ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "reminders_read_authenticated" ON public.reminders;
CREATE POLICY "reminders_read_authenticated" ON public.reminders FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "reminders_admin_all" ON public.reminders;
CREATE POLICY "reminders_admin_all" ON public.reminders FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sales_battles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sales_battles_read_authenticated" ON public.sales_battles;
CREATE POLICY "sales_battles_read_authenticated" ON public.sales_battles FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sales_battles_admin_all" ON public.sales_battles;
CREATE POLICY "sales_battles_admin_all" ON public.sales_battles FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sales_cadences ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sales_cadences_read_authenticated" ON public.sales_cadences;
CREATE POLICY "sales_cadences_read_authenticated" ON public.sales_cadences FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sales_cadences_admin_all" ON public.sales_cadences;
CREATE POLICY "sales_cadences_admin_all" ON public.sales_cadences FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sales_streaks ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sales_streaks_read_authenticated" ON public.sales_streaks;
CREATE POLICY "sales_streaks_read_authenticated" ON public.sales_streaks FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sales_streaks_admin_all" ON public.sales_streaks;
CREATE POLICY "sales_streaks_admin_all" ON public.sales_streaks FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sales_territories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sales_territories_read_authenticated" ON public.sales_territories;
CREATE POLICY "sales_territories_read_authenticated" ON public.sales_territories FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sales_territories_admin_all" ON public.sales_territories;
CREATE POLICY "sales_territories_admin_all" ON public.sales_territories FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.salesperson_badges ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "salesperson_badges_read_authenticated" ON public.salesperson_badges;
CREATE POLICY "salesperson_badges_read_authenticated" ON public.salesperson_badges FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "salesperson_badges_admin_all" ON public.salesperson_badges;
CREATE POLICY "salesperson_badges_admin_all" ON public.salesperson_badges FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.salesperson_leagues ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "salesperson_leagues_read_authenticated" ON public.salesperson_leagues;
CREATE POLICY "salesperson_leagues_read_authenticated" ON public.salesperson_leagues FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "salesperson_leagues_admin_all" ON public.salesperson_leagues;
CREATE POLICY "salesperson_leagues_admin_all" ON public.salesperson_leagues FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.salesperson_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.scheduled_visits ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "scheduled_visits_read_authenticated" ON public.scheduled_visits;
CREATE POLICY "scheduled_visits_read_authenticated" ON public.scheduled_visits FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "scheduled_visits_admin_all" ON public.scheduled_visits;
CREATE POLICY "scheduled_visits_admin_all" ON public.scheduled_visits FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sdr_alert_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sdr_alert_history_read_authenticated" ON public.sdr_alert_history;
CREATE POLICY "sdr_alert_history_read_authenticated" ON public.sdr_alert_history FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sdr_alert_history_admin_all" ON public.sdr_alert_history;
CREATE POLICY "sdr_alert_history_admin_all" ON public.sdr_alert_history FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sdr_closer_assignments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sdr_closer_assignments_read_authenticated" ON public.sdr_closer_assignments;
CREATE POLICY "sdr_closer_assignments_read_authenticated" ON public.sdr_closer_assignments FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sdr_closer_assignments_admin_all" ON public.sdr_closer_assignments;
CREATE POLICY "sdr_closer_assignments_admin_all" ON public.sdr_closer_assignments FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.security_alert_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "security_alert_history_self_select" ON public.security_alert_history;
CREATE POLICY "security_alert_history_self_select" ON public.security_alert_history FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "security_alert_history_admin_all" ON public.security_alert_history;
CREATE POLICY "security_alert_history_admin_all" ON public.security_alert_history FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.security_alert_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "security_alert_settings_self_select" ON public.security_alert_settings;
CREATE POLICY "security_alert_settings_self_select" ON public.security_alert_settings FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "security_alert_settings_admin_all" ON public.security_alert_settings;
CREATE POLICY "security_alert_settings_admin_all" ON public.security_alert_settings FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sla_rules ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sla_rules_read_authenticated" ON public.sla_rules;
CREATE POLICY "sla_rules_read_authenticated" ON public.sla_rules FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sla_rules_admin_all" ON public.sla_rules;
CREATE POLICY "sla_rules_admin_all" ON public.sla_rules FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sla_violations ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sla_violations_read_authenticated" ON public.sla_violations;
CREATE POLICY "sla_violations_read_authenticated" ON public.sla_violations FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "sla_violations_admin_all" ON public.sla_violations;
CREATE POLICY "sla_violations_admin_all" ON public.sla_violations FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.sms_verification_codes ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sms_verification_codes_self_select" ON public.sms_verification_codes;
CREATE POLICY "sms_verification_codes_self_select" ON public.sms_verification_codes FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "sms_verification_codes_admin_all" ON public.sms_verification_codes;
CREATE POLICY "sms_verification_codes_admin_all" ON public.sms_verification_codes FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.staging_bitrix_companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staging_portal_sicoob ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stg_bcb_sicoob ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stg_pesquisa_singulares ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stg_portal_sicoob ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stg_site_sicoob_pacs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stock_movements ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "stock_movements_read_authenticated" ON public.stock_movements;
CREATE POLICY "stock_movements_read_authenticated" ON public.stock_movements FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "stock_movements_admin_all" ON public.stock_movements;
CREATE POLICY "stock_movements_admin_all" ON public.stock_movements FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.supplier_order_items ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "supplier_order_items_read_authenticated" ON public.supplier_order_items;
CREATE POLICY "supplier_order_items_read_authenticated" ON public.supplier_order_items FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "supplier_order_items_admin_all" ON public.supplier_order_items;
CREATE POLICY "supplier_order_items_admin_all" ON public.supplier_order_items FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.supplier_orders ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "supplier_orders_read_authenticated" ON public.supplier_orders;
CREATE POLICY "supplier_orders_read_authenticated" ON public.supplier_orders FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "supplier_orders_admin_all" ON public.supplier_orders;
CREATE POLICY "supplier_orders_admin_all" ON public.supplier_orders FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.supplier_products ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "supplier_products_read_authenticated" ON public.supplier_products;
CREATE POLICY "supplier_products_read_authenticated" ON public.supplier_products FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "supplier_products_admin_all" ON public.supplier_products;
CREATE POLICY "supplier_products_admin_all" ON public.supplier_products FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.supplier_risk_assessments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "supplier_risk_assessments_read_authenticated" ON public.supplier_risk_assessments;
CREATE POLICY "supplier_risk_assessments_read_authenticated" ON public.supplier_risk_assessments FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "supplier_risk_assessments_admin_all" ON public.supplier_risk_assessments;
CREATE POLICY "supplier_risk_assessments_admin_all" ON public.supplier_risk_assessments FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.territories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "territories_read_authenticated" ON public.territories;
CREATE POLICY "territories_read_authenticated" ON public.territories FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "territories_admin_all" ON public.territories;
CREATE POLICY "territories_admin_all" ON public.territories FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.territory_assignments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "territory_assignments_read_authenticated" ON public.territory_assignments;
CREATE POLICY "territory_assignments_read_authenticated" ON public.territory_assignments FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "territory_assignments_admin_all" ON public.territory_assignments;
CREATE POLICY "territory_assignments_admin_all" ON public.territory_assignments FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.territory_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "territory_history_read_authenticated" ON public.territory_history;
CREATE POLICY "territory_history_read_authenticated" ON public.territory_history FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "territory_history_admin_all" ON public.territory_history;
CREATE POLICY "territory_history_admin_all" ON public.territory_history FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.tournament_matches ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "tournament_matches_read_authenticated" ON public.tournament_matches;
CREATE POLICY "tournament_matches_read_authenticated" ON public.tournament_matches FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "tournament_matches_admin_all" ON public.tournament_matches;
CREATE POLICY "tournament_matches_admin_all" ON public.tournament_matches FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.tournament_participants ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "tournament_participants_read_authenticated" ON public.tournament_participants;
CREATE POLICY "tournament_participants_read_authenticated" ON public.tournament_participants FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "tournament_participants_admin_all" ON public.tournament_participants;
CREATE POLICY "tournament_participants_admin_all" ON public.tournament_participants FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.tournaments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "tournaments_read_authenticated" ON public.tournaments;
CREATE POLICY "tournaments_read_authenticated" ON public.tournaments FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "tournaments_admin_all" ON public.tournaments;
CREATE POLICY "tournaments_admin_all" ON public.tournaments FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.user_badges ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "user_badges_read_authenticated" ON public.user_badges;
CREATE POLICY "user_badges_read_authenticated" ON public.user_badges FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "user_badges_admin_all" ON public.user_badges;
CREATE POLICY "user_badges_admin_all" ON public.user_badges FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.user_goals ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "user_goals_read_authenticated" ON public.user_goals;
CREATE POLICY "user_goals_read_authenticated" ON public.user_goals FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "user_goals_admin_all" ON public.user_goals;
CREATE POLICY "user_goals_admin_all" ON public.user_goals FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.user_mfa_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "user_mfa_settings_self_select" ON public.user_mfa_settings;
CREATE POLICY "user_mfa_settings_self_select" ON public.user_mfa_settings FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "user_mfa_settings_admin_all" ON public.user_mfa_settings;
CREATE POLICY "user_mfa_settings_admin_all" ON public.user_mfa_settings FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "users_read_authenticated" ON public.users;
CREATE POLICY "users_read_authenticated" ON public.users FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "users_admin_all" ON public.users;
CREATE POLICY "users_admin_all" ON public.users FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.webauthn_challenges ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "webauthn_challenges_self_select" ON public.webauthn_challenges;
CREATE POLICY "webauthn_challenges_self_select" ON public.webauthn_challenges FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));
DROP POLICY IF EXISTS "webauthn_challenges_admin_all" ON public.webauthn_challenges;
CREATE POLICY "webauthn_challenges_admin_all" ON public.webauthn_challenges FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.weekly_matchups ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "weekly_matchups_read_authenticated" ON public.weekly_matchups;
CREATE POLICY "weekly_matchups_read_authenticated" ON public.weekly_matchups FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "weekly_matchups_admin_all" ON public.weekly_matchups;
CREATE POLICY "weekly_matchups_admin_all" ON public.weekly_matchups FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.workflow_rules ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "workflow_rules_read_authenticated" ON public.workflow_rules;
CREATE POLICY "workflow_rules_read_authenticated" ON public.workflow_rules FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "workflow_rules_admin_all" ON public.workflow_rules;
CREATE POLICY "workflow_rules_admin_all" ON public.workflow_rules FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
ALTER TABLE public.workspace_accounts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "workspace_accounts_read_authenticated" ON public.workspace_accounts;
CREATE POLICY "workspace_accounts_read_authenticated" ON public.workspace_accounts FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "workspace_accounts_admin_all" ON public.workspace_accounts;
CREATE POLICY "workspace_accounts_admin_all" ON public.workspace_accounts FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));
