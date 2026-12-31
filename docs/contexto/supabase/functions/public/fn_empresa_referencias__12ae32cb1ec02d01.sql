CREATE OR REPLACE FUNCTION public.fn_empresa_referencias()
 RETURNS TABLE(tabela text, coluna text, tipo text, filtro text, chave text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT c.relname::text, a.attname::text, a.atttypid::regtype::text,
         CASE WHEN a.attname = 'entity_id' THEN 'entity_type::text IN (''company'', ''companies'')'
              WHEN c.relname = 'entity_relationships' AND a.attname = 'from_id' THEN 'from_type = ''company'''
              WHEN c.relname = 'entity_relationships' AND a.attname = 'to_id' THEN 'to_type = ''company'''
              ELSE 'true' END,
         CASE WHEN EXISTS (SELECT 1 FROM pg_attribute i WHERE i.attrelid = c.oid AND i.attname = 'id' AND NOT i.attisdropped) THEN 'id'
              ELSE (SELECT pk.attname::text FROM pg_index x JOIN pg_attribute pk ON pk.attrelid = c.oid AND pk.attnum = x.indkey[0]
                     WHERE x.indrelid = c.oid AND x.indisprimary AND x.indnkeyatts = 1) END
    FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
   WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('r', 'p') AND NOT c.relispartition
     AND c.relname NOT IN ('audit_log', 'sync_log', 'empresa_fusoes', 'fila_revisao', 'company_roles')
     AND (   (a.attname = 'company_id' AND a.atttypid = 'uuid'::regtype)
          OR EXISTS (SELECT 1 FROM pg_constraint k WHERE k.contype = 'f' AND k.conrelid = c.oid
                      AND k.confrelid = 'public.companies'::regclass AND cardinality(k.conkey) = 1 AND k.conkey[1] = a.attnum)
          OR (c.relname = 'entity_relationships' AND a.attname IN ('from_id', 'to_id'))
          OR (a.attname = 'entity_id' AND a.atttypid IN ('uuid'::regtype, 'text'::regtype)
              AND EXISTS (SELECT 1 FROM pg_attribute t WHERE t.attrelid = c.oid AND t.attname = 'entity_type' AND NOT t.attisdropped)))
   ORDER BY 1, 2
$function$
