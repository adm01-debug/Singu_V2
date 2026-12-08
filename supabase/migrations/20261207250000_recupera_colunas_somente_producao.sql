-- Recupera colunas que existem em producao mas nao nascem de nenhuma migration do repo.
--
-- Medicao de 2026-12-08 (replay completo x projeto pgxfvjmuubtbowutlide):
--   29 tabelas comuns, 182 colunas presentes em producao e ausentes do replay.
-- Nenhuma delas e NOT NULL sem default, entao o ADD COLUMN e seguro em tabela com linhas.
--
-- Por que importa: src/integrations/supabase/types.ts (gerado a partir de producao) declara
-- essas colunas e o app as usa; um ambiente criado do zero pelo repo fica sem elas e o
-- typecheck passa mesmo assim, porque os tipos vem do banco real, nao das migrations.
-- O sentido e sempre aditivo: IF NOT EXISTS + o mesmo tipo/default/NOT NULL de producao,
-- logo em producao a migration e no-op.
--
-- Fonte: pg_attribute/pg_attrdef de pgxfvjmuubtbowutlide em 2026-12-08.

-- public._stg_pac_nums (1 colunas)
ALTER TABLE public._stg_pac_nums ADD COLUMN IF NOT EXISTS "id" uuid;

-- public.automation_logs (1 colunas)
ALTER TABLE public.automation_logs ADD COLUMN IF NOT EXISTS "automation_id" uuid;

-- public.competitors (5 colunas)
ALTER TABLE public.competitors ADD COLUMN IF NOT EXISTS "description" text;
ALTER TABLE public.competitors ADD COLUMN IF NOT EXISTS "is_active" boolean DEFAULT true;
ALTER TABLE public.competitors ADD COLUMN IF NOT EXISTS "market_share_pct" numeric(5,2);
ALTER TABLE public.competitors ADD COLUMN IF NOT EXISTS "metadata" jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.competitors ADD COLUMN IF NOT EXISTS "price_level" text;

-- public.custom_field_values (5 colunas)
ALTER TABLE public.custom_field_values ADD COLUMN IF NOT EXISTS "value_boolean" boolean;
ALTER TABLE public.custom_field_values ADD COLUMN IF NOT EXISTS "value_date" date;
ALTER TABLE public.custom_field_values ADD COLUMN IF NOT EXISTS "value_json" jsonb;
ALTER TABLE public.custom_field_values ADD COLUMN IF NOT EXISTS "value_number" numeric;
ALTER TABLE public.custom_field_values ADD COLUMN IF NOT EXISTS "value_text" text;

-- public.custom_fields (2 colunas)
ALTER TABLE public.custom_fields ADD COLUMN IF NOT EXISTS "is_active" boolean DEFAULT true;
ALTER TABLE public.custom_fields ADD COLUMN IF NOT EXISTS "options" jsonb DEFAULT '[]'::jsonb;

-- public.deals (7 colunas)
ALTER TABLE public.deals ADD COLUMN IF NOT EXISTS "loss_reason_id" uuid;
ALTER TABLE public.deals ADD COLUMN IF NOT EXISTS "metadata" jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.deals ADD COLUMN IF NOT EXISTS "motivo_perda" text;
ALTER TABLE public.deals ADD COLUMN IF NOT EXISTS "notas" text;
ALTER TABLE public.deals ADD COLUMN IF NOT EXISTS "previsao_fechamento" date;
ALTER TABLE public.deals ADD COLUMN IF NOT EXISTS "probabilidade" integer DEFAULT 50;
ALTER TABLE public.deals ADD COLUMN IF NOT EXISTS "titulo" text;

-- public.disc_profile_config (25 colunas)
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "closing_techniques_pt" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "color" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "communication_style_pt" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "communication_tips" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "communication_tips_pt" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "description" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "description_pt" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "effective_triggers" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "effective_triggers_pt" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "fears" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "fears_pt" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "is_active" boolean DEFAULT true;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "keywords_to_avoid" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "keywords_to_use" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "motivators" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "motivators_pt" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "name_pt" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "objection_handling_pt" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "sales_approach" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "sales_approach_pt" text;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "sort_order" integer DEFAULT 0;
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "strengths" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "strengths_pt" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "weaknesses" text[] DEFAULT '{}'::text[];
ALTER TABLE public.disc_profile_config ADD COLUMN IF NOT EXISTS "weaknesses_pt" text[] DEFAULT '{}'::text[];

-- public.documents (2 colunas)
ALTER TABLE public.documents ADD COLUMN IF NOT EXISTS "file_name" text;
ALTER TABLE public.documents ADD COLUMN IF NOT EXISTS "file_type" text DEFAULT 'document'::text;

-- public.email_logs (6 colunas)
ALTER TABLE public.email_logs ADD COLUMN IF NOT EXISTS "body_preview" text;
ALTER TABLE public.email_logs ADD COLUMN IF NOT EXISTS "clicked_at" timestamp with time zone;
ALTER TABLE public.email_logs ADD COLUMN IF NOT EXISTS "company_id" uuid;
ALTER TABLE public.email_logs ADD COLUMN IF NOT EXISTS "contact_id" uuid;
ALTER TABLE public.email_logs ADD COLUMN IF NOT EXISTS "direction" text;
ALTER TABLE public.email_logs ADD COLUMN IF NOT EXISTS "opened_at" timestamp with time zone;

