-- Volta do resgate dos lotes 4 e 5 (PR #1168): desfaz as migrations recuperadas de uma vez.
-- Nome: carrega as versoes que ela desfaz (211730, 240900, 241900, 242100, 262330, 272000, 291110, 291200,
-- 291300, 311300, 311440, 311470, 311480, 312300, 20270101090000, 20270101100000, 20270101120000, 20270101121000).
--
-- Por que existe: a conferencia de entrega exige, para cada migration nova, o arquivo que a desfaz.
-- As 17 vieram de ramos de outros agentes e nenhuma tinha volta no repositorio. Esta devolve a estrutura
-- ao estado em que a producao esta hoje (ultima versao aplicada: 20261231210500).
--
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>
-- O BEGIN/COMMIT abaixo existe para o mesmo arquivo funcionar mesmo sem --single-transaction.
-- Nao ha DELETE nem TRUNCATE de dado de negocio: o que a ida criou some, o que ja existe fica.

\set ON_ERROR_STOP on
BEGIN;

-- As migrations recuperadas, na ordem inversa da aplicacao.
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.activity_feed;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.alert_rules;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.automations;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.cadence_enrollments;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.carrier_qualification_config;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.churn_predictions;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.cnaes;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.commission_rules;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.commissions;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.companies;
DROP TRIGGER IF EXISTS "zz_companies_fornecedor_cadastro_mudou" ON public.companies;
DROP TRIGGER IF EXISTS "zz_companies_fornecedor_cadastro_novo" ON public.companies;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.company_addresses;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.company_cadences;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.company_emails;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.company_phones;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.company_rfm_scores;
DROP TRIGGER IF EXISTS "zz_company_roles_fornecedor_cadastro" ON public.company_roles;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.company_stakeholder_map;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.connection_anomalies;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.connection_configs;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.connection_quotas;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.contact_behavior;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.contact_business_context;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.contact_decision_making;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.contact_influence;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.contact_metaprograms;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.contact_personality;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.contact_rapport_strategy;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.coop_sistemas;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.crm_objection_intelligence;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.custom_reports;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.customer_ownership_history;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.customer_rotation_state;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.customer_sdr_history;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.customers;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.data_quality_audits;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.data_retention_policies;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.deal_velocity_analysis;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.disc_templates;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.embedding_configs;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.entity_relationships;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.feature_flags;
DROP TRIGGER IF EXISTS "trg_fila_revisao_aplicar_cadastro" ON public.fila_revisao;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.grupos_economicos;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.incoming_webhook_dlq;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.incoming_webhooks;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.interaction_templates;
DROP TRIGGER IF EXISTS "trg_lead_entradas_movimento_entrada" ON public.lead_entradas;
DROP TRIGGER IF EXISTS "trg_lead_entradas_movimento_triagem" ON public.lead_entradas;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.lead_sources;
DROP TRIGGER IF EXISTS "trg_leads_movimento_vendedor" ON public.leads;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.loss_reasons;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.lux_webhook_config;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.meetings;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.password_reset_requests;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.permissions;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.portfolio_settings;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.products;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.proposals;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.relationship_score_history;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.reminders;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.rodizio_distribuicao_staging;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.role_permissions;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.sales_cadences;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.scheduled_visits;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.sdr_alert_history;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.sdr_closer_assignments;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.sentiment_annotations;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.sla_rules;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.sla_violations;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.smart_segments;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.suggested_life_events;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.supplier_qualification_config;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.system_config;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.territories;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.territory_assignments;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.trigger_templates;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.trigger_types;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.user_badges;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.user_goals;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.user_roles;
DROP TRIGGER IF EXISTS "trg_apagar_exige_segundo_fator" ON public.users;
DROP POLICY IF EXISTS "company_phones_gestor_select" ON public.company_phones;
DROP POLICY IF EXISTS "contact_phones_gestor_select" ON public.contact_phones;
DROP POLICY IF EXISTS "contacts_admin_select" ON public.contacts;
DROP POLICY IF EXISTS "deals_admin_select" ON public.deals;
DROP POLICY IF EXISTS "fornecedor_cadastro_publicado_servico" ON public.fornecedor_cadastro_publicado;
DROP POLICY IF EXISTS "interactions_admin_select" ON public.interactions;
DROP POLICY IF EXISTS "lead_repasses_servico" ON public.lead_repasses;
-- v_bitrix_coverage: a ida derruba a view; aqui ela volta identica a producao.
-- A coluna bitrix_contact_id continua em contacts: a 20261229120000 so remove credenciais.
CREATE OR REPLACE VIEW public.v_bitrix_coverage AS
 SELECT count(*) AS total,
    count(*) FILTER (WHERE bitrix_contact_id IS NOT NULL) AS com_vinculo,
    count(*) FILTER (WHERE bitrix_contact_id IS NULL) AS sem_vinculo
   FROM public.contacts c
  WHERE deleted_at IS NULL;
GRANT SELECT ON public.v_bitrix_coverage TO authenticated;
GRANT ALL ON public.v_bitrix_coverage TO service_role;
CREATE OR REPLACE FUNCTION public.eventos_tratador_do_sistema(p_evento_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_evento public.evento_inbox;
  v_resultado text;
BEGIN
  SELECT * INTO v_evento FROM public.evento_inbox e WHERE e.evento_id = p_evento_id;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;
  IF v_evento.tipo = 'lead.captado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_lead(v_evento);
  ELSE
    v_resultado := public.fn_evento_inbox_aplicar(v_evento);
  END IF;
  IF v_resultado IS DISTINCT FROM 'OK' AND v_resultado IS DISTINCT FROM 'IGNORADO' THEN
    RAISE EXCEPTION '%', coalesce(v_resultado, 'SEM_RESULTADO');
  END IF;
  -- IGNORADO em tipo que o Singu conhece e decisao da regra (ligacao de ramal); em tipo que ele nao
  -- conhece, e aviso sem quem trate: fica visivel ate alguem tratar (kit 0.23.0).
  IF v_resultado = 'IGNORADO' AND v_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida',
       'pagamento.efetuado', 'ocorrencia.aberta', 'ligacao.registrada', 'kit.rota.teste') THEN
    RETURN jsonb_build_object('resultado', v_resultado, 'sem_tratador', true);
  END IF;
  RETURN jsonb_build_object('resultado', v_resultado);
END;
$function$;
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
 RETURNS TABLE(evento_id uuid, tipo text, resultado text)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  r record;
  v_ret jsonb;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT e.evento_id AS id, e.tipo AS t FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta',
                      'ligacao.registrada', 'lead.captado')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    v_ret := public.evento_inbox_processar(r.id, NULL);
    evento_id := r.id; tipo := r.t;
    resultado := coalesce(v_ret->>'resultado',
                          (SELECT x.erro FROM public.evento_inbox_erros x WHERE x.evento_id = r.id AND x.resolvido_em IS NULL),
                          'OK');
    RETURN NEXT;
  END LOOP;
