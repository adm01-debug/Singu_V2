CREATE OR REPLACE FUNCTION public.fn_evento_empresa_dados(p_row companies)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  SELECT jsonb_strip_nulls(jsonb_build_object(
    'cnpj', nullif(regexp_replace(coalesce(p_row.cnpj, ''), '\D', '', 'g'), ''),
    'cnpj_base', p_row.cnpj_base,
    'razao_social', p_row.razao_social,
    'nome_fantasia', p_row.nome_fantasia,
    'nome_crm', p_row.nome_crm,
    'status', p_row.status::text,
    'ramo_atividade', p_row.ramo_atividade,
    'grupo_economico', p_row.grupo_economico,
    'grupo_economico_id', p_row.grupo_economico_id,
    'is_matriz', p_row.is_matriz,
    'matriz_id', p_row.matriz_id,
    'e_cliente', p_row.is_customer,
    'e_fornecedor', p_row.is_supplier,
    'e_transportadora', p_row.is_carrier,
    'website', p_row.website,
    'inscricao_estadual', p_row.inscricao_estadual,
    'inscricao_municipal', p_row.inscricao_municipal,
    'natureza_juridica', p_row.natureza_juridica,
    'porte_rf', p_row.porte_rf,
    'situacao_rf', p_row.situacao_rf,
    'regime_tributario', p_row.regime_tributario,
    'responsavel_id', p_row.user_id,
    'criada_em', p_row.created_at,
    'atualizada_em', p_row.updated_at,
    'removida_em', p_row.deleted_at,
    'versao_registro', p_row.version
  ));
$function$
