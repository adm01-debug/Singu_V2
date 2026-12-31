CREATE OR REPLACE FUNCTION public.chave_pix_bloquear(p_pix_id uuid, p_motivo text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_row    public.pix_accounts;
  v_motivo text := btrim(coalesce(p_motivo, ''));
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['compras', 'financeiro']) THEN
    RAISE EXCEPTION 'só Compras ou Financeiro bloqueiam chave PIX de fornecedor' USING ERRCODE = '42501';
  END IF;
  IF length(v_motivo) < 5 THEN
    RAISE EXCEPTION 'informe o motivo do bloqueio' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_row FROM public.pix_accounts WHERE id = p_pix_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'chave PIX não encontrada' USING ERRCODE = 'P0002';
  END IF;
  IF v_row.status = 'bloqueada' THEN
    RAISE EXCEPTION 'chave já bloqueada' USING ERRCODE = '55000';
  END IF;

  UPDATE public.pix_accounts
     SET status = 'bloqueada', is_active = false, bloqueada_por = auth.uid(), bloqueada_em = now(),
         motivo_bloqueio = v_motivo, updated_by = auth.uid()
   WHERE id = p_pix_id;
END;
$function$
