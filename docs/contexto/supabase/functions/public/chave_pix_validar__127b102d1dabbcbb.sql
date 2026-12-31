CREATE OR REPLACE FUNCTION public.chave_pix_validar(p_pix_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_row public.pix_accounts;
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['financeiro']) THEN
    RAISE EXCEPTION 'só o Financeiro valida chave PIX de fornecedor' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_row FROM public.pix_accounts WHERE id = p_pix_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'chave PIX não encontrada' USING ERRCODE = 'P0002';
  END IF;
  IF v_row.status <> 'em_validacao' THEN
    RAISE EXCEPTION 'só valida chave com a gravação da videochamada registrada (estado atual: %)', v_row.status
      USING ERRCODE = '55000';
  END IF;
  IF auth.uid() = v_row.created_by OR auth.uid() = v_row.gravacao_registrada_por THEN
    RAISE EXCEPTION 'quem cadastrou a chave ou registrou a gravação não pode validá-la (dupla checagem)'
      USING ERRCODE = '42501';
  END IF;
  IF now() < v_row.liberada_em THEN
    RAISE EXCEPTION 'chave em espera de 24 h: pode ser validada a partir de %', v_row.liberada_em
      USING ERRCODE = '55000';
  END IF;

  -- WHERE id = p_pix_id: valida esta chave e nenhuma outra (defeito do legado N3-219).
  UPDATE public.pix_accounts
     SET status = 'validada', validada_por = auth.uid(), validada_em = now(), updated_by = auth.uid()
   WHERE id = p_pix_id;
END;
$function$
