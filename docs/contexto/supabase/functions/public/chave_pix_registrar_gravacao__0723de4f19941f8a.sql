CREATE OR REPLACE FUNCTION public.chave_pix_registrar_gravacao(p_pix_id uuid, p_plataforma text, p_realizada_em timestamp with time zone, p_gravacao_url text DEFAULT NULL::text, p_gravacao_arquivo text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_row  public.pix_accounts;
  v_url  text := nullif(btrim(coalesce(p_gravacao_url, '')), '');
  v_arq  text := nullif(btrim(coalesce(p_gravacao_arquivo, '')), '');
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['compras']) THEN
    RAISE EXCEPTION 'só o Compras registra a gravação da videochamada' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_row FROM public.pix_accounts WHERE id = p_pix_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'chave PIX não encontrada' USING ERRCODE = 'P0002';
  END IF;
  IF v_row.status <> 'cadastrada' THEN
    RAISE EXCEPTION 'a gravação só é registrada em chave recém-cadastrada (estado atual: %)', v_row.status
      USING ERRCODE = '55000';
  END IF;
  IF v_url IS NULL AND v_arq IS NULL THEN
    RAISE EXCEPTION 'informe o link ou o arquivo da videochamada gravada' USING ERRCODE = '22023';
  END IF;
  IF v_url IS NOT NULL AND v_url !~ '^https://' THEN
    RAISE EXCEPTION 'o link da gravação tem de começar com https://' USING ERRCODE = '22023';
  END IF;
  IF v_arq IS NOT NULL THEN
    IF split_part(v_arq, '/', 1) <> v_row.company_id::text THEN
      RAISE EXCEPTION 'o arquivo da gravação tem de estar na pasta do fornecedor' USING ERRCODE = '22023';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM storage.objects o
                    WHERE o.bucket_id = 'fornecedor-gravacoes-pix' AND o.name = v_arq) THEN
      RAISE EXCEPTION 'arquivo da gravação não encontrado no armazenamento' USING ERRCODE = 'P0002';
    END IF;
  END IF;
  IF p_plataforma IS NULL OR p_plataforma NOT IN ('google_meet', 'whatsapp_video', 'outro') THEN
    RAISE EXCEPTION 'plataforma da videochamada inválida' USING ERRCODE = '22023';
  END IF;
  -- A videochamada valida ESTA chave: não pode ser de antes do cadastro (folga de 1 dia para o caso de
  -- a chamada ter acontecido e a chave ter sido digitada logo depois) nem do futuro.
  IF p_realizada_em IS NULL OR p_realizada_em > now() OR p_realizada_em < v_row.created_at - interval '1 day' THEN
    RAISE EXCEPTION 'data da videochamada inválida: entre a véspera do cadastro e agora' USING ERRCODE = '22023';
  END IF;

  UPDATE public.pix_accounts
     SET status = 'em_validacao',
         gravacao_url = v_url,
         gravacao_arquivo = v_arq,
         gravacao_plataforma = p_plataforma,
         gravacao_realizada_em = p_realizada_em,
         gravacao_registrada_por = auth.uid(),
         gravacao_registrada_em = now(),
         updated_by = auth.uid()
   WHERE id = p_pix_id;
END;
$function$
