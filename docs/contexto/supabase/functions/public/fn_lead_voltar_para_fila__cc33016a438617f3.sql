CREATE OR REPLACE FUNCTION public.fn_lead_voltar_para_fila(p_lead_id uuid, p_motivo text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_vendedor uuid;
  v_contato uuid;
BEGIN
  SELECT owner_id, contact_id INTO v_vendedor, v_contato FROM public.leads WHERE id = p_lead_id;
  UPDATE public.lead_entradas SET na_fila_desde = now(), motivo_fila = p_motivo, criterio = NULL, vendedor_nome = NULL,
         distribuido_em = NULL, distribuido_por = NULL, ultima_acao_em = NULL, alerta_parado_em = NULL,
         prazo_em = public.fn_prazo_horas_uteis(now(), 1), prazo_estourado_em = NULL
   WHERE lead_id = p_lead_id;
  UPDATE public.leads SET owner_id = NULL, status = 'novo', motivo_desqualificacao = NULL, updated_at = now() WHERE id = p_lead_id;
  UPDATE public.contacts c SET user_id = (SELECT p.id FROM public.profiles p WHERE p.is_active IS TRUE
           AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
         ORDER BY p.created_at ASC NULLS LAST LIMIT 1)
   WHERE c.id = v_contato AND c.user_id = v_vendedor AND 'cadastro_pendente' = ANY (c.tags);
END;
$function$
