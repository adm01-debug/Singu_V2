CREATE OR REPLACE FUNCTION public.rodizio_teto_definir(p_chave text, p_valor integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_email text;
  v_nome text;
  v_anterior text;
BEGIN
  IF NOT public.fn_rodizio_teto_pode_alterar(v_uid) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só admin, gestor, coordenador ou diretoria altera o teto do rodízio');
  END IF;

  IF p_chave NOT IN ('RODIZIO_MAX_POR_CLOSER_POR_ONDA', 'RODIZIO_MAX_POR_EXECUCAO') THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CHAVE_INVALIDA');
  END IF;

  IF p_valor IS NULL OR p_valor <= 0 OR p_valor > 10000 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALOR_INVALIDO',
      'message', 'O teto precisa ser um número inteiro entre 1 e 10000');
  END IF;

  SELECT c.valor INTO v_anterior
  FROM public.config_regras_negocio c WHERE c.chave = p_chave FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CHAVE_AUSENTE');
  END IF;

  UPDATE public.config_regras_negocio
  SET valor = p_valor::text, updated_at = now()
  WHERE chave = p_chave;

  v_email := lower(btrim(COALESCE(auth.jwt() ->> 'email', '')));
  SELECT u.name INTO v_nome FROM public.users u
  WHERE lower(btrim(COALESCE(u.email, ''))) = v_email LIMIT 1;

  INSERT INTO public.rodizio_teto_historico
    (chave, valor_anterior, valor_novo, alterado_por, alterado_por_nome)
  VALUES (p_chave, v_anterior, p_valor::text, v_uid, COALESCE(v_nome, v_email, 'desconhecido'));

  RETURN jsonb_build_object('status', 'success', 'chave', p_chave,
    'valor_anterior', v_anterior, 'valor', p_valor);
END;
$function$
