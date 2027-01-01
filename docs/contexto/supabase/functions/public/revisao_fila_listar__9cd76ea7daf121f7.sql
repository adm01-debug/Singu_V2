CREATE OR REPLACE FUNCTION public.revisao_fila_listar(p_tipo text DEFAULT NULL::text, p_status text DEFAULT 'pendente'::text, p_limite integer DEFAULT 100, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, tipo text, chave_origem text, origem text, payload jsonb, status text, decidido_por uuid, decidido_em timestamp with time zone, motivo text, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT f.id, f.tipo, f.chave_origem, f.origem, f.payload, f.status, f.decidido_por, f.decidido_em, f.motivo, f.created_at
  FROM public.fila_revisao f
  WHERE (p_tipo IS NULL OR f.tipo = p_tipo)
    AND (p_status IS NULL OR f.status = p_status)
  ORDER BY (f.status = 'pendente') DESC,
           (f.status = 'pendente' AND EXISTS (SELECT 1 FROM public.lead_vinculo_revisao v WHERE v.caso_id = f.id AND v.acao = 'nenhum')),
           f.created_at ASC, f.id
  LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
$function$
