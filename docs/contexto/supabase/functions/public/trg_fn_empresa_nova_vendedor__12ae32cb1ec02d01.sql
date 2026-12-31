CREATE OR REPLACE FUNCTION public.trg_fn_empresa_nova_vendedor()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_vendedor_nome text;
  v_meses int;
  v_customer_id uuid;
BEGIN
  IF v_uid IS NULL OR NEW.deleted_at IS NOT NULL THEN
    RETURN NEW;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.user_roles ur
                 WHERE ur.user_id = v_uid AND ur.role::text = 'salesperson') THEN
    RETURN NEW;
  END IF;

  SELECT p.bitrix_user_id INTO v_vendedor FROM public.profiles p WHERE p.id = v_uid;
  IF v_vendedor IS NULL THEN
    INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)
    VALUES ('empresa_nova_vendedor', 'internal', 'error',
      jsonb_build_object('company_id', NEW.id, 'auth_uid', v_uid),
      'VENDEDOR_SEM_VINCULO: profiles.bitrix_user_id vazio; a empresa não entrou na carteira');
    RETURN NEW;
  END IF;

  IF EXISTS (SELECT 1 FROM public.customers WHERE company_id = NEW.id) THEN
    RETURN NEW;
  END IF;

  SELECT COALESCE(NULLIF(valor, '')::int, 6) INTO v_meses
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MESES_EMPRESA_NOVA';
  v_meses := COALESCE(v_meses, 6);

  SELECT name INTO v_vendedor_nome FROM public.users WHERE id = v_vendedor;

  INSERT INTO public.customers
    (company_id, vendedor_id, vendedor_nome, data_entrada_carteira,
     origem_cadastro, cadastrado_por_id, cadastro_vendedor_em)
  VALUES
    (NEW.id, v_vendedor, v_vendedor_nome, CURRENT_DATE,
     'CADASTRO_VENDEDOR', v_vendedor, CURRENT_DATE)
  RETURNING id INTO v_customer_id;

  INSERT INTO public.customer_rotation_state (customer_id, segmento, proxima_rotacao_closer, updated_at)
  VALUES (v_customer_id, 'NAO_ATIVADO', (CURRENT_DATE + make_interval(months => v_meses))::date, now())
  ON CONFLICT (customer_id) DO UPDATE
    SET proxima_rotacao_closer = EXCLUDED.proxima_rotacao_closer, updated_at = now();

  INSERT INTO public.customer_ownership_history
    (customer_id, company_id, vendedor_id, vendedor_nome, data_inicio, motivo_entrada)
  VALUES (v_customer_id, NEW.id, v_vendedor, v_vendedor_nome, CURRENT_DATE, 'CADASTRO_VENDEDOR');

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (v_customer_id, NEW.id, 'CADASTRO_VENDEDOR', CURRENT_DATE, v_vendedor,
    jsonb_build_object('fica_com_vendedor_ate', (CURRENT_DATE + make_interval(months => v_meses))::date));

  RETURN NEW;
END;
$function$
