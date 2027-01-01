CREATE OR REPLACE FUNCTION public.fn_lead_do_caso(p_caso_id uuid)
 RETURNS TABLE(lead_id uuid, campo text, emails text[], telefones text[], acao text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT l.id,
         CASE WHEN 'contato' IN (split_part(f.chave_origem, ':', 3), split_part(f.payload->>'motivo_revisao', '_', 1)) THEN 'contact_id' ELSE 'company_id' END,
         ARRAY(SELECT DISTINCT e FROM regexp_split_to_table(lower(concat_ws(' ', f.payload->'prova'->>'Emails', l.contato_email)), '[\s,;|]+') e WHERE e ~ '^[^@]+@[^@]+\.[a-z]+$'),
         ARRAY(SELECT DISTINCT regexp_replace(regexp_replace(t, '\D', '', 'g'), '^55(\d{10,11})$', '\1')
                 FROM regexp_split_to_table(concat_ws('|', replace(f.payload->'prova'->>'Telefones', ' ', '|'), l.contato_telefone), '[,;|]+') t
                WHERE length(regexp_replace(t, '\D', '', 'g')) >= 10),
         lower(f.payload->'proposta'->>'Acao')
    FROM public.fila_revisao f
    JOIN public.leads l ON l.deleted_at IS NULL AND CASE WHEN f.payload->'referencias' ? 'lead_id' THEN l.id = (f.payload->'referencias'->>'lead_id')::uuid
                                ELSE l.bitrix_lead_id = substring(split_part(f.chave_origem, ':', 2) from '^\d{1,9}$')::integer END
   WHERE f.id = p_caso_id AND f.tipo = 'lead_bitrix_vinculo'
$function$
