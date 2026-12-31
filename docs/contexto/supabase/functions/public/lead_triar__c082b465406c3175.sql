CREATE OR REPLACE FUNCTION public.lead_triar(p_lead_id uuid, p_destino text, p_motivo text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  l public.leads;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  IF p_destino IS NULL OR p_destino NOT IN ('cliente', 'fornecedor', 'sem_qualidade') THEN
    RAISE EXCEPTION 'Destino inválido' USING ERRCODE = '22023';
  END IF;
  IF p_destino = 'sem_qualidade' AND nullif(btrim(p_motivo), '') IS NULL THEN
    RAISE EXCEPTION 'Diga o motivo de descartar o lead' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM public.lead_entradas WHERE lead_id = p_lead_id FOR UPDATE;
  SELECT * INTO l FROM public.leads WHERE id = p_lead_id AND deleted_at IS NULL;
  IF l.id IS NULL OR NOT EXISTS (SELECT 1 FROM public.lead_entradas WHERE lead_id = p_lead_id) THEN
    RAISE EXCEPTION 'Lead não encontrado' USING ERRCODE = 'P0002';
  END IF;
  IF l.owner_id IS NOT NULL THEN
    RAISE EXCEPTION 'Este lead já está com um vendedor' USING ERRCODE = '22023';
  END IF;

  IF p_destino = 'cliente' THEN
    -- Também desfaz uma triagem errada: o lead encerrado volta para a fila.
    IF l.status = 'desqualificado' THEN PERFORM public.fn_lead_voltar_para_fila(p_lead_id, 'sem_vendedor'); END IF;
  ELSE
    UPDATE public.lead_entradas SET na_fila_desde = NULL, motivo_fila = NULL, prazo_em = NULL, prazo_estourado_em = NULL WHERE lead_id = p_lead_id;
    UPDATE public.leads SET status = 'desqualificado', updated_at = now(),
           motivo_desqualificacao = CASE p_destino WHEN 'fornecedor' THEN 'Fornecedor: segue em Cadastro, Pendências' ELSE 'Cliente potencial sem qualidade' END
             || coalesce(': ' || left(nullif(btrim(p_motivo), ''), 300), '')
     WHERE id = p_lead_id;
  END IF;
  UPDATE public.lead_entradas SET triagem = p_destino, triado_em = now(), triado_por = auth.uid() WHERE lead_id = p_lead_id;
  UPDATE public.cadastro_triagem SET status = 'sugerido', papel = p_destino, confianca = 'alta', metodo = 'gestor na fila de leads', updated_at = now()
   WHERE contact_id = l.contact_id AND status IN ('aguardando', 'sugerido') AND p_destino IN ('cliente', 'fornecedor');
END;
$function$
