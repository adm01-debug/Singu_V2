CREATE OR REPLACE FUNCTION public.fn_evento_contato_dados(p_row contacts)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  SELECT jsonb_strip_nulls(jsonb_build_object(
    'nome_completo', p_row.full_name,
    'primeiro_nome', p_row.first_name,
    'ultimo_nome', p_row.last_name,
    'apelido', p_row.apelido,
    'nome_tratamento', p_row.nome_tratamento,
    'cargo', coalesce(p_row.role_title, p_row.cargo),
    'departamento', p_row.departamento,
    'email', p_row.email,
    'telefone', p_row.phone,
    'whatsapp', p_row.whatsapp,
    'linkedin', p_row.linkedin,
    'instagram', p_row.instagram,
    'responsavel_id', p_row.user_id,
    'criado_em', p_row.created_at,
    'atualizado_em', p_row.updated_at,
    'removido_em', p_row.deleted_at,
    'versao_registro', p_row.version
  ));
$function$
