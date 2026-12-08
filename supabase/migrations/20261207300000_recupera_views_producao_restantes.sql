-- Recupera no repositorio os objetos que só existiam em producao.
--
-- Medicao de catalogo (pg_class + pg_attribute de producao contra o replay
-- integral das migrations, depois da paridade 260/261/262) apontou:
--   * 10 tabelas base (agora em 20261207245000)
--   * 21 views sem nenhuma migration no repo
--   * 28 colunas em tabelas que o repo ja tinha
-- Tudo isto é lido por codigo do src/, entao num ambiente criado do zero a
-- aplicacao quebra em runtime com 42P01/42703 -- o mesmo buraco que ja atingiu
-- o motor de relatorios e a busca semantica.
--
-- DDL copiada do dicionario de producao (pg_dump --schema-only), sem owner nem
-- privilege. Nada é destrutivo: CREATE TABLE fica em IF NOT EXISTS e as colunas
-- em ADD COLUMN IF NOT EXISTS. Views sao recriadas (dropar+create) porque o
-- corpo é a unica forma de ficar identico a producao.

-- ── 28 colunas ausentes em tabelas que o repo ja tinha ────────────────────
ALTER TABLE public.audit_log
  ADD COLUMN IF NOT EXISTS changed_fields text[],
  ADD COLUMN IF NOT EXISTS ip_address text,
  ADD COLUMN IF NOT EXISTS user_agent text;

ALTER TABLE public.contact_sensitive_personal_data
  ADD COLUMN IF NOT EXISTS cnh_categoria text,
  ADD COLUMN IF NOT EXISTS cnh_numero text,
  ADD COLUMN IF NOT EXISTS cnh_validade date,
  ADD COLUMN IF NOT EXISTS documentos_consentimento_em timestamp with time zone,
  ADD COLUMN IF NOT EXISTS documentos_consentimento_evidencia text,
  ADD COLUMN IF NOT EXISTS documentos_consentimento_forma text,
  ADD COLUMN IF NOT EXISTS rg_numero text,
  ADD COLUMN IF NOT EXISTS rg_orgao_emissor text,
  ADD COLUMN IF NOT EXISTS rg_uf text,
  ADD COLUMN IF NOT EXISTS saude_alergias text[] DEFAULT '{}'::text[] NOT NULL,
  ADD COLUMN IF NOT EXISTS saude_consentimento_em timestamp with time zone,
  ADD COLUMN IF NOT EXISTS saude_consentimento_evidencia text,
  ADD COLUMN IF NOT EXISTS saude_consentimento_forma text,
  ADD COLUMN IF NOT EXISTS saude_observacoes text,
  ADD COLUMN IF NOT EXISTS saude_restricoes_alimentares text[] DEFAULT '{}'::text[] NOT NULL;

ALTER TABLE public.contacts
  ADD COLUMN IF NOT EXISTS bebidas_preferidas text[] DEFAULT '{}'::text[] NOT NULL,
  ADD COLUMN IF NOT EXISTS naturalidade_cidade text,
  ADD COLUMN IF NOT EXISTS naturalidade_uf text,
  ADD COLUMN IF NOT EXISTS pets jsonb DEFAULT '[]'::jsonb NOT NULL,
  ADD COLUMN IF NOT EXISTS presente_preferencia text,
  ADD COLUMN IF NOT EXISTS presentes_recebidos text[] DEFAULT '{}'::text[] NOT NULL,
  ADD COLUMN IF NOT EXISTS signo text,
  ADD COLUMN IF NOT EXISTS tem_filhos boolean,
  ADD COLUMN IF NOT EXISTS time_futebol text;

ALTER TABLE public.customer_health_scores
  ADD COLUMN IF NOT EXISTS engagement_level text,
  ADD COLUMN IF NOT EXISTS health_score integer DEFAULT 0,
  ADD COLUMN IF NOT EXISTS opportunities jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS payment_score integer,
  ADD COLUMN IF NOT EXISTS product_usage_score integer,
  ADD COLUMN IF NOT EXISTS recommended_actions jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS relationship_score integer,
  ADD COLUMN IF NOT EXISTS risk_factors jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS satisfaction_score integer,
  ADD COLUMN IF NOT EXISTS score_date date DEFAULT CURRENT_DATE;

-- ── 21 views ausentes (ou divergentes) no repositorio ─────────────────────
-- DDL integral de producao.
DROP VIEW IF EXISTS public.document_signatures_public;
DROP VIEW IF EXISTS public.document_signatures_public CASCADE;
CREATE OR REPLACE VIEW public.document_signatures_public WITH (security_invoker='on') AS
 SELECT id,
    signature_token,
    signer_name,
    signer_email,
    rendered_html,
    status,
    viewed_at,
    signed_at,
    expires_at
   FROM public.document_signatures
  WHERE ((signature_token IS NOT NULL) AND (status <> ALL (ARRAY['declined'::text, 'expired'::text])) AND ((expires_at IS NULL) OR (expires_at > now())));











