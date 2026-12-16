-- Reconciliação repositório x produção, lote B (16/12/2026): CORPO de 13 funções.
-- O corpo destas funções difere entre o que as migrations produzem e a produção. Medido caso a caso:
-- a versão da produção é a certa ou equivalente em todas:
--   * seed_lead_score_defaults: a versão do repositório exige auth.uid() = _user_id e quebraria o
--     lead-scorer, que chama com a chave de serviço (sem usuário);
--   * cleanup_behavioral_regen_queue: a do repositório recusa chamada sem usuário (servidor);
--   * singu_companies_compat_sync: a do repositório sincroniza a coluna antiga companies.name;
--   * aggregate_nlp_to_company e reset_daily_lead_counts: a checagem extra do repositório não protege
--     nada (só service_role executa) e a de aggregate usa companies.user_id, que não é a carteira;
--   * as demais diferem só em forma, espaços ou comentários.
-- Na produção esta migration não muda comportamento (só normaliza quebras de linha CRLF -> LF).
BEGIN;
CREATE OR REPLACE FUNCTION public.aggregate_nlp_to_company(p_company_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
    UPDATE public.companies
    SET 
        vak_dominant = (
            SELECT vak_dominant
            FROM public.contacts
            WHERE company_id = p_company_id AND vak_dominant IS NOT NULL
            GROUP BY vak_dominant
            ORDER BY COUNT(*) DESC, vak_dominant ASC
            LIMIT 1
        ),
        motivation_direction = (
            SELECT motivation_direction
            FROM public.contacts
            WHERE company_id = p_company_id AND motivation_direction IS NOT NULL
            GROUP BY motivation_direction
            ORDER BY COUNT(*) DESC, motivation_direction ASC
            LIMIT 1
        ),
        working_style = (
            SELECT working_style
            FROM public.contacts
            WHERE company_id = p_company_id AND working_style IS NOT NULL
            GROUP BY working_style
            ORDER BY COUNT(*) DESC, working_style ASC
            LIMIT 1
        )
    WHERE id = p_company_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.check_mtta_auto_ack_heartbeat()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  last_beat TIMESTAMPTZ;
  age_min INT;
  recent_alert BOOLEAN;
BEGIN
  SELECT MAX(timestamp) INTO last_beat
  FROM public.system_health_snapshots
  WHERE components->>'source' = 'cron_mtta_auto_ack'
    AND timestamp > now() - interval '24 hours';

  IF last_beat IS NULL THEN
    age_min := NULL;
  ELSE
    age_min := EXTRACT(EPOCH FROM (now() - last_beat)) / 60;
  END IF;

  IF age_min IS NOT NULL AND age_min <= 150 THEN
    RETURN;
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.system_alerts
    WHERE alert_type = 'mtta_auto_ack_heartbeat_stale'
      AND created_at > now() - interval '6 hours'
  ) INTO recent_alert;

  IF recent_alert THEN
    RETURN;
  END IF;

  INSERT INTO public.system_alerts (alert_type, severity, threshold_pct, consumed_pct, message, metadata)
  VALUES (
    'mtta_auto_ack_heartbeat_stale',
    'critical',
    150,
    COALESCE(age_min, 150),
    CASE
      WHEN age_min IS NULL THEN 'Cron mtta-sla-breach-auto-ack-hourly sem heartbeat nas últimas 24h'
      ELSE format('Cron mtta-sla-breach-auto-ack-hourly travado há %s min (SLA 150min)', age_min)
    END,
    jsonb_build_object(
      'age_minutes', age_min,
      'threshold_minutes', 150,
      'last_beat', last_beat,
      'cron_job', 'mtta-sla-breach-auto-ack-hourly'
    )
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.cleanup_behavioral_regen_queue(_retention_days integer DEFAULT 30, _max_attempts integer DEFAULT 5, _dead_letter_backoff_days integer DEFAULT 7)
 RETURNS TABLE(deleted_success integer, parked_dead_letter integer, retention_days integer, max_attempts integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_deleted INTEGER := 0;
  v_parked  INTEGER := 0;
BEGIN
  -- Somente admins podem chamar via API. service_role bypassa por default.
  IF auth.uid() IS NOT NULL AND NOT public.has_role(auth.uid(), 'admin') THEN
    RAISE EXCEPTION 'acesso negado: requer admin';
  END IF;

  -- 1) Remove linhas processadas com sucesso há mais de _retention_days
  WITH d AS (
    DELETE FROM public.behavioral_profile_regen_queue
    WHERE last_error IS NULL
      AND last_processed_at IS NOT NULL
      AND last_processed_at < now() - make_interval(days => _retention_days)
    RETURNING 1
  )
  SELECT count(*)::int INTO v_deleted FROM d;

  -- 2) "Dead letter": itens que estouraram _max_attempts recebem next_run_at
  --    empurrado para longe (evita loop do cron), mas ficam visíveis na auditoria.
  WITH p AS (
    UPDATE public.behavioral_profile_regen_queue
    SET next_run_at = now() + make_interval(days => _dead_letter_backoff_days),
        updated_at  = now()
    WHERE attempts >= _max_attempts
      AND last_error IS NOT NULL
      AND next_run_at < now() + interval '1 day'
    RETURNING 1
  )
  SELECT count(*)::int INTO v_parked FROM p;

  RETURN QUERY SELECT v_deleted, v_parked, _retention_days, _max_attempts;