-- public.follow_up_approvals_v2 (1 colunas)
ALTER TABLE public.follow_up_approvals_v2 ADD COLUMN IF NOT EXISTS "scheduled_at" timestamp with time zone;

-- public.interactions (1 colunas)
ALTER TABLE public.interactions ADD COLUMN IF NOT EXISTS "updated_at" timestamp with time zone DEFAULT now();

-- public.lead_routing_rules (3 colunas)
ALTER TABLE public.lead_routing_rules ADD COLUMN IF NOT EXISTS "assignment_count" integer DEFAULT 0;
ALTER TABLE public.lead_routing_rules ADD COLUMN IF NOT EXISTS "last_matched_at" timestamp with time zone;
ALTER TABLE public.lead_routing_rules ADD COLUMN IF NOT EXISTS "match_count" integer DEFAULT 0;

-- public.lead_score_config (5 colunas)
ALTER TABLE public.lead_score_config ADD COLUMN IF NOT EXISTS "custom_factors" jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.lead_score_config ADD COLUMN IF NOT EXISTS "last_recalculated_at" timestamp with time zone;
ALTER TABLE public.lead_score_config ADD COLUMN IF NOT EXISTS "threshold_hot" integer DEFAULT 60;
ALTER TABLE public.lead_score_config ADD COLUMN IF NOT EXISTS "threshold_on_fire" integer DEFAULT 85;
ALTER TABLE public.lead_score_config ADD COLUMN IF NOT EXISTS "threshold_warm" integer DEFAULT 30;

-- public.lead_score_history (5 colunas)
ALTER TABLE public.lead_score_history ADD COLUMN IF NOT EXISTS "behavior_score" integer;
ALTER TABLE public.lead_score_history ADD COLUMN IF NOT EXISTS "created_at" timestamp with time zone DEFAULT now();
ALTER TABLE public.lead_score_history ADD COLUMN IF NOT EXISTS "factors" jsonb DEFAULT '{}'::jsonb;
ALTER TABLE public.lead_score_history ADD COLUMN IF NOT EXISTS "lead_score" integer;
ALTER TABLE public.lead_score_history ADD COLUMN IF NOT EXISTS "score_date" date DEFAULT CURRENT_DATE;

-- public.notifications (4 colunas)
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS "entity_id" uuid;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS "entity_type" text;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS "is_read" boolean DEFAULT false;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS "read_at" timestamp with time zone;

-- public.offer_suggestions (1 colunas)
ALTER TABLE public.offer_suggestions ADD COLUMN IF NOT EXISTS "updated_at" timestamp with time zone DEFAULT now();

-- public.pipeline_stages (10 colunas)
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "campos_obrigatorios" jsonb DEFAULT '[]'::jsonb;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "cor" character varying(7) DEFAULT '#3498db'::character varying;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "descricao" text;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "is_initial" boolean DEFAULT false;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "is_lost" boolean DEFAULT false;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "is_won" boolean DEFAULT false;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "nome" character varying(100);
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "ordem" integer;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "probabilidade" integer DEFAULT 0;
ALTER TABLE public.pipeline_stages ADD COLUMN IF NOT EXISTS "sla_horas" integer;

-- public.pipelines (8 colunas)
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "created_by" uuid;
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "descricao" text;
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "is_active" boolean DEFAULT true;
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "nome" character varying(100);
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "ordem" integer DEFAULT 0;
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "permite_multiplos_deals" boolean DEFAULT true;
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "tipo" character varying(50) DEFAULT 'vendas'::character varying;
ALTER TABLE public.pipelines ADD COLUMN IF NOT EXISTS "valor_meta_mensal" numeric(15,2);

-- public.purchase_history (5 colunas)
ALTER TABLE public.purchase_history ADD COLUMN IF NOT EXISTS "company_id" uuid;
ALTER TABLE public.purchase_history ADD COLUMN IF NOT EXISTS "currency" text DEFAULT 'BRL'::text;
ALTER TABLE public.purchase_history ADD COLUMN IF NOT EXISTS "external_reference" text;
ALTER TABLE public.purchase_history ADD COLUMN IF NOT EXISTS "metadata" jsonb;
ALTER TABLE public.purchase_history ADD COLUMN IF NOT EXISTS "quantity" integer DEFAULT 1;

-- public.rfm_segment_config (10 colunas)
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "communication_channels" text[] DEFAULT '{}'::text[];
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "communication_frequency" text;
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "description_pt" text;
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "effective_triggers" text[] DEFAULT '{}'::text[];
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "is_active" boolean DEFAULT true;
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "name" text;
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "name_pt" text;
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "offer_types" text[] DEFAULT '{}'::text[];
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "recommended_actions_pt" text[] DEFAULT '{}'::text[];
ALTER TABLE public.rfm_segment_config ADD COLUMN IF NOT EXISTS "segment_code" text;