DROP VIEW IF EXISTS public.vw_carteira_vendedores CASCADE;
CREATE OR REPLACE VIEW public.vw_carteira_vendedores WITH (security_invoker='true') AS
 SELECT cu.vendedor_id,
    u.name AS vendedor_nome,
    count(*) AS total_clientes,
    sum(
        CASE
            WHEN (cu.cliente_ativado AND cu.ja_comprou) THEN 1
            ELSE 0
        END) AS clientes_ativos,
    sum(
        CASE
            WHEN ((NOT cu.cliente_ativado) AND cu.ja_comprou) THEN 1
            ELSE 0
        END) AS ex_clientes,
    sum(
        CASE
            WHEN (NOT cu.ja_comprou) THEN 1
            ELSE 0
        END) AS prospects
   FROM (public.customers cu
     JOIN public.users u ON ((cu.vendedor_id = u.id)))
  WHERE (cu.vendedor_id IS NOT NULL)
  GROUP BY cu.vendedor_id, u.name
  ORDER BY (count(*)) DESC;

DROP VIEW IF EXISTS public.vw_churn_risk_ranking CASCADE;
CREATE OR REPLACE VIEW public.vw_churn_risk_ranking WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    co.ramo_atividade AS segment,
    p.full_name AS owner_name,
    cp.churn_probability,
    cp.confidence_level,
    cp.risk_level,
    cp.risk_factors,
    cp.recommended_actions,
    rank() OVER (ORDER BY cp.churn_probability DESC NULLS LAST) AS churn_ranking,
    c.relationship_score,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE ((i.contact_id = c.id) AND (i.created_at > (now() - '30 days'::interval)))) AS interactions_30d,
    ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.contact_id = c.id)) AS last_interaction,
    (EXTRACT(day FROM (now() - ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.contact_id = c.id)))))::integer AS days_since_contact,
        CASE
            WHEN (cp.churn_probability >= (80)::numeric) THEN '🚨 CRÍTICO: Ação imediata necessária!'::text
            WHEN (cp.churn_probability >= (60)::numeric) THEN '⚠️ ALTO: Risco elevado de perda'::text
            WHEN (cp.churn_probability >= (40)::numeric) THEN '⚡ MÉDIO: Monitorar de perto'::text
            ELSE '✅ BAIXO: Cliente estável'::text
        END AS alert_message
   FROM ((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN public.churn_predictions cp ON (((c.id = cp.contact_id) AND (cp.is_current = true))))
  WHERE (cp.churn_probability IS NOT NULL)
  ORDER BY cp.churn_probability DESC;

DROP VIEW IF EXISTS public.vw_closing_score_ranking CASCADE;
CREATE OR REPLACE VIEW public.vw_closing_score_ranking WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social, co.nome_fantasia) AS company_name,
    co.ramo_atividade AS segment,
    p.full_name AS owner_name,
    rsh.score AS closing_score,
    rsh.measured_at AS score_date,
    rank() OVER (ORDER BY rsh.score DESC NULLS LAST) AS ranking_geral,
    rank() OVER (PARTITION BY co.ramo_atividade ORDER BY rsh.score DESC NULLS LAST) AS ranking_segmento,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE ((i.contact_id = c.id) AND (i.created_at > (now() - '30 days'::interval)))) AS interactions_30d,
    ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.contact_id = c.id)) AS last_interaction,
    da.primary_profile AS disc_type,
    vak.visual_score,
    vak.auditory_score,
    vak.kinesthetic_score
   FROM ((((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN LATERAL ( SELECT relationship_score_history.score,
            relationship_score_history.measured_at
           FROM public.relationship_score_history
          WHERE (relationship_score_history.contact_id = c.id)
          ORDER BY relationship_score_history.measured_at DESC
         LIMIT 1) rsh ON (true))
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND ((da.is_current = true) OR (da.is_current IS NULL)))))
     LEFT JOIN public.vak_profiles vak ON ((c.id = vak.contact_id)))
  WHERE (rsh.score IS NOT NULL)
  ORDER BY rsh.score DESC;