END;
$function$;

CREATE OR REPLACE FUNCTION public.compute_account_health(_account_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _account public.cs_accounts;
  _weighted_sum NUMERIC := 0;
  _weight_total NUMERIC := 0;
  _final_score INT := 50;
  _signal RECORD;
  _decay NUMERIC;
  _days_ago NUMERIC;
  _previous_score INT;
  _trend TEXT := 'stable';
  _breakdown JSONB := '{}'::jsonb;
  _category_sums JSONB := '{}'::jsonb;
BEGIN
  SELECT * INTO _account FROM public.cs_accounts WHERE id = _account_id;
  IF _account.id IS NULL THEN
    RAISE EXCEPTION 'Account not found';
  END IF;
  IF auth.uid() IS NULL OR auth.uid() <> _account.user_id THEN
    RAISE EXCEPTION 'Forbidden';
  END IF;

  _previous_score := _account.health_score;

  FOR _signal IN
    SELECT signal_type, score, weight, captured_at
    FROM public.cs_health_signals
    WHERE account_id = _account_id
      AND captured_at >= now() - INTERVAL '90 days'
  LOOP
    _days_ago := EXTRACT(EPOCH FROM (now() - _signal.captured_at)) / 86400.0;
    _decay := exp(-_days_ago / 45.0); -- meia-vida ~31 dias
    _weighted_sum := _weighted_sum + (_signal.score * _signal.weight * _decay);
    _weight_total := _weight_total + (_signal.weight * _decay);
  END LOOP;

  IF _weight_total > 0 THEN
    _final_score := GREATEST(0, LEAST(100, ROUND(_weighted_sum / _weight_total)::INT));
  END IF;

  IF _final_score - _previous_score >= 5 THEN
    _trend := 'up';
  ELSIF _previous_score - _final_score >= 5 THEN
    _trend := 'down';
  END IF;

  UPDATE public.cs_accounts
  SET health_score = _final_score,
      health_trend = _trend,
      last_health_recalc_at = now(),
      lifecycle_stage = CASE
        WHEN _final_score < 40 THEN 'at_risk'
        WHEN lifecycle_stage = 'at_risk' AND _final_score >= 60 THEN 'mature'
        ELSE lifecycle_stage
      END
  WHERE id = _account_id;

  RETURN jsonb_build_object(
    'account_id', _account_id,
    'previous_score', _previous_score,
    'new_score', _final_score,
    'trend', _trend,
    'signals_considered', (SELECT COUNT(*) FROM public.cs_health_signals WHERE account_id = _account_id AND captured_at >= now() - INTERVAL '90 days')
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_carga_atual_closer(p_vendedor_id integer)
 RETURNS integer
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT count(*)::integer
  FROM public.customers c
  LEFT JOIN public.customer_rotation_state s ON s.customer_id = c.id
  WHERE c.vendedor_id = p_vendedor_id
    AND c.deleted_at IS NULL
    AND COALESCE(s.segmento, 'NAO_ATIVADO') IN ('NAO_ATIVADO', 'INATIVO');
$function$;

CREATE OR REPLACE FUNCTION public.fn_proximo_sdr(p_customer_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_state RECORD;
  v_candidato_id integer;
BEGIN
  SELECT * INTO v_customer FROM public.customers WHERE id = p_customer_id AND deleted_at IS NULL;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.users WHERE participa_rodizio_sdr AND is_active) THEN
    RETURN NULL;
  END IF;

  SELECT * INTO v_state FROM public.customer_rotation_state WHERE customer_id = p_customer_id;
  IF NOT FOUND THEN
    INSERT INTO public.customer_rotation_state (customer_id)
    VALUES (p_customer_id)
    RETURNING * INTO v_state;
  END IF;

  SELECT u.id INTO v_candidato_id
  FROM public.users u
  JOIN public.sdr_closer_assignments a ON a.sdr_id = u.id
  WHERE u.participa_rodizio_sdr AND u.is_active
    AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
    AND NOT (u.id = ANY(COALESCE(v_state.sdrs_visitados, '{}')))
    AND a.closer_id = v_customer.vendedor_id
    AND a.ativo
  ORDER BY u.ordem_rodizio ASC NULLS LAST
  LIMIT 1;

  IF v_candidato_id IS NULL THEN
    SELECT u.id INTO v_candidato_id
    FROM public.users u
    WHERE u.participa_rodizio_sdr AND u.is_active
      AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
      AND NOT (u.id = ANY(COALESCE(v_state.sdrs_visitados, '{}')))
    ORDER BY u.ordem_rodizio ASC NULLS LAST
    LIMIT 1;
  END IF;

  IF v_candidato_id IS NULL THEN
    UPDATE public.customer_rotation_state
    SET ciclo_sdr = ciclo_sdr + 1, sdrs_visitados = '{}', updated_at = now()
    WHERE customer_id = p_customer_id;

    SELECT u.id INTO v_candidato_id
    FROM public.users u
    WHERE u.participa_rodizio_sdr AND u.is_active
      AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
    ORDER BY u.ordem_rodizio ASC NULLS LAST
    LIMIT 1;
  END IF;

  RETURN v_candidato_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_valida_dominio_signup()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_dominios text;
  v_dominio_email text;
BEGIN
  SELECT valor INTO v_dominios FROM public.config_regras_negocio
   WHERE chave = 'DOMINIOS_SIGNUP_PERMITIDOS';

  -- Fail-closed de propósito: sem config, ninguém novo entra. Não afeta login de quem já existe
  -- (login não faz INSERT em auth.users), então o pior caso é cadastro bloqueado, nunca empresa parada.
  v_dominio_email := lower(split_part(COALESCE(NEW.email, ''), '@', 2));

  IF v_dominio_email = '' OR NOT (
    v_dominio_email = ANY (
      SELECT btrim(lower(d)) FROM unnest(string_to_array(COALESCE(v_dominios, ''), ',')) AS d
      WHERE btrim(d) <> ''
    )
  ) THEN
    RAISE EXCEPTION 'Cadastro não autorizado para este e-mail. Fale com o administrador do Singu.'
      USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.merge_records_atomically(p_entity text, p_primary_id uuid, p_secondary_id uuid, p_field_overrides jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_owner uuid := auth.uid();
  v_primary record;
  v_secondary record;
  v_field text;
  v_type text;
  v_filter text;
  v_assignments text := '';
  v_columns text := '';
  v_relation record;
  v_scope record;
  v_scope_count integer;
  v_other_owner boolean;
  v_parent uuid;
  v_parent_owner uuid;
  v_ancestors uuid[];
  v_count integer;
  v_moved integer := 0;
  v_moved_by_table jsonb := '{}'::jsonb;
BEGIN
  IF auth.role() IS DISTINCT FROM 'authenticated' OR v_owner IS NULL THEN
    RAISE EXCEPTION 'Autenticação obrigatória' USING ERRCODE = '42501';
  END IF;
  IF p_entity IS NULL OR p_entity NOT IN ('contacts', 'companies') OR p_primary_id IS NULL
     OR p_secondary_id IS NULL OR p_primary_id = p_secondary_id THEN
    RAISE EXCEPTION 'Entidade ou identificadores inválidos' USING ERRCODE = '22023';
  END IF;
  IF jsonb_typeof(p_field_overrides) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'Substituições devem ser um objeto' USING ERRCODE = '22023';
  END IF;

  IF p_entity = 'companies' AND p_field_overrides ? 'nome_crm'
     AND (
       jsonb_typeof(p_field_overrides->'nome_crm') IS DISTINCT FROM 'string'
       OR NULLIF(regexp_replace(
            p_field_overrides->>'nome_crm',
            '[\s' || chr(160) || chr(5760) ||
            chr(8192) || chr(8193) || chr(8194) || chr(8195) || chr(8196) ||
            chr(8197) || chr(8198) || chr(8199) || chr(8200) || chr(8201) ||
            chr(8202) || chr(8232) || chr(8233) || chr(8239) || chr(8287) ||
            chr(12288) || chr(65279) || ']',
            '', 'g'), '') IS NULL
     ) THEN
    RAISE EXCEPTION 'Override de nome_crm deve ser texto não vazio' USING ERRCODE = '22023';
  END IF;
  IF p_entity = 'contacts' AND p_field_overrides ? 'first_name'
     AND (
       jsonb_typeof(p_field_overrides->'first_name') IS DISTINCT FROM 'string'
       OR NULLIF(regexp_replace(
            p_field_overrides->>'first_name',
            '[\s' || chr(160) || chr(5760) ||
            chr(8192) || chr(8193) || chr(8194) || chr(8195) || chr(8196) ||
            chr(8197) || chr(8198) || chr(8199) || chr(8200) || chr(8201) ||
            chr(8202) || chr(8232) || chr(8233) || chr(8239) || chr(8287) ||
            chr(12288) || chr(65279) || ']',
            '', 'g'), '') IS NULL
     ) THEN
    RAISE EXCEPTION 'Override de first_name deve ser texto não vazio' USING ERRCODE = '22023';
  END IF;

  IF p_entity = 'contacts' THEN
    PERFORM 1 FROM public.contacts
    WHERE id IN (p_primary_id, p_secondary_id) ORDER BY id FOR UPDATE;
    SELECT * INTO v_primary FROM public.contacts WHERE id = p_primary_id;
    SELECT * INTO v_secondary FROM public.contacts WHERE id = p_secondary_id;
  ELSE
    PERFORM 1 FROM public.companies
    WHERE id IN (p_primary_id, p_secondary_id) ORDER BY id FOR UPDATE;
    SELECT * INTO v_primary FROM public.companies WHERE id = p_primary_id;
    SELECT * INTO v_secondary FROM public.companies WHERE id = p_secondary_id;
  END IF;
  IF v_primary.id IS NULL OR v_secondary.id IS NULL
     OR v_primary.user_id IS DISTINCT FROM v_owner
     OR v_secondary.user_id IS DISTINCT FROM v_owner THEN
    RAISE EXCEPTION 'Registros inexistentes ou pertencentes a outro usuário' USING ERRCODE = '42501';
  END IF;
  IF v_primary.deleted_at IS NOT NULL THEN
    RAISE EXCEPTION 'Registro principal excluído' USING ERRCODE = '55000';
  END IF;
  IF v_secondary.deleted_at IS NOT NULL THEN
    IF p_entity = 'contacts' THEN
      IF v_secondary.duplicate_of = p_primary_id AND EXISTS (
        SELECT 1 FROM public.audit_log AS audit
        WHERE audit.user_id = v_owner AND audit.entity_type = p_entity
          AND audit.entity_id = p_primary_id
          AND audit.old_data->>'merged_from' = p_secondary_id::text
          AND audit.new_data->>'operation' = 'merge'
      ) THEN
        RETURN jsonb_build_object('success', true, 'primary_id', p_primary_id,
          'secondary_id', p_secondary_id, 'already_merged', true);
      END IF;
    ELSIF v_secondary.merge_notes->>'merged_into' = p_primary_id::text AND EXISTS (
      SELECT 1 FROM public.audit_log AS audit
      WHERE audit.user_id = v_owner AND audit.entity_type = p_entity
        AND audit.entity_id = p_primary_id
        AND audit.old_data->>'merged_from' = p_secondary_id::text
        AND audit.new_data->>'operation' = 'merge'
    ) THEN
      RETURN jsonb_build_object('success', true, 'primary_id', p_primary_id,
        'secondary_id', p_secondary_id, 'already_merged', true);
    END IF;
    RAISE EXCEPTION 'Registro secundário indisponível' USING ERRCODE = '55000';
  END IF;

  IF p_entity = 'contacts' AND p_field_overrides ? 'company_id'
     AND p_field_overrides->>'company_id' IS NOT NULL
     AND NOT EXISTS (
       SELECT 1 FROM public.companies
       WHERE id = (p_field_overrides->>'company_id')::uuid
         AND user_id = v_owner AND deleted_at IS NULL
     ) THEN
    RAISE EXCEPTION 'Empresa da substituição indisponível' USING ERRCODE = '42501';
  END IF;
  FOR v_field IN SELECT jsonb_object_keys(p_field_overrides) LOOP
    IF (p_entity = 'contacts' AND v_field NOT IN (
        'first_name', 'last_name', 'email', 'phone', 'role_title', 'company_id',
        'whatsapp', 'linkedin', 'instagram', 'notes', 'family_info'))
       OR (p_entity = 'companies' AND v_field NOT IN (
        'nome_crm', 'cnpj', 'industry', 'website', 'notes', 'tags')) THEN
      RAISE EXCEPTION 'Campo não permitido: %', v_field USING ERRCODE = '22023';
    END IF;
    SELECT a.atttypid::regtype::text INTO v_type
    FROM pg_catalog.pg_attribute AS a
    WHERE a.attrelid = format('public.%I', p_entity)::regclass
      AND a.attname = v_field AND NOT a.attisdropped;
    IF v_type IS NULL THEN
      RAISE EXCEPTION 'Campo não encontrado: %', v_field USING ERRCODE = '42703';
    END IF;
    v_assignments := concat_ws(', ', NULLIF(v_assignments, ''), format('%I = patch.%I', v_field, v_field));
    v_columns := concat_ws(', ', NULLIF(v_columns, ''), format('%I %s', v_field, v_type));
  END LOOP;
  IF v_assignments <> '' THEN
    EXECUTE format('UPDATE public.%I AS target SET %s FROM jsonb_to_record($1) AS patch(%s)
      WHERE target.id = $2 AND target.user_id = $3', p_entity, v_assignments, v_columns)
    USING p_field_overrides, p_primary_id, v_owner;
  END IF;
  IF p_entity = 'contacts' AND EXISTS (
      SELECT 1 FROM public.contacts WHERE id = p_primary_id
        AND NULLIF(btrim(first_name), '') IS NULL
    ) OR p_entity = 'companies' AND EXISTS (
      SELECT 1 FROM public.companies WHERE id = p_primary_id
        AND NULLIF(btrim(nome_crm), '') IS NULL
    ) THEN
    RAISE EXCEPTION 'Nome principal obrigatório' USING ERRCODE = '23514';
  END IF;

  FOR v_relation IN
    SELECT n.nspname, child.relname, attribute.attname,
      attribute.atttypid::regtype::text AS attribute_type,
      EXISTS (SELECT 1 FROM pg_catalog.pg_attribute AS owner_column
        WHERE owner_column.attrelid = child.oid
          AND owner_column.attname = 'user_id' AND owner_column.atttypid = 'uuid'::regtype
          AND NOT owner_column.attisdropped) AS has_owner,
      EXISTS (SELECT 1 FROM pg_catalog.pg_index AS unique_reference
        WHERE unique_reference.indrelid = child.oid AND unique_reference.indisunique
          AND unique_reference.indnkeyatts = 1 AND unique_reference.indkey[0] = attribute.attnum
          AND unique_reference.indpred IS NULL AND unique_reference.indexprs IS NULL
      ) AS has_unique_reference
    FROM pg_catalog.pg_class AS child
    JOIN pg_catalog.pg_namespace AS n ON n.oid = child.relnamespace
    JOIN pg_catalog.pg_attribute AS attribute
      ON attribute.attrelid = child.oid
    WHERE n.nspname = 'public' AND child.relkind IN ('r', 'p')
      AND child.oid <> format('public.%I', p_entity)::regclass
      AND child.relname <> 'audit_log'
      AND attribute.attnum > 0 AND NOT attribute.attisdropped
      AND (
        attribute.attname = CASE p_entity WHEN 'contacts' THEN 'contact_id' ELSE 'company_id' END
          AND attribute.atttypid = 'uuid'::regtype
        OR EXISTS (
          SELECT 1 FROM pg_catalog.pg_constraint AS constraint_row
          JOIN pg_catalog.pg_attribute AS parent_id
            ON parent_id.attrelid = constraint_row.confrelid
              AND parent_id.attnum = constraint_row.confkey[1] AND parent_id.attname = 'id'
          WHERE constraint_row.contype = 'f' AND cardinality(constraint_row.conkey) = 1
            AND constraint_row.conrelid = child.oid AND constraint_row.conkey[1] = attribute.attnum
            AND constraint_row.confrelid = format('public.%I', p_entity)::regclass
        )
        OR attribute.attname = 'entity_id'
          AND attribute.atttypid IN ('uuid'::regtype, 'text'::regtype)
          AND (EXISTS (SELECT 1 FROM pg_catalog.pg_attribute AS entity_type
            WHERE entity_type.attrelid = child.oid AND entity_type.attname = 'entity_type'
              AND NOT entity_type.attisdropped) OR child.relname = 'custom_field_values')
      )
    ORDER BY n.nspname, child.relname, attribute.attname
  LOOP
    v_filter := CASE WHEN v_relation.attname = 'entity_id' THEN
      CASE WHEN v_relation.relname = 'custom_field_values' THEN
        format(' AND EXISTS (SELECT 1 FROM public.custom_fields AS definition
          WHERE definition.id = child.custom_field_id
            AND definition.entity_type::text IN (%L, %L)
            AND (definition.user_id = %L::uuid OR definition.user_id IS NULL))',
          p_entity, CASE p_entity WHEN 'contacts' THEN 'contact' ELSE 'company' END, v_owner)
      ELSE format(' AND child.entity_type::text IN (%L, %L)', p_entity,
        CASE p_entity WHEN 'contacts' THEN 'contact' ELSE 'company' END) END
      ELSE '' END;
    EXECUTE format('SELECT 1 FROM %I.%I AS child WHERE child.%I = $1::%s %s
      ORDER BY child.ctid FOR UPDATE',
      v_relation.nspname, v_relation.relname, v_relation.attname, v_relation.attribute_type, v_filter)
    USING p_secondary_id;
    IF NOT v_relation.has_owner THEN
      v_scope_count := 0;
      FOR v_scope IN
        SELECT parent_namespace.nspname, parent.relname,
          child_column.attname AS child_column, parent_column.attname AS parent_column
        FROM pg_catalog.pg_constraint AS scope_fk
        JOIN pg_catalog.pg_class AS parent ON parent.oid = scope_fk.confrelid
        JOIN pg_catalog.pg_namespace AS parent_namespace ON parent_namespace.oid = parent.relnamespace
        JOIN pg_catalog.pg_attribute AS child_column
          ON child_column.attrelid = scope_fk.conrelid AND child_column.attnum = scope_fk.conkey[1]
        JOIN pg_catalog.pg_attribute AS parent_column
          ON parent_column.attrelid = scope_fk.confrelid AND parent_column.attnum = scope_fk.confkey[1]
        WHERE scope_fk.contype = 'f' AND cardinality(scope_fk.conkey) = 1
          AND scope_fk.conrelid = format('%I.%I', v_relation.nspname, v_relation.relname)::regclass
          AND EXISTS (SELECT 1 FROM pg_catalog.pg_attribute AS owner_column
            WHERE owner_column.attrelid = scope_fk.confrelid
              AND owner_column.attname = 'user_id' AND owner_column.atttypid = 'uuid'::regtype
              AND NOT owner_column.attisdropped)
      LOOP
        v_scope_count := v_scope_count + 1;
        EXECUTE format('SELECT EXISTS (SELECT 1 FROM %I.%I AS child
          LEFT JOIN %I.%I AS parent ON child.%I = parent.%I
          WHERE child.%I = $1::%s %s
            AND (child.%I IS NULL OR parent.user_id IS DISTINCT FROM $2))',
          v_relation.nspname, v_relation.relname, v_scope.nspname, v_scope.relname,
          v_scope.child_column, v_scope.parent_column, v_relation.attname,
          v_relation.attribute_type, v_filter, v_scope.child_column)
        INTO v_other_owner USING p_secondary_id, v_owner;
        IF v_other_owner THEN
          RAISE EXCEPTION 'Vínculo indireto de outro proprietário: %.%',
            v_relation.nspname, v_relation.relname USING ERRCODE = '42501';
        END IF;
      END LOOP;
      IF v_relation.attname = 'entity_id' AND v_scope_count = 0 THEN
        EXECUTE format('SELECT EXISTS (SELECT 1 FROM %I.%I AS child
          WHERE child.%I = $1::%s %s)',
          v_relation.nspname, v_relation.relname, v_relation.attname,
          v_relation.attribute_type, v_filter)
        INTO v_other_owner USING p_secondary_id;
        IF v_other_owner THEN
          RAISE EXCEPTION 'Vínculo polimórfico sem proprietário: %.%',
            v_relation.nspname, v_relation.relname USING ERRCODE = '42501';
        END IF;
      END IF;
    ELSE
      EXECUTE format('SELECT EXISTS (SELECT 1 FROM %I.%I AS child
        WHERE child.%I = $1::%s %s AND child.user_id IS DISTINCT FROM $2)',
        v_relation.nspname, v_relation.relname, v_relation.attname, v_relation.attribute_type, v_filter)
      INTO v_other_owner USING p_secondary_id, v_owner;
      IF v_other_owner THEN
        RAISE EXCEPTION 'Vínculo de outro proprietário: %.%',
          v_relation.nspname, v_relation.relname USING ERRCODE = '42501';
      END IF;
    END IF;
    IF p_entity = 'companies' AND v_relation.relname = 'company_emails'
       AND v_relation.attname = 'company_id' THEN
      UPDATE public.company_emails AS child SET company_id = p_primary_id
      WHERE child.company_id = p_secondary_id
        AND NOT EXISTS (SELECT 1 FROM public.company_emails AS existing
          WHERE existing.company_id = p_primary_id
            AND lower(existing.email::text) = lower(child.email::text));
    ELSIF p_entity = 'companies' AND v_relation.relname = 'company_phones'
       AND v_relation.attname = 'company_id' THEN
      UPDATE public.company_phones AS child SET company_id = p_primary_id
      WHERE child.company_id = p_secondary_id
        AND NOT EXISTS (SELECT 1 FROM public.company_phones AS existing
          WHERE existing.company_id = p_primary_id
            AND existing.numero_normalizado = child.numero_normalizado);
    ELSIF v_relation.has_unique_reference THEN
      EXECUTE format('UPDATE %I.%I AS child SET %I = $1::%s
        WHERE child.%I = $2::%s %s %s AND NOT EXISTS (
          SELECT 1 FROM %I.%I AS existing WHERE existing.%I = $1::%s
        )', v_relation.nspname, v_relation.relname, v_relation.attname, v_relation.attribute_type,
        v_relation.attname, v_relation.attribute_type, v_filter,
        CASE WHEN v_relation.has_owner THEN 'AND child.user_id = $3' ELSE '' END,
        v_relation.nspname, v_relation.relname, v_relation.attname, v_relation.attribute_type)
      USING p_primary_id, p_secondary_id, v_owner;
    ELSIF v_relation.has_owner THEN
      EXECUTE format('UPDATE %I.%I AS child SET %I = $1::%s
        WHERE child.%I = $2::%s %s AND child.user_id = $3',
        v_relation.nspname, v_relation.relname, v_relation.attname, v_relation.attribute_type,
        v_relation.attname, v_relation.attribute_type, v_filter)
      USING p_primary_id, p_secondary_id, v_owner;
    ELSE
      EXECUTE format('UPDATE %I.%I AS child SET %I = $1::%s WHERE child.%I = $2::%s %s',
        v_relation.nspname, v_relation.relname, v_relation.attname, v_relation.attribute_type,
        v_relation.attname, v_relation.attribute_type, v_filter)
      USING p_primary_id, p_secondary_id;
    END IF;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_moved := v_moved + v_count;
    v_moved_by_table := v_moved_by_table || jsonb_build_object(v_relation.relname,
      coalesce((v_moved_by_table->>v_relation.relname)::integer, 0) + v_count);
  END LOOP;

  FOR v_relation IN
      SELECT attribute.attname
      FROM pg_catalog.pg_constraint AS constraint_row
      JOIN pg_catalog.pg_attribute AS attribute
        ON attribute.attrelid = constraint_row.conrelid
          AND attribute.attnum = constraint_row.conkey[1]
      WHERE constraint_row.contype = 'f'
        AND cardinality(constraint_row.conkey) = 1
        AND constraint_row.conrelid = format('public.%I', p_entity)::regclass
        AND constraint_row.confrelid = format('public.%I', p_entity)::regclass
      ORDER BY attribute.attname
    LOOP
      v_parent := p_primary_id;
      v_ancestors := '{}'::uuid[];
      WHILE v_parent IS NOT NULL LOOP
        IF v_parent = p_secondary_id OR v_parent = ANY(v_ancestors) THEN
          RAISE EXCEPTION 'Mesclagem criaria relação circular: %',
            v_relation.attname USING ERRCODE = '23514';
        END IF;
        v_ancestors := array_append(v_ancestors, v_parent);
        EXECUTE format('SELECT %I, user_id FROM public.%I WHERE id = $1 FOR UPDATE',
          v_relation.attname, p_entity)
        INTO v_parent, v_parent_owner USING v_parent;
        IF v_parent_owner IS DISTINCT FROM v_owner THEN
          RAISE EXCEPTION 'Ancestral de outro proprietário' USING ERRCODE = '42501';
        END IF;
      END LOOP;
      EXECUTE format('SELECT 1 FROM public.%I WHERE %I = $1 ORDER BY id FOR UPDATE',
        p_entity, v_relation.attname) USING p_secondary_id;
      EXECUTE format('SELECT EXISTS (SELECT 1 FROM public.%I
        WHERE %I = $1 AND user_id IS DISTINCT FROM $2)', p_entity, v_relation.attname)
      INTO v_other_owner USING p_secondary_id, v_owner;
      IF v_other_owner THEN
        RAISE EXCEPTION 'Relação pertence a outro usuário' USING ERRCODE = '42501';
      END IF;
      EXECUTE format('UPDATE public.%I SET %I = $1
        WHERE id <> $2 AND %I = $3 AND user_id = $4',
        p_entity, v_relation.attname, v_relation.attname)
      USING p_primary_id, p_secondary_id, p_secondary_id, v_owner;
      GET DIAGNOSTICS v_count = ROW_COUNT;
      v_moved := v_moved + v_count;
      v_moved_by_table := v_moved_by_table || jsonb_build_object(p_entity,
        coalesce((v_moved_by_table->>p_entity)::integer, 0) + v_count);
    END LOOP;

  IF p_entity = 'contacts' THEN
    UPDATE public.contacts SET deleted_at = now(), is_duplicate = true, duplicate_of = p_primary_id
    WHERE id = p_secondary_id AND user_id = v_owner;
  ELSE
    UPDATE public.companies SET deleted_at = now(),
      merge_notes = coalesce(merge_notes, '{}'::jsonb) ||
        jsonb_build_object('merged_into', p_primary_id)
    WHERE id = p_secondary_id AND user_id = v_owner;
  END IF;
  INSERT INTO public.audit_log (
    user_id, action, entity_type, entity_id, table_name, record_id, old_data, new_data
  ) VALUES (
    v_owner, 'UPDATE', p_entity, p_primary_id, p_entity, p_primary_id::text,
    jsonb_build_object('merged_from', p_secondary_id, 'primary', to_jsonb(v_primary),
      'secondary', to_jsonb(v_secondary)),
    jsonb_build_object('operation', 'merge', 'overrides', p_field_overrides,
      'relations_moved', v_moved, 'relations_by_table', v_moved_by_table)
  );
  RETURN jsonb_build_object('success', true, 'primary_id', p_primary_id,
    'secondary_id', p_secondary_id, 'relations_moved', v_moved,
    'relations_by_table', v_moved_by_table, 'already_merged', false);
