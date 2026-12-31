CREATE OR REPLACE FUNCTION public.eventos_painel_resumo()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v jsonb;
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'destinos_total',     (SELECT count(*) FROM public.evento_destinos),
    'destinos_ativos',    (SELECT count(*) FROM public.evento_destinos WHERE ativo),
    'eventos_total',      (SELECT count(*) FROM public.outbox),
    -- 'erro' = falhou e espera a próxima tentativa: para o operador, ainda pendente.
    'saida_pendente',     (SELECT count(*) FROM public.outbox_entregas WHERE status IN ('pendente', 'erro')),
    'saida_enviando',     (SELECT count(*) FROM public.outbox_entregas WHERE status = 'enviando'),
    'saida_entregue',     (SELECT count(*) FROM public.outbox_entregas WHERE status = 'entregue'),
    'saida_morta',        (SELECT count(*) FROM public.outbox_entregas WHERE status = 'morto'),
    -- Idade da entrega vencida mais velha: é o sinal de "o despachante parou".
    'atraso_minutos',     (SELECT COALESCE(
                             round(max(extract(epoch FROM (now() - e.proxima_tentativa_em)) / 60)::numeric, 1), 0)
                             FROM public.outbox_entregas e
                            WHERE e.status IN ('pendente', 'erro', 'enviando')
                              AND e.proxima_tentativa_em <= now()),
    'ultima_entrega_em',  (SELECT max(entregue_em) FROM public.outbox_entregas),
    'entrada_total',      (SELECT count(*) FROM public.evento_inbox),
    'entrada_processada', (SELECT count(*) FROM public.evento_inbox WHERE processado_em IS NOT NULL),
    'entrada_pendente',   (SELECT count(*) FROM public.evento_inbox WHERE processado_em IS NULL),
    'medido_em',          now()
  ) INTO v;
  RETURN v;
END
$function$