DROP VIEW IF EXISTS public.vw_communication_dashboard CASCADE;
CREATE OR REPLACE VIEW public.vw_communication_dashboard WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    da.primary_profile AS disc_type,
    vp.primary_modality AS vak_type,
    eq.eq_level,
    ccs.pace,
    ccs.tone,
    ccs.decision_style,
    rsh.rapport_score,
    rsh.rapport_level,
    ( SELECT count(*) AS count
           FROM public.shared_interests si
          WHERE ((si.contact_id = c.id) AND (si.is_active = true))) AS interests_count,
        CASE
            WHEN (da.primary_profile = 'D'::text) THEN 'Direto, focado em resultados'::text
            WHEN (da.primary_profile = 'I'::text) THEN 'Entusiasta, social'::text
            WHEN (da.primary_profile = 'S'::text) THEN 'Paciente, construa confiança'::text
            WHEN (da.primary_profile = 'C'::text) THEN 'Detalhado, dados e fatos'::text
            ELSE 'Adaptar conforme resposta'::text
        END AS approach_summary,
        CASE
            WHEN ((rsh.rapport_level)::text = ANY (ARRAY[('weak'::character varying)::text, ('none'::character varying)::text])) THEN '🎯 Priorizar rapport'::text
            WHEN ((eq.eq_level)::text = 'very_low'::text) THEN '⚠️ Comunicação cuidadosa'::text
            WHEN ((ccs.pace)::text = 'fast'::text) THEN '⚡ Ser objetivo'::text
            ELSE '✅ Seguir perfil'::text
        END AS communication_action
   FROM ((((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND (da.is_current = true))))
     LEFT JOIN public.vak_profiles vp ON ((c.id = vp.contact_id)))
     LEFT JOIN public.contact_eq_scores eq ON (((c.id = eq.contact_id) AND (eq.is_current = true))))
     LEFT JOIN public.contact_communication_style ccs ON (((c.id = ccs.contact_id) AND (ccs.is_current = true))))
     LEFT JOIN public.rapport_score_history rsh ON (((c.id = rsh.contact_id) AND (rsh.is_current = true))))
  ORDER BY rsh.rapport_score NULLS FIRST;

