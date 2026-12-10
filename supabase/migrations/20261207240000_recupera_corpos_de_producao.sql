-- Recupera os corpos de funcao que so existiam em producao.
--
-- Contexto: as migrations 20260110000001_compat_colunas_producao.sql e
-- 20260110000002_baseline_compat_idempotente.sql regravaram funcoes de negocio como stubs
-- para o replay do banco conseguir rodar do zero (as colunas/tabelas que elas usam ainda
-- nao existiam no replay). O efeito colateral nunca foi revertido:
--   * ambiente novo (replay, CI, preview) nasce com dashboard vazio, busca textual
--     devolvendo zero linhas, triggers de nome e de search_vector inertes e RPCs que
--     respondem "ok" sem gravar nada (sdr_qualificar_cliente, transferir_cliente,
--     ativar_cliente, inativar_cliente, registrar_compra);
--   * qualquer deploy que aplique as migrations em producao sobrescreve a funcao real pelo
--     stub e derruba rotina que hoje funciona.
--
-- Os corpos reais seguem vivos em producao (foram regravados fora do fluxo de migration).
-- Esta migration traz esses corpos de volta ao repo e fecha a divergencia repo x replay x
-- producao medida em 2026-12-08: 623 assinaturas comuns, 35 corpos divergentes,
-- 22 recuperados aqui.
--
-- Divergencias que ficam de fora de proposito (13):
--   * public.aggregate_nlp_to_company(uuid)          -- o repo tem PERFORM assert_company_access(p_company_id); producao nao tem. Repo mais seguro.
--   * public.seed_lead_score_defaults(uuid)          -- o repo exige auth.uid() = _user_id; producao nao exige.
--   * public.reset_daily_lead_counts()               -- o repo bloqueia chamada autenticada (reservada ao cron/service role); producao nao bloqueia.
--   * public.cleanup_behavioral_regen_queue(...)     -- o repo exige auth.uid() preenchido alem do papel admin.
--   * public.merge_records_atomically(...)           -- o repo valida overrides de nome (JSON null/nao-string/vazio/espacos Unicode); producao nao valida.
--   * public.singu_companies_compat_sync()           -- em producao o corpo esta VAZIO (trigger inerte); o corpo do repo reconstroi a sincronia.
--   * public.compute_account_health(uuid)            -- producao so declara _breakdown/_category_sums, nunca usa; repo e mais limpo.
--   * public.check_mtta_auto_ack_heartbeat()         -- diferenca apenas de comentarios (repo documenta o porque).
--   * public.fn_proximo_sdr(uuid)                    -- diferenca apenas de comentario.
--   * public.fn_valida_dominio_signup()              -- diferenca apenas de indentacao.
--   * public.fn_carga_atual_closer(integer)          -- mesmo SQL, repo encapsula em RETURN (...).
--   * public.multiplix_list_ramos()                  -- mesmo SQL, repo encapsula em RETURN QUERY.
--   * public.update_updated_at_column()              -- now() vs NOW(), identico.
-- As quatro primeiras e a quinta sao endurecimento de seguranca escrito no repo; trazer a
-- versao de producao reabriria o buraco.
--
-- Fonte: pg_get_functiondef() do projeto pgxfvjmuubtbowutlide em 2026-12-08.
-- Idempotente: CREATE OR REPLACE com o corpo que ja roda em producao hoje.