END;
$function$;
CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT p.bitrix_user_id FROM public.profiles p WHERE p.id = auth.uid();
$function$;
CREATE OR REPLACE FUNCTION public.guard_contact_relation_write()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  parent_ids uuid[] := ARRAY[]::uuid[];
  parent_id uuid;
  owner_id uuid;
  archived_at timestamptz;
  actor_id uuid := auth.uid();
  trusted_service boolean := current_setting('role', true) = 'service_role'
    OR (current_setting('role', true) = 'none'
      AND session_user IN ('postgres', 'supabase_admin'));
  admin_aal2 boolean;
BEGIN
  IF TG_OP <> 'INSERT' THEN parent_ids := array_append(parent_ids, OLD.contact_id); END IF;
  IF TG_OP <> 'DELETE' THEN parent_ids := array_append(parent_ids, NEW.contact_id); END IF;
  IF NOT trusted_service AND actor_id IS NULL THEN
    RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
  END IF;
  admin_aal2 := coalesce(auth.jwt() ->> 'aal' = 'aal2'
    AND public.has_role(actor_id, 'admin'::public.app_role), false);
  FOR parent_id IN SELECT DISTINCT id FROM unnest(parent_ids) AS ids(id) ORDER BY id LOOP
    SELECT c.user_id, c.deleted_at INTO owner_id, archived_at
      FROM public.contacts c WHERE c.id = parent_id FOR UPDATE;
    IF NOT FOUND AND TG_OP = 'DELETE' AND pg_trigger_depth() > 1 THEN CONTINUE; END IF;
    IF NOT trusted_service AND (NOT FOUND OR parent_id IS NULL
      OR NOT (admin_aal2 OR (owner_id IS NOT DISTINCT FROM actor_id AND archived_at IS NULL))) THEN
      RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
    END IF;
  END LOOP;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.sequence_event_to_intent_signal()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _signal_type TEXT;
  _weight NUMERIC := 1;
  _contact_id UUID;
  _user_id UUID;
