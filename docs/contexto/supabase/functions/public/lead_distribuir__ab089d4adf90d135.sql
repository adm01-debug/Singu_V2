CREATE OR REPLACE FUNCTION public.lead_distribuir(p_lead_id uuid, p_vendedor uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  e public.lead_entradas;
  l public.leads;
  v_nome text;
  v_empresa uuid;
  v_dono record;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  SELECT * INTO e FROM public.lead_entradas WHERE lead_id = p_lead_id FOR UPDATE;
  SELECT * INTO l FROM public.leads WHERE id = p_lead_id AND deleted_at IS NULL;
  IF e.lead_id IS NULL OR l.id IS NULL THEN
    RAISE EXCEPTION 'Lead não encontrado' USING ERRCODE = 'P0002';
  END IF;
  IF e.criterio IN ('carteira', 'contato') THEN
    RAISE EXCEPTION 'Este cliente já é de %. Troca de vendedor é feita na carteira.', coalesce(e.vendedor_nome, 'um vendedor') USING ERRCODE = '22023';
  END IF;
  IF l.status IN ('desqualificado', 'convertido') THEN
    RAISE EXCEPTION 'Este lead já foi encerrado' USING ERRCODE = '22023';
  END IF;
  -- Entre a entrada e a entrega o cadastro pode ter sido completado: vale a carteira de agora, não a de quando chegou.
  v_empresa := coalesce((SELECT c.company_id FROM public.contacts c WHERE c.id = l.contact_id AND c.deleted_at IS NULL), l.company_id);
  SELECT * INTO v_dono FROM public.fn_lead_vendedor(l.contact_id, v_empresa);
  IF v_dono.criterio = 'carteira' AND v_dono.vendedor IS DISTINCT FROM p_vendedor THEN
    RAISE EXCEPTION 'Este cliente está na carteira de %: entregue a ele, ou troque o vendedor na carteira.', coalesce(v_dono.nome, 'outro vendedor') USING ERRCODE = '22023';
  END IF;
  IF public.fn_empresa_reprovada_ic(v_empresa) THEN
    RAISE EXCEPTION 'A empresa está reprovada pela inteligência comercial: revise lá antes de distribuir' USING ERRCODE = '22023';
  END IF;
  SELECT v.nome INTO v_nome FROM public.lead_vendedores() v WHERE v.id = p_vendedor;
  IF v_nome IS NULL THEN
    RAISE EXCEPTION 'Escolha um vendedor ativo' USING ERRCODE = '22023';
  END IF;

  UPDATE public.lead_entradas SET criterio = 'gestor', vendedor_nome = v_nome, na_fila_desde = NULL, motivo_fila = NULL,
         distribuido_em = now(), distribuido_por = auth.uid(), ultima_acao_em = NULL, alerta_parado_em = NULL,
         prazo_em = public.fn_prazo_horas_uteis(now(), 1), prazo_estourado_em = NULL,
         triagem = coalesce(triagem, 'cliente'), triado_em = coalesce(triado_em, now()), triado_por = coalesce(triado_por, auth.uid())
   WHERE lead_id = p_lead_id;
  UPDATE public.leads SET owner_id = p_vendedor, company_id = v_empresa, status = 'novo', updated_at = now() WHERE id = p_lead_id;
  -- Cadastro ainda pendente vai junto, para o vendedor poder completar. Contato que já era de alguém não troca de dono.
  UPDATE public.contacts c SET user_id = p_vendedor
   WHERE c.id = l.contact_id AND c.deleted_at IS NULL AND 'cadastro_pendente' = ANY (c.tags)
     AND (c.user_id IS NOT DISTINCT FROM l.owner_id
          OR EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = c.user_id AND ur.role = 'admin'));
  PERFORM public.fn_lead_avisar(p_lead_id, ARRAY[p_vendedor], 'Você recebeu um lead',
    coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') || ' é seu. O primeiro retorno é em até 1 hora útil.');
END;
$function$