CREATE OR REPLACE FUNCTION public.ativar_cliente(p_customer_id uuid, p_executado_por_id integer, p_executado_por_nome text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_customer public.customers%ROWTYPE;
  v_event text;
BEGIN
  IF COALESCE(auth.role(), '') <> 'service_role'
     AND (auth.uid() IS NULL OR NOT public.has_role(auth.uid(), 'admin'::public.app_role)
          OR (auth.jwt() ->> 'aal') IS DISTINCT FROM 'aal2') THEN
    RAISE EXCEPTION 'Acesso negado: exige admin com MFA ou service_role' USING ERRCODE = '42501';
  END IF;
  IF p_customer_id IS NULL THEN
    RAISE EXCEPTION 'customer_id obrigatório' USING ERRCODE = '22023';
  END IF;
  SELECT c.* INTO v_customer FROM public.customers AS c
  WHERE c.id = p_customer_id AND c.deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cliente não encontrado' USING ERRCODE = 'P0002'; END IF;
  IF COALESCE(v_customer.cliente_ativado, false) THEN
    RETURN jsonb_build_object('ok', true, 'changed', false, 'customer_id', p_customer_id,
      'event_type', NULL, 'message', 'Cliente já estava ativo');
  END IF;
  v_event := CASE WHEN v_customer.data_inativacao IS NOT NULL OR COALESCE(v_customer.ja_comprou, false)
                  THEN 'REATIVACAO' ELSE 'ATIVACAO' END;
  UPDATE public.customers SET
    cliente_ativado = true,
    data_ativacao = CURRENT_DATE,
    ativado_por = COALESCE(NULLIF(btrim(p_executado_por_nome), ''), 'Sistema'),
    primeiro_ativador_id = COALESCE(primeiro_ativador_id, p_executado_por_id),
    primeiro_ativador_nome = COALESCE(primeiro_ativador_nome,
      NULLIF(btrim(p_executado_por_nome), ''), 'Sistema'),
    data_primeira_ativacao = COALESCE(data_primeira_ativacao, CURRENT_DATE),
    data_inativacao = NULL,
    inativado_por_id = NULL,
    inativado_por_nome = NULL,
    motivo_inativacao = NULL,
    updated_at = now()
  WHERE id = p_customer_id;
  INSERT INTO public.customer_events
    (customer_id, company_id, evento_tipo, data_evento, vendedor_id,
     executado_por_id, motivo, observacoes, dados_extras, vendedor_nome, executado_por_nome)
  VALUES
    (p_customer_id, v_customer.company_id, v_event, CURRENT_DATE, v_customer.vendedor_id,
     p_executado_por_id, v_event, NULL, jsonb_build_object('source', p_executado_por_nome),
     v_customer.vendedor_nome, p_executado_por_nome);
  RETURN jsonb_build_object('ok', true, 'changed', true, 'customer_id', p_customer_id,
    'event_type', v_event, 'activated_at', CURRENT_DATE);
END;
$function$
;
CREATE OR REPLACE FUNCTION public.auto_atualizar_nomes_contato()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_old_full_name text;
  v_new_full_name text;
BEGIN
  v_old_full_name := NULLIF(btrim(concat_ws(' ', NULLIF(btrim(OLD.first_name), ''), NULLIF(btrim(OLD.last_name), ''))), '');
  v_new_full_name := NULLIF(btrim(concat_ws(' ', NULLIF(btrim(NEW.first_name), ''), NULLIF(btrim(NEW.last_name), ''))), '');

  IF NEW.first_name IS DISTINCT FROM OLD.first_name
     OR NEW.last_name IS DISTINCT FROM OLD.last_name THEN
    IF NULLIF(btrim(OLD.nome_tratamento), '') IS NULL
       OR btrim(OLD.nome_tratamento) = v_old_full_name THEN
      NEW.nome_tratamento := v_new_full_name;
    END IF;
    IF NULLIF(btrim(OLD.assinatura_contato), '') IS NULL
       OR btrim(OLD.assinatura_contato) = v_old_full_name THEN
      NEW.assinatura_contato := v_new_full_name;
    END IF;
  END IF;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.auto_preencher_nomes_contato()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_full_name text;
BEGIN
  v_full_name := NULLIF(btrim(concat_ws(' ', NULLIF(btrim(NEW.first_name), ''), NULLIF(btrim(NEW.last_name), ''))), '');
  IF NULLIF(btrim(NEW.nome_tratamento), '') IS NULL THEN
    NEW.nome_tratamento := v_full_name;
  END IF;
  IF NULLIF(btrim(NEW.assinatura_contato), '') IS NULL THEN
    NEW.assinatura_contato := v_full_name;
  END IF;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.auto_reset_leads_on_update()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  IF OLD.leads_today_reset_at IS NULL OR OLD.leads_today_reset_at::date < CURRENT_DATE THEN
    -- If leads_today is being incremented, reset it first then add 1
    IF NEW.leads_today > OLD.leads_today THEN
      NEW.leads_today := 1;
    ELSE
      NEW.leads_today := 0;
    END IF;
    NEW.leads_today_reset_at := now();
  END IF;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_contact_360_by_phone(p_phone text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  v_normalized text;
  v_contact contacts%ROWTYPE;
  v_company companies%ROWTYPE;
  v_result jsonb;
BEGIN
  v_normalized := REGEXP_REPLACE(p_phone, '[^0-9]', '', 'g');
  
  -- Buscar contato
  SELECT ct.* INTO v_contact
  FROM contacts ct
  JOIN contact_phones cp ON cp.contact_id = ct.id
  WHERE REGEXP_REPLACE(cp.numero, '[^0-9]', '', 'g') LIKE '%' || v_normalized || '%'
  LIMIT 1;
  
  IF NOT FOUND THEN
    RETURN jsonb_build_object('found', false, 'phone', p_phone);
  END IF;
  
  -- Buscar empresa
  SELECT * INTO v_company FROM companies WHERE id = v_contact.company_id;
  
  RETURN jsonb_build_object(
    'found', true,
    'contact', jsonb_build_object(
      'id', v_contact.id,
      'name', COALESCE(v_contact.full_name, v_contact.first_name),
      'company_id', v_contact.company_id
    ),
    'company', CASE WHEN v_company.id IS NOT NULL THEN jsonb_build_object(
      'id', v_company.id,
      'name', COALESCE(v_company.nome_fantasia, v_company.nome_crm),
      'cnpj', v_company.cnpj
    ) ELSE NULL END,
    'recent_interactions', (
      SELECT jsonb_agg(jsonb_build_object('id', i.id, 'type', i.type, 'date', i.data_interacao))
      FROM (SELECT id, type, data_interacao FROM interactions WHERE company_id = v_contact.company_id ORDER BY data_interacao DESC LIMIT 5) i
    )
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_dashboard_data()
 RETURNS json
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Autenticação obrigatória' USING ERRCODE = '42501';
  END IF;
  RETURN jsonb_build_object(
    'generated_at', now(),
    'companies_count', (SELECT count(*) FROM public.companies AS c WHERE c.user_id = v_user_id AND c.deleted_at IS NULL),
    'customers_count', (SELECT count(*) FROM public.companies AS c WHERE c.user_id = v_user_id AND c.deleted_at IS NULL AND c.is_customer),
    'contacts_count', (SELECT count(*) FROM public.contacts AS c WHERE c.user_id = v_user_id AND c.deleted_at IS NULL),
    'deals_count', (SELECT count(*) FROM public.deals AS d WHERE d.user_id = v_user_id),
    'open_deals_count', (SELECT count(*) FROM public.deals AS d WHERE d.user_id = v_user_id AND d.status IN ('aberto','negociando','proposta')),
    'won_deals_count', (SELECT count(*) FROM public.deals AS d WHERE d.user_id = v_user_id AND d.status = 'ganho'),
    'open_pipeline_value', (SELECT COALESCE(sum(d.valor), 0) FROM public.deals AS d WHERE d.user_id = v_user_id AND d.status IN ('aberto','negociando','proposta')),
    'won_deal_value', (SELECT COALESCE(sum(d.valor), 0) FROM public.deals AS d WHERE d.user_id = v_user_id AND d.status = 'ganho'),
    'pending_tasks_count', (SELECT count(*) FROM public.tasks AS t WHERE t.user_id = v_user_id AND t.status IN ('pending','in_progress'))
  )::json;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_health_check()
 RETURNS json
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  SELECT jsonb_build_object(
    'status', 'ok',
    'checks', jsonb_build_object('database', 'ok'),
    'database_name', current_database(),
    'checked_at', clock_timestamp()
  )::json
$function$
;
CREATE OR REPLACE FUNCTION public.inativar_cliente(p_customer_id uuid, p_motivo text, p_executado_por_id integer, p_executado_por_nome text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_customer public.customers%ROWTYPE;
  v_reason text := NULLIF(btrim(p_motivo), '');
BEGIN
  IF COALESCE(auth.role(), '') <> 'service_role'
     AND (auth.uid() IS NULL OR NOT public.has_role(auth.uid(), 'admin'::public.app_role)
          OR (auth.jwt() ->> 'aal') IS DISTINCT FROM 'aal2') THEN
    RAISE EXCEPTION 'Acesso negado: exige admin com MFA ou service_role' USING ERRCODE = '42501';
  END IF;
  IF p_customer_id IS NULL OR v_reason IS NULL THEN
    RAISE EXCEPTION 'customer_id e motivo obrigatório' USING ERRCODE = '22023';
  END IF;
  SELECT c.* INTO v_customer FROM public.customers AS c
  WHERE c.id = p_customer_id AND c.deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cliente não encontrado' USING ERRCODE = 'P0002'; END IF;
  IF NOT COALESCE(v_customer.cliente_ativado, false) THEN
    RETURN jsonb_build_object('ok', true, 'changed', false, 'customer_id', p_customer_id,
      'event_type', NULL, 'message', 'Cliente já estava inativo');
  END IF;
  UPDATE public.customers SET
    cliente_ativado = false,
    data_inativacao = CURRENT_DATE,
    inativado_por_id = p_executado_por_id,
    inativado_por_nome = COALESCE(NULLIF(btrim(p_executado_por_nome), ''), 'Sistema'),
    motivo_inativacao = v_reason,
    updated_at = now()
  WHERE id = p_customer_id;
  INSERT INTO public.customer_events
    (customer_id, company_id, evento_tipo, data_evento, vendedor_id,
     executado_por_id, motivo, observacoes, dados_extras, vendedor_nome, executado_por_nome)
  VALUES
    (p_customer_id, v_customer.company_id, 'INATIVACAO', CURRENT_DATE, v_customer.vendedor_id,
     p_executado_por_id, v_reason, v_reason, jsonb_build_object('previous_active', true),
     v_customer.vendedor_nome, p_executado_por_nome);
  RETURN jsonb_build_object('ok', true, 'changed', true, 'customer_id', p_customer_id,
    'event_type', 'INATIVACAO', 'reason', v_reason);
END;
$function$
;
CREATE OR REPLACE FUNCTION public.multiplix_count_audience(p_roles text[] DEFAULT NULL::text[], p_ramo text DEFAULT NULL::text, p_uf text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text)
 RETURNS bigint
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
  v_vendedor_user_id integer;
  v_total bigint;
BEGIN
  PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
  IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
    SELECT u.id INTO v_vendedor_user_id
    FROM public.users u
    WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
  END IF;

  SELECT count(*) INTO v_total
  FROM public.companies c
  LEFT JOIN public.company_addresses ca ON ca.company_id = c.id AND ca.is_primary = true
  WHERE c.deleted_at IS NULL AND c.status = 'ativo'
    AND (
      v_is_admin
      OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
      OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
      OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
      OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
            SELECT 1 FROM public.customers cu
            WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id
          ))
    )
    AND (p_roles IS NULL OR cardinality(p_roles) = 0
      OR ('cliente' = ANY(p_roles) AND c.is_customer)
      OR ('fornecedor' = ANY(p_roles) AND c.is_supplier)
      OR ('transportadora' = ANY(p_roles) AND c.is_carrier))
    AND (p_ramo IS NULL
      OR c.ramo_atividade = p_ramo
      OR (p_ramo = 'Não informado' AND (c.ramo_atividade IS NULL OR trim(c.ramo_atividade) = '')))
    AND (p_search IS NULL OR trim(p_search) = '' OR c.search_vector @@ plainto_tsquery('portuguese', p_search))
    AND (p_uf IS NULL OR ca.estado = p_uf);

  RETURN v_total;
END;
$function$
;
-- Multiplix: a versao de producao devolve colunas a mais (is_supplier/is_carrier/is_customer/
-- empresa_papeis/last_interaction_at) que a versao do repo nao tinha. CREATE OR REPLACE nao
-- permite mudar o tipo de retorno, entao a assinatura e recriada e o GRANT reposto no final.
DROP FUNCTION IF EXISTS public.multiplix_resolve_recipients(uuid[], uuid[], text[], text);

CREATE OR REPLACE FUNCTION public.multiplix_resolve_recipients(p_company_ids uuid[] DEFAULT ARRAY[]::uuid[], p_contact_ids uuid[] DEFAULT ARRAY[]::uuid[], p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text)
 RETURNS TABLE(company_id uuid, contact_id uuid, company_name text, destino_e164 text, destino_origem text, elegibilidade text, empresa_papeis text[], last_interaction_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
  v_vendedor_user_id integer;
BEGIN
  PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
  IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
    SELECT u.id INTO v_vendedor_user_id
    FROM public.users u
    WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
  END IF;

  RETURN QUERY
  WITH alvo AS (
    SELECT DISTINCT c.id AS company_id
    FROM public.companies c
    WHERE c.id = ANY(p_company_ids)
    UNION
    SELECT DISTINCT ct.company_id
    FROM public.contacts ct
    WHERE ct.id = ANY(p_contact_ids) AND ct.company_id IS NOT NULL
  ),
  avaliado AS (
    SELECT
      c.id AS company_id,
      COALESCE(NULLIF(trim(c.name), ''), c.nome_crm) AS company_name,
      c.is_supplier,
      c.is_carrier,
      c.is_customer,
      (c.deleted_at IS NULL AND c.status = 'ativo') AS ativa,
      (
        v_is_admin
        OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
        OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
        OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
        OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
              SELECT 1 FROM public.customers cu
              WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id
            ))
      ) AS no_escopo
    FROM public.companies c
    JOIN alvo a ON a.company_id = c.id
  ),
  contato_escolhido AS (
    SELECT
      av.company_id,
      COALESCE(
        (SELECT ct.id FROM public.contacts ct WHERE ct.id = ANY(p_contact_ids) AND ct.company_id = av.company_id AND ct.deleted_at IS NULL AND ct.is_duplicate = false LIMIT 1),
        (SELECT ct.id FROM public.contacts ct WHERE ct.company_id = av.company_id AND ct.deleted_at IS NULL AND ct.is_duplicate = false ORDER BY ct.created_at ASC LIMIT 1)
      ) AS contact_id
    FROM avaliado av
  ),
  destino AS (
    SELECT
      av.company_id, av.company_name, av.ativa, av.no_escopo,
      av.is_supplier, av.is_carrier, av.is_customer,
      ce.contact_id,
      ct.whatsapp AS contato_whatsapp,
      COALESCE(cp.numero_e164::text, ct.whatsapp, cph.numero_e164::text) AS destino_e164,
      CASE
        WHEN cp.numero_e164 IS NOT NULL OR ct.whatsapp IS NOT NULL THEN 'contato_pessoa'
        WHEN cph.numero_e164 IS NOT NULL THEN 'telefone_empresa'
        ELSE 'sem_destino'
      END AS destino_origem,
      COALESCE(
        ct.last_interaction_at,
        (SELECT max(i.data_interacao) FROM public.interactions i WHERE i.contact_id = ct.id)
      ) AS last_interaction_at
    FROM avaliado av
    JOIN contato_escolhido ce ON ce.company_id = av.company_id
    LEFT JOIN public.contacts ct ON ct.id = ce.contact_id
    LEFT JOIN LATERAL (
      SELECT cp.numero_e164 FROM public.contact_phones cp
      WHERE cp.contact_id = ct.id AND cp.is_whatsapp = true
      ORDER BY cp.is_primary DESC LIMIT 1
    ) cp ON true
    LEFT JOIN LATERAL (
      SELECT cph.numero_e164 FROM public.company_phones cph
      WHERE cph.company_id = av.company_id AND cph.is_whatsapp = true
        AND (av.is_supplier OR av.is_carrier)   -- E014: telefone da empresa só vale para B2B
      ORDER BY cph.is_primary DESC LIMIT 1
    ) cph ON true
  )
  SELECT
    d.company_id, d.contact_id, d.company_name,
    CASE WHEN d.no_escopo AND d.ativa THEN d.destino_e164 ELSE NULL END,
    CASE WHEN d.no_escopo AND d.ativa THEN d.destino_origem ELSE NULL END,
    CASE
      WHEN NOT d.ativa THEN 'destino_invalido'
      WHEN NOT d.no_escopo THEN 'fora_do_escopo'
      WHEN d.destino_e164 IS NULL THEN 'destino_invalido'
      ELSE 'apto'
    END,
    ARRAY(
      SELECT v.papel FROM (VALUES
        ('supplier', d.is_supplier),
        ('carrier',  d.is_carrier),
        ('customer', d.is_customer)
      ) AS v(papel, ativo) WHERE v.ativo
    ) AS empresa_papeis,
    d.last_interaction_at
  FROM destino d;
END;
$function$
;
-- multiplix_search_audience: mesma troca de colunas de retorno do resolve_recipients.
DROP FUNCTION IF EXISTS public.multiplix_search_audience(text[], text, text, text, text[], text, integer, integer);

CREATE OR REPLACE FUNCTION public.multiplix_search_audience(p_roles text[] DEFAULT NULL::text[], p_ramo text DEFAULT NULL::text, p_uf text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text, p_page integer DEFAULT 0, p_page_size integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, company_name text, ramo_atividade text, uf text, is_customer boolean, is_supplier boolean, is_carrier boolean, destino_e164 text, destino_origem text, motivo_inclusao text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
  v_vendedor_user_id integer;
BEGIN
  PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
  IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
    SELECT u.id INTO v_vendedor_user_id
    FROM public.users u
    WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
  END IF;

  RETURN QUERY
  WITH escopo AS (
    SELECT c.id
    FROM public.companies c
    WHERE c.deleted_at IS NULL AND c.status = 'ativo'
      AND (
        v_is_admin
        OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
        OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
        OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
        OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
              SELECT 1 FROM public.customers cu
              WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id
            ))
      )
  ),
  filtrado AS (
    SELECT c.*
    FROM public.companies c
    JOIN escopo e ON e.id = c.id
    WHERE
      (p_roles IS NULL OR cardinality(p_roles) = 0
        OR ('cliente' = ANY(p_roles) AND c.is_customer)
        OR ('fornecedor' = ANY(p_roles) AND c.is_supplier)
        OR ('transportadora' = ANY(p_roles) AND c.is_carrier))
      AND (p_ramo IS NULL
        OR c.ramo_atividade = p_ramo
        OR (p_ramo = 'Não informado' AND (c.ramo_atividade IS NULL OR trim(c.ramo_atividade) = '')))
      AND (p_search IS NULL OR trim(p_search) = '' OR c.search_vector @@ plainto_tsquery('portuguese', p_search))
  ),
  com_endereco AS (
    SELECT f.*, ca.estado AS uf_primaria
    FROM filtrado f
    LEFT JOIN public.company_addresses ca ON ca.company_id = f.id AND ca.is_primary = true
    WHERE p_uf IS NULL OR ca.estado = p_uf
  ),
  contato_principal AS (
    SELECT DISTINCT ON (ct.company_id) ct.id, ct.company_id, ct.whatsapp
    FROM public.contacts ct
    WHERE ct.deleted_at IS NULL AND ct.is_duplicate = false
    ORDER BY ct.company_id, ct.created_at ASC
  ),
  destino AS (
    SELECT
      ce.*,
      COALESCE(cp.numero_e164::text, cpr.whatsapp, cph.numero_e164::text) AS destino_e164,
      CASE
        WHEN cp.numero_e164 IS NOT NULL OR cpr.whatsapp IS NOT NULL THEN 'contato_pessoa'
        WHEN cph.numero_e164 IS NOT NULL THEN 'telefone_empresa'
        ELSE 'sem_destino'
      END AS destino_origem
    FROM com_endereco ce
    LEFT JOIN contato_principal cpr ON cpr.company_id = ce.id
    LEFT JOIN LATERAL (
      SELECT cp.numero_e164 FROM public.contact_phones cp
      WHERE cp.contact_id = cpr.id AND cp.is_whatsapp = true
      ORDER BY cp.is_primary DESC LIMIT 1
    ) cp ON true
    LEFT JOIN LATERAL (
      SELECT cph.numero_e164 FROM public.company_phones cph
      WHERE cph.company_id = ce.id AND cph.is_whatsapp = true
      ORDER BY cph.is_primary DESC LIMIT 1
    ) cph ON true
  )
  SELECT
    d.id,
    COALESCE(NULLIF(trim(d.name), ''), d.nome_crm),
    COALESCE(NULLIF(trim(d.ramo_atividade), ''), 'Não informado'),
    d.uf_primaria::text,
    d.is_customer, d.is_supplier, d.is_carrier,
    d.destino_e164,
    d.destino_origem,
    CASE
      WHEN v_is_admin THEN 'escopo: admin'
      WHEN d.is_supplier AND 'suppliers' = ANY(p_scope_permissions) THEN 'escopo: fornecedor'
      WHEN d.is_carrier AND 'carriers' = ANY(p_scope_permissions) THEN 'escopo: transportadora'
      WHEN d.is_customer AND 'customers_all' = ANY(p_scope_permissions) THEN 'escopo: cliente (todos)'
      ELSE 'escopo: carteira do vendedor'
    END
  FROM destino d
  ORDER BY d.nome_crm
  OFFSET p_page * p_page_size LIMIT p_page_size;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.recalculate_rfm_for_company(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_recency int;
  v_frequency int;
  v_monetary numeric;
  v_r_score int;
  v_f_score int;
  v_m_score int;
  v_combined_score numeric;
  v_last_interaction timestamptz;
  v_user_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  -- Obter user_id da empresa
  SELECT user_id INTO v_user_id FROM companies WHERE id = p_company_id;
  
  -- Recência: dias desde última interação
  SELECT MAX(data_interacao) INTO v_last_interaction FROM interactions WHERE company_id = p_company_id;
  v_recency := COALESCE(EXTRACT(DAY FROM NOW() - v_last_interaction)::int, 999);
  
  -- Frequência: total de interações no último ano
  SELECT COUNT(*) INTO v_frequency
  FROM interactions WHERE company_id = p_company_id AND data_interacao > NOW() - INTERVAL '1 year';
  
  -- Monetário: valor total de deals ganhos
  SELECT COALESCE(SUM(valor), 0) INTO v_monetary
  FROM deals WHERE company_id = p_company_id AND status = 'ganho';
  
  -- Calcular scores (1-5)
  v_r_score := CASE WHEN v_recency <= 7 THEN 5 WHEN v_recency <= 30 THEN 4 WHEN v_recency <= 90 THEN 3 WHEN v_recency <= 180 THEN 2 ELSE 1 END;
  v_f_score := CASE WHEN v_frequency >= 20 THEN 5 WHEN v_frequency >= 10 THEN 4 WHEN v_frequency >= 5 THEN 3 WHEN v_frequency >= 2 THEN 2 ELSE 1 END;
  v_m_score := CASE WHEN v_monetary >= 100000 THEN 5 WHEN v_monetary >= 50000 THEN 4 WHEN v_monetary >= 10000 THEN 3 WHEN v_monetary >= 1000 THEN 2 ELSE 1 END;
  
  -- Combined score = MÉDIA (1-5), não soma
  v_combined_score := ROUND((v_r_score + v_f_score + v_m_score)::numeric / 3, 2);
  
  -- Upsert RFM score
  INSERT INTO company_rfm_scores (
    company_id, user_id, last_interaction_date, interaction_count, total_value,
    recency_score, frequency_score, monetary_score, combined_score, calculated_at
  )
  VALUES (
    p_company_id, v_user_id, v_last_interaction, v_frequency, v_monetary,
    v_r_score, v_f_score, v_m_score, v_combined_score, NOW()
  )
  ON CONFLICT (company_id) DO UPDATE SET
    user_id = EXCLUDED.user_id,
    last_interaction_date = EXCLUDED.last_interaction_date,
    interaction_count = EXCLUDED.interaction_count,
    total_value = EXCLUDED.total_value,
    recency_score = EXCLUDED.recency_score,
    frequency_score = EXCLUDED.frequency_score,
    monetary_score = EXCLUDED.monetary_score,
    combined_score = EXCLUDED.combined_score,
    calculated_at = NOW(),
    updated_at = NOW();
  
  RETURN jsonb_build_object(
    'company_id', p_company_id,
    'recency_days', v_recency,
    'frequency', v_frequency,
    'monetary', v_monetary,
    'r_score', v_r_score,
    'f_score', v_f_score,
    'm_score', v_m_score,
    'combined_score', v_combined_score
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.registrar_compra(p_customer_id uuid, p_valor numeric, p_numero_pedido text, p_observacoes text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_customer public.customers%ROWTYPE;
  v_purchase_id uuid;
BEGIN
  IF COALESCE(auth.role(), '') <> 'service_role'
     AND (auth.uid() IS NULL OR NOT public.has_role(auth.uid(), 'admin'::public.app_role)
          OR (auth.jwt() ->> 'aal') IS DISTINCT FROM 'aal2') THEN
    RAISE EXCEPTION 'Acesso negado: exige admin com MFA ou service_role' USING ERRCODE = '42501';
  END IF;
  IF p_customer_id IS NULL OR p_valor IS NULL OR p_valor < 0
     OR NULLIF(btrim(p_numero_pedido), '') IS NULL THEN
    RAISE EXCEPTION 'customer_id, valor não negativo e número do pedido são obrigatórios' USING ERRCODE = '22023';
  END IF;
  SELECT c.* INTO v_customer FROM public.customers AS c
  WHERE c.id = p_customer_id AND c.deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cliente não encontrado' USING ERRCODE = 'P0002'; END IF;
  SELECT p.id INTO v_purchase_id FROM public.customer_purchases AS p
  WHERE p.customer_id = p_customer_id AND p.origem = 'MANUAL'
    AND p.origem_pedido_id = btrim(p_numero_pedido)
  ORDER BY p.created_at LIMIT 1;
  IF FOUND THEN
    RETURN jsonb_build_object('ok', true, 'created', false, 'purchase_id', v_purchase_id,
      'customer_id', p_customer_id, 'message', 'Pedido manual já registrado');
  END IF;
  INSERT INTO public.customer_purchases
    (customer_id, company_id, origem, origem_pedido_id, data_pedido, valor, raw)
  VALUES
    (p_customer_id, v_customer.company_id, 'MANUAL', btrim(p_numero_pedido), CURRENT_DATE,
     p_valor, jsonb_build_object('observacoes', p_observacoes))
  RETURNING id INTO v_purchase_id;
  RETURN jsonb_build_object('ok', true, 'created', true, 'purchase_id', v_purchase_id,
    'customer_id', p_customer_id, 'valor', p_valor, 'trigger_managed_metrics', true);
END;
$function$
;
CREATE OR REPLACE FUNCTION public.sdr_qualificar_cliente(p_customer_id uuid, p_sdr_id integer, p_closer_id integer, p_closer_nome text, p_observacoes text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_customer public.customers%ROWTYPE;
  v_sdr_name text;
  v_closer_name text;
  v_actor_name text;
  v_history_id uuid;
BEGIN
  IF COALESCE(auth.role(), '') <> 'service_role'
     AND (auth.uid() IS NULL OR NOT public.has_role(auth.uid(), 'admin'::public.app_role)
          OR (auth.jwt() ->> 'aal') IS DISTINCT FROM 'aal2') THEN
    RAISE EXCEPTION 'Acesso negado: exige admin com MFA ou service_role' USING ERRCODE = '42501';
  END IF;
  IF p_customer_id IS NULL OR p_sdr_id IS NULL OR p_closer_id IS NULL THEN
    RAISE EXCEPTION 'customer_id, SDR e closer são obrigatórios' USING ERRCODE = '22023';
  END IF;
  SELECT c.* INTO v_customer FROM public.customers AS c
  WHERE c.id = p_customer_id AND c.deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cliente não encontrado' USING ERRCODE = 'P0002'; END IF;
  SELECT u.name INTO v_sdr_name FROM public.users AS u
  WHERE u.id = p_sdr_id AND u.is_active AND u.is_sdr;
  IF NOT FOUND THEN RAISE EXCEPTION 'SDR não existe, está inativo ou não possui função SDR' USING ERRCODE = '22023'; END IF;
  SELECT u.name INTO v_closer_name FROM public.users AS u
  WHERE u.id = p_closer_id AND u.is_active
    AND (u.is_vendedor OR u.participa_rodizio_closer);
  IF NOT FOUND THEN RAISE EXCEPTION 'Closer não existe, está inativo ou não possui função de vendedor' USING ERRCODE = '22023'; END IF;
  SELECT COALESCE(NULLIF(btrim(p.full_name), ''), NULLIF(btrim(p.email), ''), 'Sistema')
    INTO v_actor_name FROM public.profiles AS p WHERE p.id = auth.uid();
  v_actor_name := COALESCE(v_actor_name, 'Sistema');
  v_closer_name := COALESCE(NULLIF(btrim(p_closer_nome), ''), v_closer_name);
  UPDATE public.customer_sdr_history SET
    data_fim = CURRENT_DATE,
    resultado = 'QUALIFICADO',
    closer_destino_id = p_closer_id,
    passed_to_closer_id = p_closer_id,
    passed_to_closer_nome = v_closer_name,
    data_passagem_closer = CURRENT_DATE,
    observacoes = COALESCE(NULLIF(btrim(p_observacoes), ''), observacoes),
    updated_at = now()
  WHERE customer_id = p_customer_id AND sdr_id = p_sdr_id AND data_fim IS NULL
  RETURNING id INTO v_history_id;
  IF v_history_id IS NULL THEN
    INSERT INTO public.customer_sdr_history
      (customer_id, company_id, sdr_id, sdr_nome, data_inicio, data_atribuicao,
       data_fim, resultado, closer_destino_id, passed_to_closer_id,
       passed_to_closer_nome, data_passagem_closer, observacoes)
    VALUES
      (p_customer_id, v_customer.company_id, p_sdr_id, v_sdr_name,
       COALESCE(v_customer.data_atribuicao_sdr, CURRENT_DATE), CURRENT_DATE,
       CURRENT_DATE, 'QUALIFICADO', p_closer_id, p_closer_id,
       v_closer_name, CURRENT_DATE, NULLIF(btrim(p_observacoes), ''))
    RETURNING id INTO v_history_id;
  END IF;
  IF v_customer.vendedor_id IS DISTINCT FROM p_closer_id THEN
    UPDATE public.customer_ownership_history SET
      data_fim = CURRENT_DATE, motivo_saida = 'QUALIFICADO_SDR', updated_at = now()
    WHERE customer_id = p_customer_id AND data_fim IS NULL;
    INSERT INTO public.customer_ownership_history
      (customer_id, company_id, vendedor_id, vendedor_nome, data_inicio,
       registrado_por_nome, motivo_entrada, observacoes)
    VALUES
      (p_customer_id, v_customer.company_id, p_closer_id, v_closer_name,
       CURRENT_DATE, v_actor_name, 'QUALIFICADO_SDR', NULLIF(btrim(p_observacoes), ''));
  END IF;
  UPDATE public.customers SET
    sdr_id = p_sdr_id, sdr_nome = v_sdr_name,
    vendedor_id = p_closer_id, vendedor_nome = v_closer_name,
    data_entrada_carteira = CURRENT_DATE, updated_at = now()
  WHERE id = p_customer_id;
  INSERT INTO public.customer_events
    (customer_id, company_id, evento_tipo, data_evento, vendedor_id,
     motivo, observacoes, dados_extras, vendedor_nome, executado_por_nome)
  VALUES
    (p_customer_id, v_customer.company_id, 'QUALIFICADO_SDR', CURRENT_DATE, p_closer_id,
     'QUALIFICADO_SDR', NULLIF(btrim(p_observacoes), ''),
     jsonb_build_object('sdr_id', p_sdr_id, 'sdr_nome', v_sdr_name,
                        'closer_id', p_closer_id, 'closer_nome', v_closer_name,
                        'history_id', v_history_id),
     v_closer_name, v_actor_name);
  RETURN jsonb_build_object('ok', true, 'changed', true, 'customer_id', p_customer_id,
    'sdr_id', p_sdr_id, 'closer_id', p_closer_id, 'history_id', v_history_id,
    'event_type', 'QUALIFICADO_SDR');
END;
$function$
;
CREATE OR REPLACE FUNCTION public.search_companies(search_term text, max_results integer)
 RETURNS TABLE(id uuid, nome_fantasia text, razao_social text, cnpj text, status text, is_customer boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
  SELECT c.id, c.nome_fantasia, c.razao_social, c.cnpj, c.status::text, c.is_customer
  FROM public.companies AS c
  WHERE (SELECT auth.uid()) IS NOT NULL
    AND c.deleted_at IS NULL
    AND NULLIF(btrim(search_term), '') IS NOT NULL
    AND (
      (c.search_vector IS NOT NULL
       AND c.search_vector @@ websearch_to_tsquery('portuguese', btrim(search_term)))
      OR c.nome_crm ILIKE '%' || btrim(search_term) || '%'
      OR c.nome_fantasia ILIKE '%' || btrim(search_term) || '%'
      OR c.razao_social ILIKE '%' || btrim(search_term) || '%'
      OR c.cnpj ILIKE '%' || btrim(search_term) || '%'
    )
  ORDER BY ts_rank(c.search_vector, websearch_to_tsquery('portuguese', btrim(search_term))) DESC NULLS LAST,
           c.nome_crm
  LIMIT GREATEST(1, LEAST(COALESCE(max_results, 25), 100))
$function$
;
CREATE OR REPLACE FUNCTION public.search_contacts(search_term text, max_results integer)
 RETURNS TABLE(id uuid, full_name text, first_name text, last_name text, company_id uuid)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
  SELECT c.id, c.full_name, c.first_name, c.last_name, c.company_id
  FROM public.contacts AS c
  WHERE (SELECT auth.uid()) IS NOT NULL
    AND c.deleted_at IS NULL
    AND NULLIF(btrim(search_term), '') IS NOT NULL
    AND (
      (c.search_vector IS NOT NULL
       AND c.search_vector @@ websearch_to_tsquery('portuguese', btrim(search_term)))
      OR c.full_name ILIKE '%' || btrim(search_term) || '%'
      OR c.email ILIKE '%' || btrim(search_term) || '%'
      OR c.phone ILIKE '%' || btrim(search_term) || '%'
      OR c.whatsapp ILIKE '%' || btrim(search_term) || '%'
    )
  ORDER BY ts_rank(c.search_vector, websearch_to_tsquery('portuguese', btrim(search_term))) DESC NULLS LAST,
           c.full_name
  LIMIT GREATEST(1, LEAST(COALESCE(max_results, 25), 100))
$function$
;
CREATE OR REPLACE FUNCTION public.sync_interaction_from_zapp(p_phone text, p_channel text DEFAULT 'whatsapp'::text, p_direction text DEFAULT 'inbound'::text, p_assunto text DEFAULT NULL::text, p_resumo text DEFAULT NULL::text, p_conteudo text DEFAULT NULL::text, p_sentiment text DEFAULT 'neutral'::text, p_message_count integer DEFAULT 0, p_duration_seconds integer DEFAULT NULL::integer, p_agent_name text DEFAULT NULL::text, p_zapp_conversation_id text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_clean TEXT;
  v_contact_id UUID;
  v_company_id UUID;
  v_interaction_id UUID;
  v_new_score INT;
  v_rfm_result JSONB;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  v_clean := regexp_replace(p_phone, '[^0-9]', '', 'g');
  IF length(v_clean) >= 12 AND v_clean LIKE '55%' THEN
    v_clean := substring(v_clean FROM 3);
  END IF;

  SELECT cp.contact_id INTO v_contact_id
  FROM contact_phones cp
  WHERE cp.numero_normalizado = v_clean OR cp.numero_e164 = '+55' || v_clean OR cp.numero = v_clean
  LIMIT 1;

  IF v_contact_id IS NULL THEN
    SELECT cph.company_id INTO v_company_id
    FROM company_phones cph
    WHERE cph.numero_normalizado = v_clean OR cph.numero_e164 = '+55' || v_clean OR cph.numero = v_clean
    LIMIT 1;
    IF v_company_id IS NOT NULL THEN
      SELECT c.id INTO v_contact_id
      FROM contacts c WHERE c.company_id = v_company_id AND c.deleted_at IS NULL
      ORDER BY c.created_at ASC LIMIT 1;
    END IF;
  ELSE
    SELECT c.company_id INTO v_company_id
    FROM contacts c WHERE c.id = v_contact_id;
  END IF;

  IF v_contact_id IS NULL THEN
    RETURN jsonb_build_object('synced', false, 'reason', 'contact_not_found', 'phone', p_phone);
  END IF;

  IF p_zapp_conversation_id IS NOT NULL THEN
    IF EXISTS (
      SELECT 1 FROM interactions WHERE external_id = p_zapp_conversation_id AND source_system = 'zapp-web'
    ) THEN
      RETURN jsonb_build_object('synced', false, 'reason', 'duplicate', 'external_id', p_zapp_conversation_id);
    END IF;
  END IF;

  INSERT INTO interactions (
    contact_id, company_id, channel, direction, status,
    assunto, resumo, conteudo, sentiment,
    data_interacao, duracao_segundos,
    external_id, source_system,
    type, title, content,
    metadata
  ) VALUES (
    v_contact_id, v_company_id, p_channel, p_direction, 'concluido',
    COALESCE(p_assunto, 'Conversa via WhatsApp'),
    p_resumo, p_conteudo, p_sentiment,
    NOW(), p_duration_seconds,
    p_zapp_conversation_id, 'zapp-web',
    p_channel, COALESCE(p_assunto, 'Conversa WhatsApp'), p_conteudo,
    jsonb_build_object('message_count', p_message_count, 'agent_name', p_agent_name, 'synced_at', NOW())
  )
  RETURNING id INTO v_interaction_id;

  -- Recalculate relationship score
  BEGIN
    v_new_score := calculate_relationship_score(v_contact_id);
    UPDATE contacts SET relationship_score = v_new_score, updated_at = NOW()
    WHERE id = v_contact_id;
  EXCEPTION WHEN OTHERS THEN v_new_score := NULL;
  END;

  -- Recalculate RFM if company exists
  IF v_company_id IS NOT NULL THEN
    BEGIN
      v_rfm_result := recalculate_rfm_for_company(v_company_id);
    EXCEPTION WHEN OTHERS THEN v_rfm_result := NULL;
    END;
  END IF;

  RETURN jsonb_build_object(
    'synced', true,
    'interaction_id', v_interaction_id,
    'contact_id', v_contact_id,
    'company_id', v_company_id,
    'new_relationship_score', v_new_score,
    'rfm_update', v_rfm_result
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.track_magnet_download(_slug text, _email text, _name text DEFAULT NULL::text, _utms jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  _magnet public.lead_magnets;
  _dl_id uuid;
  _normalized_email text;
  _normalized_name text;
  _safe_utms jsonb;
BEGIN
  IF _slug IS NULL OR length(btrim(_slug)) NOT BETWEEN 1 AND 200 THEN
    RAISE EXCEPTION 'Invalid magnet slug' USING ERRCODE = '22023';
  END IF;
  IF _utms IS NOT NULL AND (
    jsonb_typeof(_utms) IS DISTINCT FROM 'object'
    OR pg_column_size(_utms) > 16384
  ) THEN
    RAISE EXCEPTION 'Invalid UTM payload' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO _magnet
  FROM public.lead_magnets
  WHERE slug = btrim(_slug) AND is_published = true
  LIMIT 1;
  IF _magnet.id IS NULL THEN
    RAISE EXCEPTION 'Magnet not found';
  END IF;

  _normalized_email := NULLIF(lower(btrim(_email)), '');
  _normalized_name := NULLIF(btrim(_name), '');
  IF COALESCE(_magnet.gated, true) AND _normalized_email IS NULL THEN
    RAISE EXCEPTION 'Email is required for gated content' USING ERRCODE = '22023';
  END IF;
  IF _normalized_email IS NOT NULL AND (
    length(_normalized_email) > 320
    OR _normalized_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
  ) THEN
    RAISE EXCEPTION 'Invalid email address' USING ERRCODE = '22023';
  END IF;
  IF _normalized_name IS NOT NULL AND length(_normalized_name) > 200 THEN
    RAISE EXCEPTION 'Name is too long' USING ERRCODE = '22023';
  END IF;

  _safe_utms := COALESCE(_utms, '{}'::jsonb);

  INSERT INTO public.lead_magnet_downloads (
    magnet_id, user_id, email, name,
    utm_source, utm_medium, utm_campaign
  ) VALUES (
    _magnet.id, _magnet.user_id, _normalized_email, _normalized_name,
    left(_safe_utms->>'utm_source', 500),
    left(_safe_utms->>'utm_medium', 500),
    left(_safe_utms->>'utm_campaign', 500)
  ) RETURNING id INTO _dl_id;

  UPDATE public.lead_magnets
  SET download_count = download_count + 1
  WHERE id = _magnet.id;

  INSERT INTO public.attribution_touchpoints (
    user_id, touchpoint_type, source, medium, campaign, metadata
  ) VALUES (
    _magnet.user_id, 'magnet',
    left(_safe_utms->>'utm_source', 500),
    left(_safe_utms->>'utm_medium', 500),
    left(_safe_utms->>'utm_campaign', 500),
    jsonb_build_object(
      'magnet_id', _magnet.id,
      'download_id', _dl_id,
      'title', _magnet.title,
      'email', _normalized_email
    )
  );

  RETURN jsonb_build_object(
    'download_id', _dl_id,
    'file_path', _magnet.file_path,
    'external_url', _magnet.external_url
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.transferir_cliente(p_customer_id uuid, p_novo_vendedor_id integer, p_novo_vendedor_nome text, p_executado_por_id integer, p_executado_por_nome text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_customer public.customers%ROWTYPE;
  v_new_name text;
  v_old_name text;
BEGIN
  IF COALESCE(auth.role(), '') <> 'service_role'
     AND (auth.uid() IS NULL OR NOT public.has_role(auth.uid(), 'admin'::public.app_role)
          OR (auth.jwt() ->> 'aal') IS DISTINCT FROM 'aal2') THEN
    RAISE EXCEPTION 'Acesso negado: exige admin com MFA ou service_role' USING ERRCODE = '42501';
  END IF;
  IF p_customer_id IS NULL OR p_novo_vendedor_id IS NULL THEN
    RAISE EXCEPTION 'customer_id e novo vendedor obrigatórios' USING ERRCODE = '22023';
  END IF;
  SELECT c.* INTO v_customer FROM public.customers AS c
  WHERE c.id = p_customer_id AND c.deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cliente não encontrado' USING ERRCODE = 'P0002'; END IF;
  SELECT u.name INTO v_new_name FROM public.users AS u
  WHERE u.id = p_novo_vendedor_id AND u.is_active
    AND (u.is_vendedor OR u.participa_rodizio_closer);
  IF NOT FOUND THEN RAISE EXCEPTION 'Novo vendedor não existe, está inativo ou não é closer' USING ERRCODE = '22023'; END IF;
  v_new_name := COALESCE(NULLIF(btrim(p_novo_vendedor_nome), ''), v_new_name);
  IF v_customer.vendedor_id IS NOT DISTINCT FROM p_novo_vendedor_id THEN
    RETURN jsonb_build_object('ok', true, 'changed', false, 'customer_id', p_customer_id,
      'vendedor_id', p_novo_vendedor_id, 'message', 'Cliente já pertence ao vendedor informado');
  END IF;
  SELECT u.name INTO v_old_name FROM public.users AS u WHERE u.id = v_customer.vendedor_id;
  UPDATE public.customer_ownership_history SET
    data_fim = CURRENT_DATE,
    motivo_saida = 'TRANSFERENCIA',
    updated_at = now()
  WHERE customer_id = p_customer_id AND data_fim IS NULL;
  INSERT INTO public.customer_ownership_history
    (customer_id, company_id, vendedor_id, vendedor_nome, data_inicio,
     registrado_por_id, registrado_por_nome, motivo_entrada, observacoes)
  VALUES
    (p_customer_id, v_customer.company_id, p_novo_vendedor_id, v_new_name, CURRENT_DATE,
     p_executado_por_id, p_executado_por_nome, 'TRANSFERENCIA',
     concat_ws(' | ', NULLIF(btrim(p_executado_por_nome), ''), NULLIF(v_old_name, '')));
  UPDATE public.customers SET
    vendedor_id = p_novo_vendedor_id,
    vendedor_nome = v_new_name,
    data_entrada_carteira = CURRENT_DATE,
    updated_at = now()
  WHERE id = p_customer_id;
  INSERT INTO public.customer_events
    (customer_id, company_id, evento_tipo, data_evento, vendedor_id,
     executado_por_id, motivo, observacoes, dados_extras, vendedor_nome, executado_por_nome)
  VALUES
    (p_customer_id, v_customer.company_id, 'TRANSFERENCIA', CURRENT_DATE, p_novo_vendedor_id,
     p_executado_por_id, 'TRANSFERENCIA', p_executado_por_nome,
     jsonb_build_object('from_vendedor_id', v_customer.vendedor_id,
                        'from_vendedor_nome', v_old_name,
                        'to_vendedor_id', p_novo_vendedor_id,
                        'to_vendedor_nome', v_new_name),
     v_new_name, p_executado_por_nome);
  RETURN jsonb_build_object('ok', true, 'changed', true, 'customer_id', p_customer_id,
    'from_vendedor_id', v_customer.vendedor_id, 'to_vendedor_id', p_novo_vendedor_id,
    'event_type', 'TRANSFERENCIA');
END;
$function$
;
CREATE OR REPLACE FUNCTION public.trg_after_purchase()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_rot RECORD;
  v_credito_id integer;
  v_teve_contato boolean;
  v_config_credito_dias integer;
  v_config_protecao_dias integer;
  v_resultado_sdr text;
BEGIN
  SELECT COALESCE(NULLIF(valor,'')::int, 30) INTO v_config_credito_dias
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_CREDITO_ANTERIOR_DIAS';
  SELECT COALESCE(NULLIF(valor,'')::int, 180) INTO v_config_protecao_dias
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO';
  UPDATE public.customers SET
    ja_comprou = true,
    data_primeira_compra = LEAST(COALESCE(data_primeira_compra, NEW.data_pedido), NEW.data_pedido),
    data_ultima_compra = GREATEST(COALESCE(data_ultima_compra, NEW.data_pedido), NEW.data_pedido),
    total_pedidos = COALESCE(total_pedidos,0) + 1,
    valor_total_compras = COALESCE(valor_total_compras,0) + COALESCE(NEW.valor,0),
    ticket_medio = (COALESCE(valor_total_compras,0) + COALESCE(NEW.valor,0))
                   / (COALESCE(total_pedidos,0) + 1),
    updated_at = now()
  WHERE id = NEW.customer_id;
  PERFORM public.ativar_cliente(NEW.customer_id, NULL, 'ERP')
    WHERE EXISTS (SELECT 1 FROM public.customers WHERE id = NEW.customer_id AND cliente_ativado = false);
  SELECT * INTO v_rot FROM public.customer_ownership_history
    WHERE customer_id = NEW.customer_id AND motivo_saida = 'EXPIROU_CICLO'
      AND data_fim >= NEW.data_pedido - v_config_credito_dias
    ORDER BY data_fim DESC LIMIT 1;
  IF FOUND THEN
    SELECT EXISTS (
      SELECT 1 FROM public.interactions AS i
      JOIN public.customers AS cu ON cu.company_id = i.company_id
      WHERE cu.id = NEW.customer_id
        AND i.usuario_responsavel_id = (SELECT vendedor_id FROM public.customers WHERE id = NEW.customer_id)
        AND i.data_interacao::date BETWEEN v_rot.data_fim AND NEW.data_pedido
    ) INTO v_teve_contato;
    IF NOT v_teve_contato THEN
      v_credito_id := v_rot.vendedor_id;
      UPDATE public.customer_purchases SET vendedor_credito_id = v_credito_id WHERE id = NEW.id;
      INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
      VALUES (NEW.customer_id, NEW.company_id, 'CREDITO_ANTERIOR', NEW.data_pedido, v_credito_id,
        jsonb_build_object('purchase_id', NEW.id, 'vendedor_atual_id', (SELECT vendedor_id FROM public.customers WHERE id = NEW.customer_id)));
    END IF;
  END IF;
  SELECT CASE WHEN COALESCE(c.total_pedidos, 0) <= 1 THEN 'QUALIFICADO' ELSE 'REATIVADO' END
    INTO v_resultado_sdr FROM public.customers AS c WHERE c.id = NEW.customer_id;
  UPDATE public.customer_sdr_history
    SET data_fim = NEW.data_pedido, resultado = v_resultado_sdr
    WHERE customer_id = NEW.customer_id AND data_fim IS NULL;
  UPDATE public.customer_purchases SET sdr_credito_id =
    (SELECT sdr_id FROM public.customer_sdr_history
       WHERE customer_id = NEW.customer_id AND resultado IN ('QUALIFICADO','REATIVADO')
       ORDER BY data_fim DESC LIMIT 1)
    WHERE id = NEW.id AND sdr_credito_id IS NULL;
  INSERT INTO public.customer_rotation_state (customer_id, segmento, proxima_rotacao_closer, updated_at)
  VALUES (NEW.customer_id, 'ATIVO', NEW.data_pedido + v_config_protecao_dias, now())
  ON CONFLICT (customer_id) DO UPDATE SET
    segmento = 'ATIVO', proxima_rotacao_closer = NEW.data_pedido + v_config_protecao_dias,
    pool_frio = false, updated_at = now();
  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, dados_extras)
  VALUES (NEW.customer_id, NEW.company_id, 'PEDIDO_ERP', NEW.data_pedido,
    jsonb_build_object('purchase_id', NEW.id, 'origem', NEW.origem, 'valor', NEW.valor));
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.update_company_search_vector()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
BEGIN
  NEW.search_vector :=
    setweight(to_tsvector('portuguese', concat_ws(' ',
      NEW.nome_crm, NEW.razao_social, NEW.nome_fantasia, NEW.ramo_atividade,
      NEW.industry, NEW.grupo_economico
    )), 'A')
    || setweight(to_tsvector('simple', concat_ws(' ',
      NEW.cnpj, NEW.cnpj_base, NEW.website, NEW.inscricao_estadual
    )), 'B');
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.update_contact_search_vector()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
BEGIN
  NEW.search_vector :=
    setweight(to_tsvector('portuguese', concat_ws(' ',
      NEW.first_name, NEW.last_name, NEW.nome_tratamento, NEW.apelido,
      NEW.assinatura_contato, NEW.role_title, NEW.cargo, NEW.departamento
    )), 'A')
    || setweight(to_tsvector('simple', concat_ws(' ',
      NEW.email, NEW.phone, NEW.whatsapp, NEW.linkedin, NEW.instagram,
      NEW.twitter, NEW.tags::text, NEW.tags_array::text
    )), 'B');
  RETURN NEW;
END;
$function$
;


-- Repoe os privilegios removidos pelos DROP acima (em producao: somente service_role).
-- CREATE FUNCTION concede EXECUTE a PUBLIC por padrao; sem o REVOKE abaixo as funcoes
-- recriadas ficariam executaveis por anon/authenticated, contrariando a ACL de producao.
REVOKE ALL ON FUNCTION public.multiplix_resolve_recipients(uuid[], uuid[], text[], text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.multiplix_resolve_recipients(uuid[], uuid[], text[], text) TO service_role;
REVOKE ALL ON FUNCTION public.multiplix_search_audience(text[], text, text, text, text[], text, integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.multiplix_search_audience(text[], text, text, text, text[], text, integer, integer) TO service_role;