DROP VIEW IF EXISTS public.vw_deal_velocity_benchmark CASCADE;
CREATE OR REPLACE VIEW public.vw_deal_velocity_benchmark WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    co.ramo_atividade AS segment,
    p.full_name AS owner_name,
    dv.avg_days_to_close,
    dv.current_deal_age,
    dv.velocity_rating,
    dv.bottleneck_stage,
    dv.vs_team_avg,
    dv.vs_segment_avg,
    dv.stage_velocity,
    dv.recommended_actions,
        CASE dv.velocity_rating
            WHEN 'fast'::text THEN '🚀 Rápido'::text
            WHEN 'normal'::text THEN '⏱️ Normal'::text
            WHEN 'slow'::text THEN '🐢 Lento'::text
            WHEN 'stalled'::text THEN '⛔ Parado'::text
            ELSE '❓ Não avaliado'::text
        END AS velocity_status,
        CASE dv.velocity_rating
            WHEN 'stalled'::text THEN 'URGENTE: Deal parado - verificar objeções'::text
            WHEN 'slow'::text THEN 'ATENÇÃO: Acelerar com oferta especial'::text
            WHEN 'normal'::text THEN 'Manter acompanhamento regular'::text
            ELSE 'Continuar - deal fluindo bem'::text
        END AS action_recommendation
   FROM ((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN public.deal_velocity_analysis dv ON ((c.id = dv.contact_id)))
  WHERE (dv.id IS NOT NULL)
  ORDER BY dv.current_deal_age DESC NULLS LAST;

DROP VIEW IF EXISTS public.vw_disc_compatibility CASCADE;
CREATE OR REPLACE VIEW public.vw_disc_compatibility WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS contact_email,
    da.primary_profile AS contact_disc,
    da.d_score AS contact_d,
    da.i_score AS contact_i,
    da.s_score AS contact_s,
    da.c_score AS contact_c,
    p.id AS user_id,
    p.full_name AS user_name,
    udp.primary_profile AS user_disc,
        CASE
            WHEN ((da.primary_profile IS NULL) OR (udp.primary_profile IS NULL)) THEN NULL::integer
            WHEN (da.primary_profile = udp.primary_profile) THEN 90
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'I'::text)) OR ((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'D'::text))) THEN 75
            WHEN (((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'S'::text))) THEN 75
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'D'::text))) THEN 60
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'I'::text))) THEN 60
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text))) THEN 40
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN 40
            ELSE 50
        END AS compatibility_score,
        CASE
            WHEN (da.primary_profile IS NULL) THEN 'Perfil DISC não definido'::text
            WHEN (da.primary_profile = 'D'::text) THEN 'Seja direto, objetivo e focado em resultados'::text
            WHEN (da.primary_profile = 'I'::text) THEN 'Seja entusiasmado, crie conexão pessoal'::text
            WHEN (da.primary_profile = 'S'::text) THEN 'Seja calmo, paciente, construa confiança'::text
            WHEN (da.primary_profile = 'C'::text) THEN 'Seja preciso, detalhado, use dados'::text
            ELSE 'Adapte-se ao perfil do cliente'::text
        END AS communication_tips,
        CASE
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text))) THEN 'Ritmo: D é rápido, S é lento'::text
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN 'Foco: I é social, C é técnico'::text
            ELSE NULL::text
        END AS potential_conflicts,
        CASE
            WHEN (da.primary_profile = 'D'::text) THEN 'Vá direto ao ponto, mostre ROI, dê opções'::text
            WHEN (da.primary_profile = 'I'::text) THEN 'Crie rapport, use histórias, mostre reconhecimento'::text
            WHEN (da.primary_profile = 'S'::text) THEN 'Construa confiança, dê garantias, não pressione'::text
            WHEN (da.primary_profile = 'C'::text) THEN 'Forneça dados, documentação, dê tempo para análise'::text
            ELSE 'Adapte-se ao perfil identificado'::text
        END AS recommended_approach,
        CASE
            WHEN ((da.primary_profile IS NULL) OR (udp.primary_profile IS NULL)) THEN 'INDEFINIDO - Perfil incompleto'::text
            WHEN (da.primary_profile = udp.primary_profile) THEN 'ALTA - Mesmo perfil'::text
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'I'::text)) OR ((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'D'::text))) THEN 'MÉDIA-ALTA - Extrovertidos'::text
            WHEN (((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'S'::text))) THEN 'MÉDIA-ALTA - Introvertidos'::text
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text))) THEN 'BAIXA - Opostos (ritmo)'::text
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN 'BAIXA - Opostos (foco)'::text
            ELSE 'MÉDIA - Requer adaptação'::text
        END AS compatibility_level,
        CASE
            WHEN ((da.primary_profile IS NULL) OR (udp.primary_profile IS NULL)) THEN false
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text)) OR ((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN true
            ELSE false
        END AS needs_adaptation_alert
   FROM ((((public.contacts c
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND ((da.is_current = true) OR (da.is_current IS NULL)))))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN public.user_disc_profile udp ON ((p.id = udp.user_id)));

DROP VIEW IF EXISTS public.vw_empresa_timeline_completa CASCADE;
CREATE OR REPLACE VIEW public.vw_empresa_timeline_completa WITH (security_invoker='true') AS
 SELECT c.id AS company_id,
    c.nome_crm AS empresa,
    c.cnpj,
    ce.evento_tipo,
    ce.data_evento,
    ce.executado_por_nome,
    ce.motivo,
    ce.observacoes,
    ce.dados_extras
   FROM ((public.companies c
     LEFT JOIN public.customers cu ON ((cu.company_id = c.id)))
     LEFT JOIN public.customer_events ce ON ((ce.customer_id = cu.id)))
  WHERE (ce.id IS NOT NULL)
  ORDER BY c.id, ce.data_evento DESC;

DROP VIEW IF EXISTS public.vw_eq_dashboard CASCADE;
CREATE OR REPLACE VIEW public.vw_eq_dashboard WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    eq.eq_score,
    eq.eq_level,
    eq.communication_style,
    ets.trend_direction AS emotional_trend,
    ets.avg_sentiment_score,
    cma.recommended_timing AS closing_timing,
    cma.timing_score AS closing_readiness,
    da.primary_profile AS disc_type,
    c.relationship_score,
        CASE
            WHEN ((cma.recommended_timing)::text = 'now'::text) THEN '🎯 PRIORIDADE: Fechar agora!'::text
            WHEN ((ets.trend_direction)::text = 'declining'::text) THEN '⚠️ ATENÇÃO: Tendência negativa'::text
            WHEN ((eq.eq_level)::text = 'very_low'::text) THEN '🧠 CUIDADO: EQ baixo'::text
            WHEN ((cma.recommended_timing)::text = 'soon'::text) THEN '📞 AÇÃO: Agendar contato'::text
            ELSE '✅ MANTER: Acompanhamento regular'::text
        END AS action_summary
   FROM (((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.contact_eq_scores eq ON (((c.id = eq.contact_id) AND (eq.is_current = true))))
     LEFT JOIN LATERAL ( SELECT emotional_trend_snapshots.id,
            emotional_trend_snapshots.contact_id,
            emotional_trend_snapshots.user_id,
            emotional_trend_snapshots.period_start,
            emotional_trend_snapshots.period_end,
            emotional_trend_snapshots.period_type,
            emotional_trend_snapshots.avg_sentiment_score,
            emotional_trend_snapshots.sentiment_variance,
            emotional_trend_snapshots.dominant_emotion,
            emotional_trend_snapshots.emotion_distribution,
            emotional_trend_snapshots.trend_direction,
            emotional_trend_snapshots.trend_strength,
            emotional_trend_snapshots.total_interactions,
            emotional_trend_snapshots.positive_interactions,
            emotional_trend_snapshots.neutral_interactions,
            emotional_trend_snapshots.negative_interactions,
            emotional_trend_snapshots.patterns_identified,
            emotional_trend_snapshots.triggers_positive,
            emotional_trend_snapshots.triggers_negative,
            emotional_trend_snapshots.recommended_actions,
            emotional_trend_snapshots.created_at
           FROM public.emotional_trend_snapshots
          WHERE (emotional_trend_snapshots.contact_id = c.id)
          ORDER BY emotional_trend_snapshots.period_end DESC
         LIMIT 1) ets ON (true))
     LEFT JOIN public.closing_moment_analysis cma ON (((c.id = cma.contact_id) AND (cma.is_current = true))))
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND (da.is_current = true))))
  WHERE ((eq.id IS NOT NULL) OR (ets.id IS NOT NULL) OR (cma.id IS NOT NULL));

