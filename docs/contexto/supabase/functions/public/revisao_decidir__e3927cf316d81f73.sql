CREATE OR REPLACE FUNCTION public.revisao_decidir(p_id uuid, p_decisao text, p_motivo text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_status text;
  v_decisao text := lower(btrim(COALESCE(p_decisao, '')));
  v_motivo text := NULLIF(btrim(COALESCE(p_motivo, '')), '');
BEGIN
  IF v_uid IS NULL OR NOT public.fn_pode_ver_reprovadas_ic() THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só admin, gestor ou Inteligência Comercial decidem casos da fila de revisão.');
  END IF;
  IF v_decisao NOT IN ('aprovada', 'recusada') THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'DECISAO_INVALIDA',
      'message', 'Decisão deve ser "aprovada" ou "recusada".');
  END IF;
  IF v_decisao = 'recusada' AND length(COALESCE(v_motivo, '')) < 3 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'MOTIVO_OBRIGATORIO',
      'message', 'Informe o motivo da recusa.');
  END IF;
  IF length(COALESCE(v_motivo, '')) > 1000 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'MOTIVO_LONGO',
      'message', 'O motivo pode ter até 1000 caracteres.');
  END IF;

  SELECT f.status INTO v_status FROM public.fila_revisao f WHERE f.id = p_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_ENCONTRADO', 'message', 'Caso não encontrado.');
  END IF;
  IF v_status <> 'pendente' THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_DECIDIDO',
      'message', 'Este caso já foi decidido por outra pessoa.');
  END IF;

  UPDATE public.fila_revisao
     SET status = v_decisao, decidido_por = v_uid, decidido_em = now(), motivo = v_motivo
   WHERE public.fila_revisao.id = p_id;

  RETURN jsonb_build_object('status', 'success', 'decisao', v_decisao);
END;
$function$
