CREATE OR REPLACE FUNCTION public.fn_revisao_payload_juncao(p_titulo text, p_codigo text, p_texto text, p_cnpj text, p_fica uuid, p_arquiva uuid, p_detalhe jsonb)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'pg_catalog'
AS $function$
  SELECT jsonb_build_object('titulo', p_titulo, 'motivo_revisao', p_codigo, 'motivo_texto', p_texto,
    'proposta', jsonb_strip_nulls(jsonb_build_object('Fica', p_detalhe->'fica'->>'nome', 'Arquiva', p_detalhe->'arquiva'->>'nome', 'CNPJ', p_cnpj)),
    'prova', jsonb_strip_nulls(jsonb_build_object(
      'Razão social da que fica', p_detalhe->'fica'->>'razao_social', 'Razão social da que arquiva', p_detalhe->'arquiva'->>'razao_social',
      'Tipo da que fica', p_detalhe->'fica'->>'tipo', 'Tipo da que arquiva', p_detalhe->'arquiva'->>'tipo',
      'Vendedor da que fica', p_detalhe->'fica'->>'vendedor', 'Vendedor da que arquiva', p_detalhe->'arquiva'->>'vendedor',
      'Contatos e conversas da que fica', concat_ws(' e ', p_detalhe->'fica'->>'contatos', p_detalhe->'fica'->>'conversas'),
      'Contatos e conversas da que arquiva', concat_ws(' e ', p_detalhe->'arquiva'->>'contatos', p_detalhe->'arquiva'->>'conversas'),
      'Cidade', p_detalhe->>'cidade')),
    'referencias', jsonb_build_object('company_id', p_fica, 'arquiva_id', p_arquiva))
$function$