END;
$function$;

CREATE OR REPLACE FUNCTION public.multiplix_list_ramos()
 RETURNS TABLE(ramo_atividade text, total bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT COALESCE(NULLIF(trim(c.ramo_atividade), ''), 'Não informado') AS ramo_atividade,
         count(*)::bigint AS total
  FROM public.companies c
  WHERE c.deleted_at IS NULL AND c.status = 'ativo'
  GROUP BY 1
  ORDER BY total DESC;
$function$;

CREATE OR REPLACE FUNCTION public.reset_daily_lead_counts()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  affected integer;
BEGIN
  UPDATE public.sales_team_members
  SET leads_today = 0, leads_today_reset_at = now()
  WHERE leads_today_reset_at IS NULL 
     OR leads_today_reset_at::date < CURRENT_DATE;
  GET DIAGNOSTICS affected = ROW_COUNT;
  RETURN affected;
END;
$function$;

CREATE OR REPLACE FUNCTION public.seed_lead_score_defaults(_user_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  INSERT INTO public.lead_score_thresholds (user_id, grade, min_score) VALUES
    (_user_id, 'A', 80),
    (_user_id, 'B', 60),
    (_user_id, 'C', 40),
    (_user_id, 'D', 0)
  ON CONFLICT (user_id, grade) DO NOTHING;

  INSERT INTO public.lead_score_rules (user_id, dimension, signal_key, weight, decay_days) VALUES
    (_user_id, 'fit', 'company_present', 10, 365),
    (_user_id, 'fit', 'role_present', 8, 365),
    (_user_id, 'fit', 'email_present', 5, 365),
    (_user_id, 'fit', 'phone_present', 5, 365),
    (_user_id, 'engagement', 'interaction', 3, 30),
    (_user_id, 'engagement', 'recent_interaction_7d', 10, 14),
    (_user_id, 'engagement', 'email_open', 2, 14),
    (_user_id, 'engagement', 'email_click', 5, 14),
    (_user_id, 'engagement', 'email_reply', 12, 30),
    (_user_id, 'engagement', 'sequence_completed', 8, 30),
    (_user_id, 'intent', 'page_view', 2, 14),
    (_user_id, 'intent', 'pricing_view', 8, 14),
    (_user_id, 'intent', 'demo_request', 15, 30),
    (_user_id, 'intent', 'form_submit', 10, 21),
    (_user_id, 'intent', 'email_click', 4, 14),
    (_user_id, 'intent', 'content_download', 6, 21),
    (_user_id, 'relationship', 'relationship_score', 1, 60)
  ON CONFLICT (user_id, dimension, signal_key) DO NOTHING;
END;
$function$;

CREATE OR REPLACE FUNCTION public.singu_companies_compat_sync()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  -- Garante nome_crm sempre preenchido
  IF NEW.nome_crm IS NULL THEN
    NEW.nome_crm := COALESCE(NEW.nome_fantasia, NEW.razao_social, 'Empresa sem nome');
  END IF;

  -- Sync industry ↔ ramo_atividade
  IF NEW.industry IS NULL AND NEW.ramo_atividade IS NOT NULL THEN
    NEW.industry := NEW.ramo_atividade;
  ELSIF NEW.ramo_atividade IS NULL AND NEW.industry IS NOT NULL THEN
    NEW.ramo_atividade := NEW.industry;
  END IF;

  -- Normalizar financial_health
  IF NEW.financial_health IS NOT NULL THEN
    NEW.financial_health := CASE
      WHEN NEW.financial_health = ANY(ARRAY['growing','stable','cutting','unknown']) THEN NEW.financial_health
      WHEN NEW.financial_health ILIKE '%cresc%' OR NEW.financial_health ILIKE '%grow%' OR NEW.financial_health ILIKE '%bom%' THEN 'growing'
      WHEN NEW.financial_health ILIKE '%estav%' OR NEW.financial_health ILIKE '%stab%' OR NEW.financial_health ILIKE '%ok%' THEN 'stable'
      WHEN NEW.financial_health ILIKE '%cort%' OR NEW.financial_health ILIKE '%cut%' OR NEW.financial_health ILIKE '%ruim%' OR NEW.financial_health ILIKE '%crise%' THEN 'cutting'
      ELSE 'unknown'
    END;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$function$;

COMMIT;

-- DOWN MIGRATION (Rollback): não há o que desfazer na produção (os corpos já eram estes).
