-- Alinha a nulabilidade das colunas ao que producao aceita.
--
-- Medicao de 2026-12-08 em pgxfvjmuubtbowutlide x replay das migrations: das 6.355
-- colunas que existem nos dois bancos, 145 tem NOT NULL no replay e sao anulaveis em
-- producao. O efeito e o oposto de "mais seguro": qualquer INSERT que producao aceita
-- (pipeline sem user_id, rfm_segment_config sem segment_key, deal sem created_at...) e
-- recusado num banco criado pelas migrations ÃƒÂ¢Ã¢â€šÂ¬Ã¢â‚¬Â foi exatamente o que travou o seed dos
-- catalogos de referencia em 20261207430000.
--
-- Cada ALTER e guardado por existencia da coluna e por nao ser chave primaria, entao em
-- producao o script e no-op (as colunas ja sao anulaveis) e onde a coluna nao existe ele
-- nao quebra.

DO $nn$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'access_blocked_log' AND a.attname = 'reason'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.access_blocked_log ALTER COLUMN reason DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'activities' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.activities ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'activities' AND a.attname = 'entity_type'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.activities ALTER COLUMN entity_type DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'ai_chat_threads' AND a.attname = 'last_message_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.ai_chat_threads ALTER COLUMN last_message_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'ai_chat_threads' AND a.attname = 'title'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.ai_chat_threads ALTER COLUMN title DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'ai_recommendation_audit_logs_v2' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.ai_recommendation_audit_logs_v2 ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'alerts' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.alerts ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'audit_log' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.audit_log ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'audit_log' AND a.attname = 'entity_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.audit_log ALTER COLUMN entity_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'audit_log' AND a.attname = 'entity_type'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.audit_log ALTER COLUMN entity_type DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'campaign_recipients' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.campaign_recipients ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'churn_risk_scores' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.churn_risk_scores ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'city_whitelist' AND a.attname = 'city'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.city_whitelist ALTER COLUMN city DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'companies' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.companies ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'companies' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.companies ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'companies' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.companies ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'competitors' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.competitors ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'contacts' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.contacts ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'contacts' AND a.attname = 'first_name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.contacts ALTER COLUMN first_name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'contacts' AND a.attname = 'last_name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.contacts ALTER COLUMN last_name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'contacts' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.contacts ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'csat_surveys' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.csat_surveys ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'custom_field_values' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.custom_field_values ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'custom_field_values' AND a.attname = 'custom_field_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.custom_field_values ALTER COLUMN custom_field_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'custom_field_values' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.custom_field_values ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'custom_field_values' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.custom_field_values ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'custom_fields' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.custom_fields ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'custom_fields' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.custom_fields ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'deals' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.deals ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'deals' AND a.attname = 'status'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.deals ALTER COLUMN status DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'deals' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.deals ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'closing_techniques'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN closing_techniques DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'communication_style'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN communication_style DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'core_drive'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN core_drive DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'core_fear'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN core_fear DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'decision_making_style'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN decision_making_style DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'detailed_description'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN detailed_description DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'ideal_environment'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN ideal_environment DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'objection_handling'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN objection_handling DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'preferred_pace'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN preferred_pace DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'short_description'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN short_description DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'under_pressure'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN under_pressure DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'document_signatures' AND a.attname = 'rendered_html'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.document_signatures ALTER COLUMN rendered_html DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'document_templates' AND a.attname = 'content_html'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.document_templates ALTER COLUMN content_html DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'document_templates' AND a.attname = 'is_active'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.document_templates ALTER COLUMN is_active DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'document_templates' AND a.attname = 'usage_count'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.document_templates ALTER COLUMN usage_count DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'documents' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.documents ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'documents' AND a.attname = 'name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.documents ALTER COLUMN name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'follow_up_approvals_v2' AND a.attname = 'channel'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.follow_up_approvals_v2 ALTER COLUMN channel DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'follow_up_approvals_v2' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.follow_up_approvals_v2 ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'follow_up_approvals_v2' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.follow_up_approvals_v2 ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'follow_up_approvals_v2' AND a.attname = 'status'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.follow_up_approvals_v2 ALTER COLUMN status DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'follow_up_approvals_v2' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.follow_up_approvals_v2 ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'geo_allowed_countries' AND a.attname = 'country_name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.geo_allowed_countries ALTER COLUMN country_name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'handoff_requests' AND a.attname = 'from_member_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.handoff_requests ALTER COLUMN from_member_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'interactions' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.interactions ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'interactions' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.interactions ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'interactions' AND a.attname = 'title'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.interactions ALTER COLUMN title DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'interactions' AND a.attname = 'type'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.interactions ALTER COLUMN type DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'interactions' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.interactions ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'knowledge_base_articles' AND a.attname = 'category'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.knowledge_base_articles ALTER COLUMN category DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_routing_rules' AND a.attname = 'conditions'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN conditions DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_routing_rules' AND a.attname = 'is_active'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN is_active DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_routing_rules' AND a.attname = 'role_filter'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN role_filter DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_config' AND a.attname = 'auto_recalculate'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_config ALTER COLUMN auto_recalculate DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_config' AND a.attname = 'recalculate_interval_hours'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_config ALTER COLUMN recalculate_interval_hours DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_history' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_history' AND a.attname = 'engagement_score'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN engagement_score DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_history' AND a.attname = 'fit_score'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN fit_score DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_history' AND a.attname = 'grade'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN grade DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_history' AND a.attname = 'total_score'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN total_score DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_score_history' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_scores' AND a.attname = 'factors'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN factors DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'login_attempts' AND a.attname = 'email'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.login_attempts ALTER COLUMN email DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lux_webhook_config' AND a.attname = 'entity_type'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.lux_webhook_config ALTER COLUMN entity_type DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'meeting_summaries' AND a.attname = 'interaction_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.meeting_summaries ALTER COLUMN interaction_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'notifications' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.notifications ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'notifications' AND a.attname = 'message'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.notifications ALTER COLUMN message DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'offer_suggestions' AND a.attname = 'reason'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.offer_suggestions ALTER COLUMN reason DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'pipeline_stages' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.pipeline_stages ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'pipeline_stages' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.pipeline_stages ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'pipelines' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.pipelines ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'pipelines' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.pipelines ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'products' AND a.attname = 'category'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.products ALTER COLUMN category DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'products' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.products ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'products' AND a.attname = 'metadata'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.products ALTER COLUMN metadata DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'products' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.products ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'profiles' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.profiles ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'profiles' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.profiles ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'purchase_history' AND a.attname = 'product_name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.purchase_history ALTER COLUMN product_name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_analysis' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.rfm_analysis ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_analysis' AND a.attname = 'segment'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.rfm_analysis ALTER COLUMN segment DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_segment_config' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_segment_config' AND a.attname = 'segment_key'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN segment_key DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_segment_config' AND a.attname = 'segment_name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN segment_name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_segment_config' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_segment_config' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sales_goals' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sales_goals ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sales_team_members' AND a.attname = 'is_active'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sales_team_members ALTER COLUMN is_active DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sales_team_members' AND a.attname = 'name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sales_team_members ALTER COLUMN name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'search_products_cache' AND a.attname = 'name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.search_products_cache ALTER COLUMN name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'search_products_cache' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.search_products_cache ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'semantic_search_cache' AND a.attname = 'query_hash'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.semantic_search_cache ALTER COLUMN query_hash DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'semantic_search_cache' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.semantic_search_cache ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sequence_steps' AND a.attname = 'delay_days'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sequence_steps ALTER COLUMN delay_days DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sequence_steps' AND a.attname = 'delay_hours'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sequence_steps ALTER COLUMN delay_hours DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sequences' AND a.attname = 'pause_on_reply'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sequences ALTER COLUMN pause_on_reply DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sequences' AND a.attname = 'total_enrolled'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sequences ALTER COLUMN total_enrolled DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaign_recipients' AND a.attname = 'contact_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaign_recipients ALTER COLUMN contact_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaign_recipients' AND a.attname = 'phone'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaign_recipients ALTER COLUMN phone DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaigns' AND a.attname = 'segment_filter'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaigns ALTER COLUMN segment_filter DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaigns' AND a.attname = 'total_delivered'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaigns ALTER COLUMN total_delivered DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaigns' AND a.attname = 'total_failed'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaigns ALTER COLUMN total_failed DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaigns' AND a.attname = 'total_opt_outs'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaigns ALTER COLUMN total_opt_outs DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaigns' AND a.attname = 'total_recipients'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaigns ALTER COLUMN total_recipients DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_campaigns' AND a.attname = 'total_sent'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_campaigns ALTER COLUMN total_sent DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_opt_outs' AND a.attname = 'phone'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_opt_outs ALTER COLUMN phone DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_templates' AND a.attname = 'body'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_templates ALTER COLUMN body DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_templates' AND a.attname = 'usage_count'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_templates ALTER COLUMN usage_count DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'sms_templates' AND a.attname = 'variables'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.sms_templates ALTER COLUMN variables DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'support_tickets' AND a.attname = 'title'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.support_tickets ALTER COLUMN title DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'tasks' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.tasks ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'tasks' AND a.attname = 'priority'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.tasks ALTER COLUMN priority DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'tasks' AND a.attname = 'status'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.tasks ALTER COLUMN status DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'tasks' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.tasks ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_ab_tests' AND a.attname = 'name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_ab_tests ALTER COLUMN name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_ab_tests' AND a.attname = 'variant_a_trigger'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_ab_tests ALTER COLUMN variant_a_trigger DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_ab_tests' AND a.attname = 'variant_b_trigger'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_ab_tests ALTER COLUMN variant_b_trigger DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_bundles' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_bundles ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_bundles' AND a.attname = 'scenario'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_bundles ALTER COLUMN scenario DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_bundles' AND a.attname = 'triggers'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_bundles ALTER COLUMN triggers DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_bundles' AND a.attname = 'updated_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_bundles ALTER COLUMN updated_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_bundles' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_bundles ALTER COLUMN user_id DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_intensity_history' AND a.attname = 'trigger_type'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_intensity_history ALTER COLUMN trigger_type DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'trigger_usage_history' AND a.attname = 'trigger_type'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.trigger_usage_history ALTER COLUMN trigger_type DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'visit_checkins' AND a.attname = 'latitude'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.visit_checkins ALTER COLUMN latitude DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'visit_checkins' AND a.attname = 'longitude'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.visit_checkins ALTER COLUMN longitude DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'whatsapp_messages' AND a.attname = 'created_at'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.whatsapp_messages ALTER COLUMN created_at DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'whatsapp_messages' AND a.attname = 'instance_name'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.whatsapp_messages ALTER COLUMN instance_name DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'whatsapp_messages' AND a.attname = 'message_type'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.whatsapp_messages ALTER COLUMN message_type DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'whatsapp_messages' AND a.attname = 'remote_jid'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.whatsapp_messages ALTER COLUMN remote_jid DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'whatsapp_messages' AND a.attname = 'transcription_status'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.whatsapp_messages ALTER COLUMN transcription_status DROP NOT NULL';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'whatsapp_messages' AND a.attname = 'user_id'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND NOT EXISTS (SELECT 1 FROM pg_constraint pk
                                  WHERE pk.conrelid = r.oid AND pk.contype = 'p'
                                    AND a.attnum = ANY (pk.conkey))) THEN
    EXECUTE 'ALTER TABLE public.whatsapp_messages ALTER COLUMN user_id DROP NOT NULL';
  END IF;
END
$nn$;
