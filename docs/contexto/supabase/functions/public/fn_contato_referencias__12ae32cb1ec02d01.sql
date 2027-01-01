CREATE OR REPLACE FUNCTION public.fn_contato_referencias()
 RETURNS TABLE(tabela text, coluna text, tipo text, filtro text, chave text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT c.relname::text, a.attname::text, a.atttypid::regtype::text,
         CASE WHEN a.attname = 'entity_id' THEN 'entity_type::text IN (''contact'', ''contacts'')'
              WHEN c.relname = 'entity_relationships' AND a.attname = 'from_id' THEN 'from_type = ''contact'''
              WHEN c.relname = 'entity_relationships' AND a.attname = 'to_id' THEN 'to_type = ''contact'''
              ELSE 'true' END,
         CASE WHEN EXISTS (SELECT 1 FROM pg_attribute i WHERE i.attrelid = c.oid AND i.attname = 'id' AND NOT i.attisdropped) THEN 'id'
              ELSE (SELECT pk.attname::text FROM pg_index x JOIN pg_attribute pk ON pk.attrelid = c.oid AND pk.attnum = x.indkey[0]
                     WHERE x.indrelid = c.oid AND x.indisprimary AND x.indnkeyatts = 1) END
    FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
   WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('r', 'p') AND NOT c.relispartition
     AND c.relname <> ALL (ARRAY['contacts', 'sync_log', 'contato_fusoes', 'fila_revisao', 'cadastro_triagem', 'user_contacts_link',
       'audit_log', 'ai_recommendation_audit_logs', 'ai_recommendation_audit_logs_v2', 'contact_cadence_audit', 'contact_preferences_audit',
       'contact_relatives_audit', 'contact_time_analysis_audit', 'crm_relationship_audit_logs', 'disc_analysis_history_audit',
       'interactions_audit', 'psychographic_audit_log', 'reframing_analysis_audit'])
     AND (   (a.attname = 'contact_id' AND a.atttypid = 'uuid'::regtype)
          OR EXISTS (SELECT 1 FROM pg_constraint k WHERE k.contype = 'f' AND k.conrelid = c.oid
                      AND k.confrelid = 'public.contacts'::regclass AND cardinality(k.conkey) = 1 AND k.conkey[1] = a.attnum)
          OR (c.relname = 'entity_relationships' AND a.attname IN ('from_id', 'to_id'))
          OR (a.attname = 'entity_id' AND a.atttypid IN ('uuid'::regtype, 'text'::regtype)
              AND EXISTS (SELECT 1 FROM pg_attribute t WHERE t.attrelid = c.oid AND t.attname = 'entity_type' AND NOT t.attisdropped)))
   ORDER BY 1, 2
$function$
