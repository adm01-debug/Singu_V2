CREATE OR REPLACE FUNCTION public.chave_pix_listar(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT jsonb_build_object(
    'pode_ler', public.fn_chave_pix_tem_papel(ARRAY['admin', 'compras', 'financeiro']),
    'pode_cadastrar', public.fn_chave_pix_tem_papel(ARRAY['compras', 'financeiro']),
    'pode_registrar_gravacao', public.fn_chave_pix_tem_papel(ARRAY['compras']),
    'pode_validar', public.fn_chave_pix_tem_papel(ARRAY['financeiro']),
    'usuario_id', auth.uid(),
    'agora', now(),
    'chaves', coalesce((
      SELECT jsonb_agg(to_jsonb(p) ORDER BY p.created_at DESC)
        FROM public.pix_accounts p WHERE p.company_id = p_company_id), '[]'::jsonb),
    'historico', coalesce((
      SELECT jsonb_agg(to_jsonb(h) ORDER BY h.feito_em DESC, h.id DESC)
        FROM public.pix_accounts_historico h WHERE h.company_id = p_company_id), '[]'::jsonb)
  );
$function$
