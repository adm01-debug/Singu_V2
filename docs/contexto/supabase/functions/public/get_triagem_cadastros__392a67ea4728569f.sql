CREATE OR REPLACE FUNCTION public.get_triagem_cadastros(p_limit integer DEFAULT 20)
 RETURNS TABLE(contact_id uuid, nome text, telefone text, origem text, status text, papel text, confianca text, prova text, empresa_citada text, company_id uuid, empresa_nome text, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT t.contact_id, coalesce(nullif(btrim(c.full_name), ''), c.first_name), coalesce(c.whatsapp, c.phone),
         t.origem, t.status, t.papel, t.confianca, t.prova, t.empresa_citada,
         t.company_id, coalesce(e.nome_crm, e.nome_fantasia, e.razao_social), t.created_at
  FROM public.cadastro_triagem t
  JOIN public.contacts c ON c.id = t.contact_id AND c.deleted_at IS NULL AND 'cadastro_pendente' = ANY (c.tags)
  LEFT JOIN public.companies e ON e.id = t.company_id
  WHERE t.status IN ('aguardando', 'sugerido')
  ORDER BY (t.status = 'sugerido') DESC, t.created_at DESC
  LIMIT least(greatest(coalesce(p_limit, 20), 1), 200)
$function$