-- public.sales_goals (6 colunas)
ALTER TABLE public.sales_goals ADD COLUMN IF NOT EXISTS "current_value" integer DEFAULT 0;
ALTER TABLE public.sales_goals ADD COLUMN IF NOT EXISTS "goal_type" text;
ALTER TABLE public.sales_goals ADD COLUMN IF NOT EXISTS "period_end" date;
ALTER TABLE public.sales_goals ADD COLUMN IF NOT EXISTS "period_start" date;
ALTER TABLE public.sales_goals ADD COLUMN IF NOT EXISTS "target_value" integer;
ALTER TABLE public.sales_goals ADD COLUMN IF NOT EXISTS "updated_at" timestamp with time zone DEFAULT now();

-- public.tasks (6 colunas)
ALTER TABLE public.tasks ADD COLUMN IF NOT EXISTS "company_id" uuid;
ALTER TABLE public.tasks ADD COLUMN IF NOT EXISTS "deal_id" uuid;
ALTER TABLE public.tasks ADD COLUMN IF NOT EXISTS "due_time" time without time zone;
ALTER TABLE public.tasks ADD COLUMN IF NOT EXISTS "parent_task_id" uuid;
ALTER TABLE public.tasks ADD COLUMN IF NOT EXISTS "recurrence" text;
ALTER TABLE public.tasks ADD COLUMN IF NOT EXISTS "task_type" text DEFAULT 'todo'::text;

-- public.trigger_ab_tests (11 colunas)
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "end_date" timestamp with time zone;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "metric_to_optimize" text;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "start_date" timestamp with time zone;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "statistical_significance" numeric;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "status" text DEFAULT 'draft'::text;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "test_name" text;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "trigger_type_id" uuid;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "variant_a_config" jsonb;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "variant_a_impressions" integer DEFAULT 0;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "variant_b_config" jsonb;
ALTER TABLE public.trigger_ab_tests ADD COLUMN IF NOT EXISTS "variant_b_impressions" integer DEFAULT 0;

-- public.trigger_bundles (13 colunas)
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "code" text;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "context" text;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "description" text;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "description_pt" text;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "ideal_disc" text[] DEFAULT '{}'::text[];
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "is_active" boolean DEFAULT true;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "is_featured" boolean DEFAULT false;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "name_pt" text;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "script_template" text;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "script_template_pt" text;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "success_count" integer DEFAULT 0;
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "trigger_codes" text[];
ALTER TABLE public.trigger_bundles ADD COLUMN IF NOT EXISTS "usage_count" integer DEFAULT 0;

-- public.trigger_channel_effectiveness (12 colunas)
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "avg_response_time_hours" numeric;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "best_day_to_send" text;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "best_time_to_send" text;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "click_rate" numeric;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "conversion_rate" numeric;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "open_rate" numeric;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "period_end" date;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "period_start" date;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "total_clicked" integer DEFAULT 0;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "total_converted" integer DEFAULT 0;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "total_opened" integer DEFAULT 0;
ALTER TABLE public.trigger_channel_effectiveness ADD COLUMN IF NOT EXISTS "total_sent" integer DEFAULT 0;

-- public.trigger_templates (10 colunas)
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "best_for" text[];
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "combine_with" uuid[];
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "content" text;
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "is_active" boolean DEFAULT true;
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "success_rate" numeric(5,2) DEFAULT 0;
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "template_type" character varying(50);
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "title" character varying(200);
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "trigger_application" text;
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "trigger_type_id" uuid;
ALTER TABLE public.trigger_templates ADD COLUMN IF NOT EXISTS "usage_count" integer DEFAULT 0;

-- public.trigger_usage_history (10 colunas)
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "clicked_at" timestamp with time zone;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "converted_at" timestamp with time zone;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "effectiveness_score" numeric;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "metadata" jsonb;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "opened_at" timestamp with time zone;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "response_text" text;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "sent_at" timestamp with time zone DEFAULT now();
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "sentiment" text;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "trigger_bundle_id" uuid;
ALTER TABLE public.trigger_usage_history ADD COLUMN IF NOT EXISTS "trigger_type_id" uuid;

-- public.uapi_sessions (4 colunas)
ALTER TABLE public.uapi_sessions ADD COLUMN IF NOT EXISTS "api_key" text;
ALTER TABLE public.uapi_sessions ADD COLUMN IF NOT EXISTS "api_secret" text;
ALTER TABLE public.uapi_sessions ADD COLUMN IF NOT EXISTS "auth_type" text DEFAULT 'token_query'::text;
ALTER TABLE public.uapi_sessions ADD COLUMN IF NOT EXISTS "market" text DEFAULT 'BR'::text;

-- public.whatsapp_messages (3 colunas)
ALTER TABLE public.whatsapp_messages ADD COLUMN IF NOT EXISTS "direction" text;
ALTER TABLE public.whatsapp_messages ADD COLUMN IF NOT EXISTS "sent_at" timestamp with time zone;
ALTER TABLE public.whatsapp_messages ADD COLUMN IF NOT EXISTS "whatsapp_id" text;
