-- Recupera GRANT de EXECUTE que existem em producao e o replay perdia.
--
-- Comparacao por assinatura (proname + argumentos de identidade) e por papel, ignorando o
-- dono do objeto (postgres em producao, supabase_admin no replay). Sem estes grants, banco
-- reconstruido recusa chamadas que hoje funcionam (as buyer_* por token na pagina publica,
-- as fn_carrier_*/fn_avaliar_* do painel de transportadora e fornecedor, e outras).
--
-- Nao altera producao (os grants ja existem la). Idempotente: repetir GRANT nao tem efeito.

GRANT EXECUTE ON FUNCTION public.buyer_add_comment(_token text, _body text, _label text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.buyer_toggle_milestone(_token text, _milestone_id uuid, _done boolean, _label text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.calculate_relationship_metrics_for_contact(p_contact_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.calculate_relationship_metrics_internal(v_contact_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_contact_health_alerts() TO authenticated;
GRANT EXECUTE ON FUNCTION public.coop003_exec(p_data text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.deactivate_social_media(p_entity_type character varying, p_entity_id uuid, p_plataforma social_media_platform) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_avaliar_carrier(p_carrier_id uuid, p_avaliador_id integer, p_nota_pontualidade integer, p_nota_conservacao integer, p_nota_preco_frete integer, p_nota_rastreamento integer, p_nota_cobertura integer, p_referencia text, p_comentario text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_avaliar_fornecedor(p_supplier_id uuid, p_avaliador_id integer, p_nota_preco integer, p_nota_prazo integer, p_nota_qualidade integer, p_nota_entrega integer, p_referencia text, p_comentario text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_buscar_carriers(p_termo text, p_homologado boolean, p_segment_code text, p_estado text, p_limit integer, p_offset integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_buscar_fornecedores(p_termo text, p_homologado boolean, p_segment_code text, p_estado text, p_limit integer, p_offset integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_carrier_bulk_recalc() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_carrier_cron_endpoint() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_carrier_daily_check() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_carrier_stats(p_carrier_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_check_carrier_homologation_expiry() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_check_carrier_score_alerts() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_check_supplier_homologation_expiry() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_check_supplier_score_alerts() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_cron_daily_endpoint() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_homologar_carrier(p_carrier_id uuid, p_avaliador_id integer, p_status text, p_criterios jsonb, p_observacoes text, p_motivo_reprovacao text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_homologar_fornecedor(p_supplier_id uuid, p_avaliador_id integer, p_status text, p_criterios jsonb, p_observacoes text, p_motivo_reprovacao text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_recalcular_carrier_score(p_carrier_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_recalcular_supplier_score(p_supplier_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_supplier_bulk_recalc() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_supplier_cron_endpoint() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_supplier_daily_check() TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_supplier_stats(p_supplier_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_suspend_carrier(p_carrier_id uuid, p_avaliador_id integer, p_motivo text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.fn_suspend_supplier(p_supplier_id uuid, p_avaliador_id integer, p_motivo text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_buyer_document_path(_token text, _document_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_company_social_media(p_company_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_contact_social_media(p_contact_id uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_dashboard_data() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_deal_room_by_token(_token text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_health_check() TO authenticated;
GRANT EXECUTE ON FUNCTION public.increment_form_view(_slug text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.increment_magnet_view(_slug text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.record_buyer_view(_token text, _label text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_public_form(_slug text, _data jsonb, _utms jsonb, _page_url text, _user_agent text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.track_magnet_download(_slug text, _email text, _name text, _utms jsonb) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.upsert_company_email(p_company_id uuid, p_email character varying, p_email_type email_type, p_is_primary boolean, p_fonte character varying, p_observacao text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_company_phone(p_company_id uuid, p_numero character varying, p_phone_type phone_type, p_is_primary boolean, p_is_whatsapp boolean, p_fonte character varying, p_contexto character varying, p_observacao text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_company_social_media(p_company_id uuid, p_plataforma social_media_platform, p_handle character varying, p_url character varying, p_nome_perfil character varying, p_is_verified boolean, p_observacoes text, p_updated_by uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_contact_email(p_contact_id uuid, p_email character varying, p_email_type email_type, p_is_primary boolean, p_fonte character varying, p_observacao text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_contact_phone(p_contact_id uuid, p_numero character varying, p_phone_type phone_type, p_is_primary boolean, p_is_whatsapp boolean, p_fonte character varying, p_observacao text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.upsert_contact_social_media(p_contact_id uuid, p_plataforma social_media_platform, p_handle character varying, p_url character varying, p_nome_perfil character varying, p_is_verified boolean, p_observacoes text, p_updated_by uuid) TO authenticated;