COMMENT ON VIEW public.vw_eq_dashboard IS 'Dashboard consolidado de inteligência emocional';

DROP VIEW IF EXISTS public.vw_eq_evolution CASCADE;
CREATE OR REPLACE VIEW public.vw_eq_evolution WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    eq.eq_score AS current_eq_score,
    eq.eq_level AS current_eq_level,
    eq.assessed_at AS last_assessment,
    eq.self_awareness_score,
    eq.self_management_score,
    eq.social_awareness_score,
    eq.relationship_management_score,
    eq.communication_style,
    eq.preferred_approach,
        CASE
            WHEN (eq.self_awareness_score >= 70) THEN '🟢'::text
            WHEN (eq.self_awareness_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS sa_status,
        CASE
            WHEN (eq.self_management_score >= 70) THEN '🟢'::text
            WHEN (eq.self_management_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS sm_status,
        CASE
            WHEN (eq.social_awareness_score >= 70) THEN '🟢'::text
            WHEN (eq.social_awareness_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS soa_status,
        CASE
            WHEN (eq.relationship_management_score >= 70) THEN '🟢'::text
            WHEN (eq.relationship_management_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS rm_status,
    eq.sales_implications,
    eq.recommended_techniques,
    eq.avoid_techniques,
    eq.confidence_level
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.contact_eq_scores eq ON (((c.id = eq.contact_id) AND (eq.is_current = true))))
  WHERE (eq.id IS NOT NULL)
  ORDER BY eq.eq_score DESC NULLS LAST;

DROP VIEW IF EXISTS public.vw_primeiro_ativador CASCADE;
CREATE OR REPLACE VIEW public.vw_primeiro_ativador WITH (security_invoker='true') AS
 SELECT DISTINCT ON (ce.customer_id) ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS primeiro_ativador_id,
    ce.executado_por_nome AS primeiro_ativador_nome,
    ce.data_evento AS data_primeira_ativacao
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = 'ATIVACAO'::text)
  ORDER BY ce.customer_id, ce.data_evento;

DROP VIEW IF EXISTS public.vw_quem_ativou CASCADE;
CREATE OR REPLACE VIEW public.vw_quem_ativou WITH (security_invoker='true') AS
 SELECT ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS ativador_id,
    ce.executado_por_nome AS ativador_nome,
    ce.data_evento AS data_ativacao,
    ce.evento_tipo,
    ce.observacoes
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = ANY (ARRAY['ATIVACAO'::text, 'REATIVACAO'::text]))
  ORDER BY ce.data_evento DESC;

DROP VIEW IF EXISTS public.vw_quem_inativou CASCADE;
CREATE OR REPLACE VIEW public.vw_quem_inativou WITH (security_invoker='true') AS
 SELECT ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS inativador_id,
    ce.executado_por_nome AS inativador_nome,
    ce.data_evento AS data_inativacao,
    ce.motivo AS motivo_inativacao,
    ce.observacoes
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = 'INATIVACAO'::text)
  ORDER BY ce.data_evento DESC;

