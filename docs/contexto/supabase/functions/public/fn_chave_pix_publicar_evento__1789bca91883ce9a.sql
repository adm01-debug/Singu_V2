CREATE OR REPLACE FUNCTION public.fn_chave_pix_publicar_evento(p_row pix_accounts, p_tipo text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_cnpj text;
BEGIN
  SELECT regexp_replace(coalesce(c.cnpj, ''), '\D', '', 'g') INTO v_cnpj
    FROM public.companies c WHERE c.id = p_row.company_id;
  RETURN public.eventos_publicar(
    p_tipo,
    'singu',
    jsonb_build_object(
      'cnpj', v_cnpj,
      'titular_documento', p_row.titular_documento,
      'pix_tipo', p_row.pix_tipo,
      'tipo_chave', CASE p_row.pix_tipo WHEN 'cnpj' THEN 'CNPJ' WHEN 'cpf' THEN 'CPF' WHEN 'email' THEN 'EMAIL'
                                        WHEN 'telefone' THEN 'PHONE' WHEN 'aleatoria' THEN 'EVP' END,
      'chave_pix', p_row.pix_chave,
      'favorecido', p_row.pix_favorecido,
      'status', p_row.status,
      'cadastrada_em', p_row.created_at,
      'cadastrada_por', p_row.created_by,
      'liberada_em', p_row.liberada_em,
      'video_validacao_ref', coalesce(p_row.gravacao_url, p_row.gravacao_arquivo),
      'gravacao_url', p_row.gravacao_url,
      'gravacao_arquivo', p_row.gravacao_arquivo,
      'gravacao_plataforma', p_row.gravacao_plataforma,
      'gravacao_realizada_em', p_row.gravacao_realizada_em,
      'gravacao_registrada_por', p_row.gravacao_registrada_por,
      'validada_por', p_row.validada_por,
      'validada_em', p_row.validada_em,
      'bloqueada_por', p_row.bloqueada_por,
      'bloqueada_em', p_row.bloqueada_em,
      'motivo_bloqueio', p_row.motivo_bloqueio
    ),
    jsonb_build_object('singu_fornecedor_id', p_row.company_id::text, 'singu_chave_pix_id', p_row.id::text),
    'chave_pix:' || p_row.id::text || ':' || split_part(p_tipo, '.', 3)
  );
END;
$function$
