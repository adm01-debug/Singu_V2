CREATE OR REPLACE FUNCTION public.zapp_disc_pendentes(p_contatos integer DEFAULT 3, p_textos integer DEFAULT 20)
 RETURNS TABLE(contact_id uuid, user_id uuid, ids uuid[], textos text[])
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT m.contact_id, m.user_id,
         array_agg(m.id),
         (array_agg(left(m.content, 5000) ORDER BY m."timestamp" DESC))[1:least(greatest(p_textos, 1), 50)]
  FROM public.whatsapp_messages m
  WHERE (m.metadata->>'disc') = 'pending' AND m.contact_id IS NOT NULL AND m.user_id IS NOT NULL
  GROUP BY m.contact_id, m.user_id
  ORDER BY max(m."timestamp") DESC
  LIMIT least(greatest(p_contatos, 1), 20)
$function$