BEGIN
  -- Map event_type to signal_type
  _signal_type := CASE NEW.event_type
    WHEN 'open' THEN 'email_open'
    WHEN 'opened' THEN 'email_open'
    WHEN 'click' THEN 'email_click'
    WHEN 'clicked' THEN 'email_click'
    WHEN 'reply' THEN 'email_reply'
    WHEN 'replied' THEN 'email_reply'
    WHEN 'completed' THEN 'sequence_completed'
    ELSE NULL
  END;

  IF _signal_type IS NULL THEN
    RETURN NEW;
  END IF;

  _weight := CASE _signal_type
    WHEN 'email_reply' THEN 3
    WHEN 'email_click' THEN 2
    WHEN 'sequence_completed' THEN 2
    ELSE 1
  END;

  -- Resolve contact + user via enrollment
  SELECT e.contact_id, e.user_id INTO _contact_id, _user_id
  FROM public.sequence_enrollments e
  WHERE e.id = NEW.enrollment_id
  LIMIT 1;

  IF _contact_id IS NULL OR _user_id IS NULL THEN
    RETURN NEW;
  END IF;

  INSERT INTO public.intent_signals (user_id, contact_id, signal_type, source, weight, occurred_at, metadata)
  VALUES (_user_id, _contact_id, _signal_type, 'sequence', _weight, COALESCE(NEW.created_at, now()),
          jsonb_build_object('enrollment_id', NEW.enrollment_id, 'event_type', NEW.event_type, 'sequence_event_id', NEW.id));

  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  -- Fail-safe: nunca quebrar a inserção do evento original
  RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.upsert_company_from_champion(p_name text, p_contact_name text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_source text DEFAULT 'promo-champions'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_nome       text := btrim(coalesce(p_name, ''));
  v_contato    text := nullif(btrim(coalesce(p_contact_name, '')), '');
  v_email      text := lower(nullif(btrim(coalesce(p_email, '')), ''));
  v_phone      text := nullif(btrim(coalesce(p_phone, '')), '');
  v_company_id uuid;
  v_contact_id uuid;
BEGIN
  IF v_nome = '' THEN
    RAISE EXCEPTION 'upsert_company_from_champion: p_name obrigatorio'
      USING ERRCODE = '22023';
  END IF;

  SELECT id INTO v_company_id
    FROM public.companies
   WHERE deleted_at IS NULL
     AND lower(btrim(nome_crm)) = lower(v_nome)
   ORDER BY created_at NULLS LAST
   LIMIT 1;

  IF v_company_id IS NULL THEN
    INSERT INTO public.companies (nome_crm, is_customer)
    VALUES (v_nome, true)
    RETURNING id INTO v_company_id;
  ELSIF NOT EXISTS (
    SELECT 1 FROM public.companies WHERE id = v_company_id AND is_customer IS TRUE
  ) THEN
    UPDATE public.companies SET is_customer = true WHERE id = v_company_id;
  END IF;

  IF v_contato IS NULL AND v_email IS NULL AND v_phone IS NULL THEN
    RETURN v_company_id;
  END IF;

  v_contato := coalesce(v_contato, v_email, v_phone, v_nome);

  IF v_email IS NOT NULL THEN
    SELECT id INTO v_contact_id
      FROM public.contacts
     WHERE company_id = v_company_id
       AND deleted_at IS NULL
       AND lower(btrim(email)) = v_email
     LIMIT 1;
  END IF;

  IF v_contact_id IS NULL THEN
    SELECT id INTO v_contact_id
      FROM public.contacts
     WHERE company_id = v_company_id
       AND deleted_at IS NULL
       AND lower(btrim(coalesce(full_name, ''))) = lower(v_contato)
     LIMIT 1;
  END IF;

  IF v_contact_id IS NULL THEN
    INSERT INTO public.contacts (company_id, full_name, email, phone)
    VALUES (v_company_id, v_contato, v_email, v_phone)
    RETURNING id INTO v_contact_id;
  ELSE
    UPDATE public.contacts
       SET email = coalesce(email, v_email),
           phone = coalesce(phone, v_phone)
     WHERE id = v_contact_id;
  END IF;

  RETURN v_company_id;
END;
$function$;
DROP TRIGGER IF EXISTS "trg_sync_novelty_to_product" ON product_novelties;
CREATE TRIGGER trg_sync_novelty_to_product AFTER INSERT OR DELETE OR UPDATE ON public.product_novelties FOR EACH ROW EXECUTE FUNCTION fn_sync_novelty_to_product();
DROP POLICY IF EXISTS "company_emails_delete" ON public."company_emails";
CREATE POLICY company_emails_delete ON public.company_emails AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
DROP POLICY IF EXISTS "company_emails_update" ON public."company_emails";
CREATE POLICY company_emails_update ON public.company_emails AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
DROP POLICY IF EXISTS "contact_emails_delete" ON public."contact_emails";
CREATE POLICY contact_emails_delete ON public.contact_emails AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
DROP POLICY IF EXISTS "contact_emails_update" ON public."contact_emails";
CREATE POLICY contact_emails_update ON public.contact_emails AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
-- intent_signals: a ida muda a lista de tipos aceitos; aqui volta a lista da producao.
ALTER TABLE public.intent_signals DROP CONSTRAINT IF EXISTS intent_signals_signal_type_check;
ALTER TABLE public.intent_signals ADD CONSTRAINT intent_signals_signal_type_check
  CHECK (signal_type = ANY (ARRAY['page_view'::text, 'email_open'::text, 'email_click'::text, 'form_submit'::text,
        'content_download'::text, 'pricing_view'::text, 'demo_request'::text, 'social_engagement'::text,
        'search_query'::text, 'competitor_mention'::text])) NOT VALID;
ALTER TABLE public.intent_signals VALIDATE CONSTRAINT intent_signals_signal_type_check;
-- FALTA conferir: visao v_bitrix_coverage
CREATE OR REPLACE VIEW v_bitrix_coverage AS  SELECT count(*) AS total,
    count(*) FILTER (WHERE (bitrix_contact_id IS NOT NULL)) AS com_vinculo,
    count(*) FILTER (WHERE (bitrix_contact_id IS NULL)) AS sem_vinculo
   FROM contacts c
  WHERE (deleted_at IS NULL);
DROP FUNCTION IF EXISTS cadastro_meus_pedidos();
DROP FUNCTION IF EXISTS cadastro_pedido_parecidas(uuid);
DROP FUNCTION IF EXISTS cadastro_pedir(text,text,text,text,text);
DROP FUNCTION IF EXISTS fator_x_resumo_institucional();
DROP FUNCTION IF EXISTS fn_apagar_exige_segundo_fator();
DROP FUNCTION IF EXISTS fn_cadastro_parecidas(text,text,text);
DROP FUNCTION IF EXISTS fn_evento_inbox_aplicar_repasse(evento_inbox);
DROP FUNCTION IF EXISTS fn_fila_revisao_aplicar_cadastro();
DROP FUNCTION IF EXISTS fn_fornecedor_cadastro_mudou();
DROP FUNCTION IF EXISTS fn_fornecedor_publicar_cadastro(uuid);
DROP FUNCTION IF EXISTS fn_instante_iso(timestamp with time zone);
DROP FUNCTION IF EXISTS fn_lead_movimento_entrada();
DROP FUNCTION IF EXISTS fn_lead_movimento_triagem();
DROP FUNCTION IF EXISTS fn_lead_movimento_vendedor();
DROP FUNCTION IF EXISTS fn_lead_publicar_atribuicao(uuid,text,boolean);
DROP FUNCTION IF EXISTS fn_lead_publicar_fila(uuid,text,integer,text,uuid);
DROP FUNCTION IF EXISTS fn_lead_responder_repasse(text);
DROP FUNCTION IF EXISTS fn_papeis_de_quem_recebe(companies);
DROP FUNCTION IF EXISTS fornecedores_publicar_cadastro(integer,boolean);
DROP FUNCTION IF EXISTS leads_publicar_pendentes();
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM fila_revisao WHERE "resultado_id" IS NOT NULL) THEN RAISE EXCEPTION 'desfazer recusado: fila_revisao.resultado_id tem dado'; END IF; ALTER TABLE fila_revisao DROP COLUMN IF EXISTS "resultado_id"; END $g$;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM lead_entradas WHERE "atribuicao_anterior_id" IS NOT NULL) THEN RAISE EXCEPTION 'desfazer recusado: lead_entradas.atribuicao_anterior_id tem dado'; END IF; ALTER TABLE lead_entradas DROP COLUMN IF EXISTS "atribuicao_anterior_id"; END $g$;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM lead_entradas WHERE "atribuicao_id" IS NOT NULL) THEN RAISE EXCEPTION 'desfazer recusado: lead_entradas.atribuicao_id tem dado'; END IF; ALTER TABLE lead_entradas DROP COLUMN IF EXISTS "atribuicao_id"; END $g$;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM lead_entradas WHERE "atribuicao_publicada_em" IS NOT NULL) THEN RAISE EXCEPTION 'desfazer recusado: lead_entradas.atribuicao_publicada_em tem dado'; END IF; ALTER TABLE lead_entradas DROP COLUMN IF EXISTS "atribuicao_publicada_em"; END $g$;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM lead_entradas WHERE "volta" IS NOT NULL) THEN RAISE EXCEPTION 'desfazer recusado: lead_entradas.volta tem dado'; END IF; ALTER TABLE lead_entradas DROP COLUMN IF EXISTS "volta"; END $g$;
DO $g$ BEGIN IF to_regclass('fornecedor_cadastro_publicado') IS NOT NULL THEN IF EXISTS (SELECT 1 FROM fornecedor_cadastro_publicado) THEN RAISE EXCEPTION 'desfazer recusado: fornecedor_cadastro_publicado tem dado'; END IF; DROP TABLE fornecedor_cadastro_publicado; END IF; END $g$;
DO $g$ BEGIN IF to_regclass('lead_repasses') IS NOT NULL THEN IF EXISTS (SELECT 1 FROM lead_repasses) THEN RAISE EXCEPTION 'desfazer recusado: lead_repasses tem dado'; END IF; DROP TABLE lead_repasses; END IF; END $g$;
ALTER TABLE IF EXISTS fornecedor_cadastro_publicado DROP CONSTRAINT IF EXISTS "fornecedor_cadastro_publicado_company_id_fkey";
ALTER TABLE IF EXISTS fornecedor_cadastro_publicado DROP CONSTRAINT IF EXISTS "fornecedor_cadastro_publicado_pkey";
ALTER TABLE IF EXISTS fornecedor_cadastro_publicado DROP CONSTRAINT IF EXISTS "fornecedor_cadastro_versao_valida";
ALTER TABLE IF EXISTS lead_repasses DROP CONSTRAINT IF EXISTS "lead_repasses_lead_id_fkey";
ALTER TABLE IF EXISTS lead_repasses DROP CONSTRAINT IF EXISTS "lead_repasses_motivo_valido";
ALTER TABLE IF EXISTS lead_repasses DROP CONSTRAINT IF EXISTS "lead_repasses_pkey";
ALTER TABLE IF EXISTS lead_repasses DROP CONSTRAINT IF EXISTS "lead_repasses_recusa_tem_motivo";
DROP INDEX IF EXISTS public."fornecedor_cadastro_publicado_pkey";
DROP INDEX IF EXISTS public."idx_fila_revisao_solicitante";
DROP INDEX IF EXISTS public."idx_lead_repasses_lead";
DROP INDEX IF EXISTS public."idx_lead_repasses_sem_resposta";
DROP INDEX IF EXISTS public."lead_repasses_pkey";
DROP INDEX IF EXISTS public."uq_contacts_bitrix_contact_id_vivo";
COMMIT;