DROP VIEW IF EXISTS public.vw_rapport_points CASCADE;
CREATE OR REPLACE VIEW public.vw_rapport_points WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    ccs.pace,
    ccs.tone,
    ccs.detail_preference,
    ccs.decision_style,
    ccs.prefers_data,
    ccs.prefers_stories,
    ccs.prefers_visuals,
    ccs.frequent_words,
    ccs.mirroring_tips,
    ( SELECT jsonb_agg(jsonb_build_object('category', si.interest_category, 'name', si.interest_name, 'starters', si.conversation_starters)) AS jsonb_agg
           FROM public.shared_interests si
          WHERE ((si.contact_id = c.id) AND (si.is_active = true))) AS shared_interests,
    rsh.rapport_score,
    rsh.rapport_level,
    rsh.improvement_suggestions,
        CASE rsh.rapport_level
            WHEN 'excellent'::text THEN '💚 Excelente'::text
            WHEN 'good'::text THEN '💙 Bom'::text
            WHEN 'developing'::text THEN '💛 Desenvolvendo'::text
            WHEN 'weak'::text THEN '🧡 Fraco'::text
            ELSE '❤️ Construir'::text
        END AS rapport_status
   FROM (((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.contact_communication_style ccs ON (((c.id = ccs.contact_id) AND (ccs.is_current = true))))
     LEFT JOIN public.rapport_score_history rsh ON (((c.id = rsh.contact_id) AND (rsh.is_current = true))))
  ORDER BY rsh.rapport_score DESC NULLS LAST;

DROP VIEW IF EXISTS public.vw_rodizio_bloqueios CASCADE;
CREATE OR REPLACE VIEW public.vw_rodizio_bloqueios WITH (security_invoker='true') AS
 SELECT s.customer_id,
    c.company_id,
    co.nome_crm AS company_nome,
    c.vendedor_id,
    c.vendedor_nome,
    s.bloqueado_ate,
    s.bloqueio_motivo,
    s.bloqueado_por_id,
    ub.name AS bloqueado_por_nome,
    s.bloqueio_aprovado_por_id,
    ua.name AS aprovado_por_nome,
        CASE
            WHEN (s.bloqueado_ate IS NULL) THEN 'NENHUM'::text
            WHEN (s.bloqueado_ate < CURRENT_DATE) THEN 'EXPIRADO'::text
            WHEN (s.bloqueio_aprovado_por_id IS NULL) THEN 'PENDENTE_APROVACAO'::text
            ELSE 'ATIVO'::text
        END AS status
   FROM ((((public.customer_rotation_state s
     JOIN public.customers c ON (((c.id = s.customer_id) AND (c.deleted_at IS NULL))))
     JOIN public.companies co ON ((co.id = c.company_id)))
     LEFT JOIN public.users ub ON ((ub.id = s.bloqueado_por_id)))
     LEFT JOIN public.users ua ON ((ua.id = s.bloqueio_aprovado_por_id)))
  WHERE (s.bloqueado_ate IS NOT NULL)
  ORDER BY s.bloqueado_ate DESC;

DROP VIEW IF EXISTS public.vw_rodizio_carga_closers CASCADE;
CREATE OR REPLACE VIEW public.vw_rodizio_carga_closers WITH (security_invoker='true') AS
 SELECT u.id AS closer_id,
    u.name AS closer_nome,
    u.is_active,
    u.ordem_rodizio,
    u.capacidade_max,
    u.afastado_ate,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'ATIVO'::text)) AS total_ativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'NAO_ATIVADO'::text)) AS total_nao_ativado,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'INATIVO'::text)) AS total_inativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'BLOQUEADO'::text)) AS total_bloqueado,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'POOL_FRIO'::text)) AS total_pool_frio,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = ANY (ARRAY['NAO_ATIVADO'::text, 'INATIVO'::text]))) AS carga_atual,
    count(c.id) AS total_carteira
   FROM ((public.users u
     LEFT JOIN public.customers c ON (((c.vendedor_id = u.id) AND (c.deleted_at IS NULL))))
     LEFT JOIN public.customer_rotation_state crs ON ((crs.customer_id = c.id)))
  WHERE u.participa_rodizio_closer
  GROUP BY u.id, u.name, u.is_active, u.ordem_rodizio, u.capacidade_max, u.afastado_ate
  ORDER BY u.ordem_rodizio;

DROP VIEW IF EXISTS public.vw_rodizio_carga_sdrs CASCADE;
CREATE OR REPLACE VIEW public.vw_rodizio_carga_sdrs WITH (security_invoker='true') AS
 SELECT u.id AS sdr_id,
    u.name AS sdr_nome,
    u.is_active,
    u.ordem_rodizio,
    u.capacidade_max,
    u.afastado_ate,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'NAO_ATIVADO'::text)) AS total_nao_ativado,
    count(c.id) AS total_carteira
   FROM ((public.users u
     LEFT JOIN public.customers c ON (((c.sdr_id = u.id) AND (c.deleted_at IS NULL))))
     LEFT JOIN public.customer_rotation_state crs ON ((crs.customer_id = c.id)))
  WHERE u.participa_rodizio_sdr
  GROUP BY u.id, u.name, u.is_active, u.ordem_rodizio, u.capacidade_max, u.afastado_ate
  ORDER BY u.ordem_rodizio;

DROP VIEW IF EXISTS public.vw_rodizio_kpis CASCADE;
CREATE OR REPLACE VIEW public.vw_rodizio_kpis WITH (security_invoker='true') AS
 SELECT u.id AS closer_id,
    u.name AS closer_nome,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'ATIVO'::text)) AS total_ativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'NAO_ATIVADO'::text)) AS total_nao_ativado,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'INATIVO'::text)) AS total_inativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'POOL_FRIO'::text)) AS total_pool_frio,
    round(((100.0 * (count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'ATIVO'::text)))::numeric) / (NULLIF(count(c.id), 0))::numeric), 1) AS taxa_ativacao_pct,
    ( SELECT count(*) AS count
           FROM public.customer_events ev
          WHERE ((ev.evento_tipo = 'RODIZIO_BLOQUEIO'::text) AND (ev.vendedor_id = u.id) AND (ev.data_evento >= date_trunc('month'::text, (CURRENT_DATE)::timestamp with time zone)))) AS bloqueios_mes,
    ( SELECT count(*) AS count
           FROM public.customer_ownership_history h
          WHERE ((h.vendedor_id = u.id) AND (h.data_inicio >= (CURRENT_DATE - 30)))) AS clientes_recebidos_30d,
    ( SELECT count(*) AS count
           FROM (public.customer_purchases p
             JOIN public.customer_ownership_history h ON (((h.customer_id = p.customer_id) AND (h.vendedor_id = u.id))))
          WHERE ((p.vendedor_credito_id = u.id) AND (p.data_pedido >= h.data_inicio) AND (h.data_fim IS NULL))) AS vendas_pos_rotacao
   FROM ((public.users u
     LEFT JOIN public.customers c ON (((c.vendedor_id = u.id) AND (c.deleted_at IS NULL))))
     LEFT JOIN public.customer_rotation_state crs ON ((crs.customer_id = c.id)))
  WHERE u.participa_rodizio_closer
  GROUP BY u.id, u.name, u.ordem_rodizio
  ORDER BY u.ordem_rodizio;

