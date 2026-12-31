CREATE OR REPLACE FUNCTION public.empresa_papel_definir(p_company_id uuid, p_papel text, p_ativo boolean, p_subtipo text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_empresa record;
  v_subtipo text := nullif(btrim(coalesce(p_subtipo, '')), '');
  v_n integer;
BEGIN
  IF p_papel IS NULL OR p_papel NOT IN ('cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro') OR p_ativo IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'PAPEL_INVALIDO', 'message', 'Papel inválido.');
  END IF;
  IF v_subtipo IS NOT NULL AND (p_papel <> 'fornecedor' OR v_subtipo NOT IN ('revenda', 'suprimentos')) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SUBTIPO_INVALIDO', 'message', 'Tipo de fornecedor inválido.');
  END IF;
  SELECT c.id, c.deleted_at INTO v_empresa FROM public.companies c WHERE c.id = p_company_id;
  IF v_empresa.id IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_ENCONTRADA', 'message', 'Empresa não encontrada.');
  END IF;
  IF v_empresa.deleted_at IS NOT NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'ARQUIVADA', 'message', 'Restaure a empresa antes de mudar os papéis.');
  END IF;

  IF p_ativo THEN
    INSERT INTO public.company_roles (company_id, papel, subtipo, origem) VALUES (p_company_id, p_papel, v_subtipo, 'tela')
    ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL
    DO UPDATE SET subtipo = coalesce(EXCLUDED.subtipo, public.company_roles.subtipo);
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(now(), r.iniciado_em)
     WHERE r.company_id = p_company_id AND r.papel = p_papel AND r.encerrado_em IS NULL;
    -- Sem permissão a RLS não acusa erro no UPDATE: simplesmente não altera nada.
    IF EXISTS (SELECT 1 FROM public.company_roles r
                WHERE r.company_id = p_company_id AND r.papel = p_papel AND r.encerrado_em IS NULL) THEN
      RAISE EXCEPTION 'sem permissão' USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;

  -- Só o marcador do papel pedido, e só quando muda (evento e auditoria). Os outros não são recalculados:
  -- ligar "parceiro" não pode mexer em "cliente".
  UPDATE public.companies c SET
      is_customer = CASE WHEN p_papel = 'cliente' THEN m.ligado ELSE c.is_customer END,
      is_carrier = CASE WHEN p_papel = 'transportadora' THEN m.ligado ELSE c.is_carrier END,
      is_supplier = CASE WHEN p_papel IN ('fornecedor', 'prestador') THEN m.ligado ELSE c.is_supplier END
    FROM (SELECT EXISTS (SELECT 1 FROM public.company_roles r
                          WHERE r.company_id = p_company_id AND r.encerrado_em IS NULL
                            AND (r.papel = p_papel OR (p_papel IN ('fornecedor', 'prestador') AND r.papel IN ('fornecedor', 'prestador')))) AS ligado) m
   WHERE c.id = p_company_id AND p_papel <> 'parceiro'
     AND m.ligado IS DISTINCT FROM coalesce(CASE p_papel WHEN 'cliente' THEN c.is_customer WHEN 'transportadora' THEN c.is_carrier
                                                         ELSE c.is_supplier END, false);
  GET DIAGNOSTICS v_n = ROW_COUNT;

  RETURN jsonb_build_object('status', 'success', 'cadastro_mudou', v_n = 1,
    'papeis', (SELECT coalesce(jsonb_agg(r.papel ORDER BY r.papel), '[]'::jsonb) FROM public.company_roles r
                WHERE r.company_id = p_company_id AND r.encerrado_em IS NULL));
EXCEPTION
  WHEN insufficient_privilege THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Você não pode alterar esta empresa.');
END;
$function$
