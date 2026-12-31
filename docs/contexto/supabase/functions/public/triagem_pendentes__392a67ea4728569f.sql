CREATE OR REPLACE FUNCTION public.triagem_pendentes(p_limit integer DEFAULT 3)
 RETURNS TABLE(contact_id uuid, nome text, trecho text, ate timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT t.contact_id, coalesce(c.full_name, c.first_name), x.trecho, r.ultima
  FROM public.cadastro_triagem t
  JOIN public.contacts c ON c.id = t.contact_id AND c.deleted_at IS NULL
                        AND 'cadastro_pendente' = ANY (c.tags)
  CROSS JOIN LATERAL (
    SELECT max(m."timestamp") AS ultima, count(*) AS n, coalesce(sum(length(m.content)), 0) AS letras
      FROM public.whatsapp_messages m
     WHERE m.contact_id = t.contact_id AND NOT m.from_me AND m.message_type = 'text'
  ) r
  CROSS JOIN LATERAL (
    SELECT left(string_agg(CASE WHEN y.from_me THEN 'A: ' ELSE 'C: ' END || left(y.content, 500),
                           E'\n' ORDER BY y."timestamp", y.id), 4000) AS trecho
      FROM (SELECT m.id, m.from_me, m.content, m."timestamp"
              FROM public.whatsapp_messages m
             WHERE m.contact_id = t.contact_id AND m.message_type = 'text'
             ORDER BY m."timestamp", m.id LIMIT 40) y
  ) x
  WHERE t.status = 'aguardando' AND t.tentativas < 5 AND t.proxima_em <= now()
    AND r.letras >= 15
    AND r.ultima > coalesce(t.textos_ate, '-infinity'::timestamptz)
    -- Espera a pessoa terminar de se apresentar antes de gastar uma tentativa.
    AND (r.n >= 5 OR r.ultima < now() - interval '10 minutes')
  ORDER BY t.created_at DESC
  LIMIT least(greatest(coalesce(p_limit, 3), 1), 20)
$function$