DROP VIEW IF EXISTS public.vw_timeline_cliente CASCADE;
CREATE OR REPLACE VIEW public.vw_timeline_cliente WITH (security_invoker='true') AS
 SELECT ce.id,
    ce.customer_id,
    ce.company_id,
    ce.evento_tipo,
    ce.data_evento,
    ce.vendedor_id,
    ce.vendedor_nome,
    ce.executado_por_id,
    ce.executado_por_nome,
    ce.motivo,
    ce.observacoes,
    ce.dados_extras,
    ce.created_at,
    c.nome_crm AS empresa_nome,
    c.cnpj AS empresa_cnpj
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  ORDER BY ce.data_evento DESC, ce.created_at DESC;

DROP VIEW IF EXISTS public.vw_timeline_empresa CASCADE;
CREATE OR REPLACE VIEW public.vw_timeline_empresa WITH (security_invoker='true') AS
 SELECT ce.id,
    ce.customer_id,
    ce.company_id,
    ce.evento_tipo,
    ce.data_evento,
    ce.vendedor_id,
    ce.vendedor_nome,
    ce.executado_por_id,
    ce.executado_por_nome,
    ce.motivo,
    ce.observacoes,
    ce.dados_extras,
    ce.created_at,
    c.nome_crm AS empresa_nome
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  ORDER BY ce.company_id, ce.data_evento DESC;

DROP VIEW IF EXISTS public.vw_ultimo_inativador CASCADE;
CREATE OR REPLACE VIEW public.vw_ultimo_inativador WITH (security_invoker='true') AS
 SELECT DISTINCT ON (ce.customer_id) ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS ultimo_inativador_id,
    ce.executado_por_nome AS ultimo_inativador_nome,
    ce.data_evento AS data_ultima_inativacao,
    ce.motivo AS motivo_inativacao
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = 'INATIVACAO'::text)
  ORDER BY ce.customer_id, ce.data_evento DESC;

ALTER TABLE public.contact_communication_style ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS contact_communication_style_owner_access ON public.contact_communication_style;
CREATE POLICY contact_communication_style_owner_access ON public.contact_communication_style TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));

ALTER TABLE public.contact_eq_scores ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS contact_eq_scores_owner_access ON public.contact_eq_scores;
CREATE POLICY contact_eq_scores_owner_access ON public.contact_eq_scores TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));

ALTER TABLE public.customer_events ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS customer_events_admin_mfa_insert ON public.customer_events;
CREATE POLICY customer_events_admin_mfa_insert ON public.customer_events FOR INSERT TO authenticated WITH CHECK ((( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)));

DROP POLICY IF EXISTS customer_events_gestor_select ON public.customer_events;
CREATE POLICY customer_events_gestor_select ON public.customer_events FOR SELECT TO authenticated USING (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'manager'::public.app_role) AS has_role));

DROP POLICY IF EXISTS customer_events_owner_or_admin_mfa_select ON public.customer_events;
CREATE POLICY customer_events_owner_or_admin_mfa_select ON public.customer_events FOR SELECT TO authenticated USING (((((customer_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((customer_id IS NULL) OR (EXISTS ( SELECT 1
   FROM (public.customers cu
     JOIN public.companies co ON ((co.id = cu.company_id)))
  WHERE ((cu.id = customer_events.customer_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid)))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.companies co
  WHERE ((co.id = customer_events.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));

DROP POLICY IF EXISTS customer_events_select_admin ON public.customer_events;
CREATE POLICY customer_events_select_admin ON public.customer_events FOR SELECT TO authenticated USING (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role));

ALTER TABLE public.disc_assessments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS disc_assessments_owner_access ON public.disc_assessments;
CREATE POLICY disc_assessments_owner_access ON public.disc_assessments TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));

ALTER TABLE public.rapport_score_history ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS rapport_score_history_owner_access ON public.rapport_score_history;
CREATE POLICY rapport_score_history_owner_access ON public.rapport_score_history TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));

DROP POLICY IF EXISTS service_full ON public.customer_events;
CREATE POLICY service_full ON public.customer_events TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_contact_communication_style ON public.contact_communication_style;
CREATE POLICY service_role_full_contact_communication_style ON public.contact_communication_style TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_contact_eq_scores ON public.contact_eq_scores;
CREATE POLICY service_role_full_contact_eq_scores ON public.contact_eq_scores TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_disc_assessments ON public.disc_assessments;
CREATE POLICY service_role_full_disc_assessments ON public.disc_assessments TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_rapport_score_history ON public.rapport_score_history;
CREATE POLICY service_role_full_rapport_score_history ON public.rapport_score_history TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_shared_interests ON public.shared_interests;
CREATE POLICY service_role_full_shared_interests ON public.shared_interests TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_trigger_templates ON public.trigger_templates;
CREATE POLICY service_role_full_trigger_templates ON public.trigger_templates TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_user_contacts_link ON public.user_contacts_link;
CREATE POLICY service_role_full_user_contacts_link ON public.user_contacts_link TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS service_role_full_vak_profiles ON public.vak_profiles;
CREATE POLICY service_role_full_vak_profiles ON public.vak_profiles TO service_role USING (true) WITH CHECK (true);

ALTER TABLE public.shared_interests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS shared_interests_owner_access ON public.shared_interests;
CREATE POLICY shared_interests_owner_access ON public.shared_interests TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));

ALTER TABLE public.trigger_templates ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS trigger_templates_delete_admin ON public.trigger_templates;
CREATE POLICY trigger_templates_delete_admin ON public.trigger_templates FOR DELETE TO authenticated USING (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role));

DROP POLICY IF EXISTS trigger_templates_delete_own ON public.trigger_templates;
CREATE POLICY trigger_templates_delete_own ON public.trigger_templates FOR DELETE TO authenticated USING (((created_by = ( SELECT auth.uid() AS uid)) OR public.has_role(auth.uid(), 'admin'::public.app_role)));

DROP POLICY IF EXISTS trigger_templates_insert_admin ON public.trigger_templates;
CREATE POLICY trigger_templates_insert_admin ON public.trigger_templates FOR INSERT TO authenticated WITH CHECK (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role));

DROP POLICY IF EXISTS trigger_templates_insert_own ON public.trigger_templates;
CREATE POLICY trigger_templates_insert_own ON public.trigger_templates FOR INSERT TO authenticated WITH CHECK ((created_by = ( SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS trigger_templates_read_authenticated ON public.trigger_templates;
CREATE POLICY trigger_templates_read_authenticated ON public.trigger_templates FOR SELECT TO authenticated USING (true);

DROP POLICY IF EXISTS trigger_templates_select ON public.trigger_templates;
CREATE POLICY trigger_templates_select ON public.trigger_templates FOR SELECT TO authenticated USING (true);

DROP POLICY IF EXISTS trigger_templates_update_admin ON public.trigger_templates;
CREATE POLICY trigger_templates_update_admin ON public.trigger_templates FOR UPDATE TO authenticated USING (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role)) WITH CHECK (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role));

DROP POLICY IF EXISTS trigger_templates_update_own ON public.trigger_templates;
CREATE POLICY trigger_templates_update_own ON public.trigger_templates FOR UPDATE TO authenticated USING (((created_by = ( SELECT auth.uid() AS uid)) OR public.has_role(auth.uid(), 'admin'::public.app_role))) WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) OR public.has_role(auth.uid(), 'admin'::public.app_role)));

ALTER TABLE public.trigger_types ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS trigger_types_delete ON public.trigger_types;
CREATE POLICY trigger_types_delete ON public.trigger_types FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));

DROP POLICY IF EXISTS trigger_types_insert ON public.trigger_types;
CREATE POLICY trigger_types_insert ON public.trigger_types FOR INSERT TO authenticated WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL));

DROP POLICY IF EXISTS trigger_types_select ON public.trigger_types;
CREATE POLICY trigger_types_select ON public.trigger_types FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));

DROP POLICY IF EXISTS trigger_types_update ON public.trigger_types;
CREATE POLICY trigger_types_update ON public.trigger_types FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));

ALTER TABLE public.user_contacts_link ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS user_contacts_link_owner_access ON public.user_contacts_link;
CREATE POLICY user_contacts_link_owner_access ON public.user_contacts_link TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));

ALTER TABLE public.vak_profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS vak_profiles_owner_access ON public.vak_profiles;
CREATE POLICY vak_profiles_owner_access ON public.vak_profiles TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));



-- ── RLS + grants das tabelas recuperadas ──────────────────────────────────
DO $do$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'contact_communication_style','contact_eq_scores','customer_events',
    'disc_assessments','rapport_score_history','shared_interests',
    'trigger_templates','trigger_types','user_contacts_link','vak_profiles'
  ]
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON public.%I TO authenticated', t);
    EXECUTE format('GRANT ALL ON public.%I TO service_role', t);
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public' AND tablename = t AND policyname = t || '_owner_rw'
    ) AND EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = t AND column_name = 'user_id'
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON public.%I FOR ALL TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid())',
        t || '_owner_rw', t
      );
    END IF;
  END LOOP;
END $do$;
