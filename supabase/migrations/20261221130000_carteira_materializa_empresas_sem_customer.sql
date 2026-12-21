-- A4-002: 9.024 empresas ativas nao tinham registro em `customers`. Sem esse registro a empresa
-- nao entra no rodizio (que so le `customers`), nao aparece na carga do vendedor e nunca recebe dono.
-- `fn_carteira_minhas_empresas()` ja resolve o escopo do vendedor por `customers.vendedor_id`,
-- entao materializar a linha basta para a empresa passar a ser distribuivel e visivel.

CREATE OR REPLACE FUNCTION public.carteira_materializar_empresas(p_limite integer DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_criados integer;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Esta funcao e reservada ao service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  WITH criadas AS (
    -- `origem_cadastro` so aceita NULL ou 'CADASTRO_VENDEDOR' (customers_origem_cadastro_check);
    -- o cliente nasce sem vendedor e a origem fica nula ate a distribuicao.
    INSERT INTO public.customers (company_id)
    SELECT c.id
      FROM public.companies c
     WHERE c.status = 'ativo'
       AND c.deleted_at IS NULL
       AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id)
     ORDER BY c.created_at
     LIMIT p_limite
    ON CONFLICT DO NOTHING
    RETURNING 1
  )
  SELECT count(*) INTO v_criados FROM criadas;

  RETURN jsonb_build_object('success', true, 'clientes_criados', v_criados);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_materializar_empresas(integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.carteira_materializar_empresas(integer) FROM anon, authenticated;

COMMENT ON FUNCTION public.carteira_materializar_empresas(integer) IS
  'Cria o registro de carteira (customers) para empresas ativas que ainda nao tem um. Sem isso a empresa fica fora do rodizio e sem dono (A4-002).';

CREATE OR REPLACE FUNCTION public.rodizio_sugerir_distribuicao_sem_dono(
  p_onda integer,
  p_limit integer DEFAULT 5000,
  p_criado_por_id integer DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_count int := 0;
  v_adiados int := 0;
  v_sugerido_id integer;
  v_max_por_closer int;
  v_por_closer jsonb;
  v_lotados integer[];
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('rodizio_sugerir_distribuicao_sem_dono'));

  -- Mesma guarda do transfer_portfolio: chamada pela edge (service role) ou por um administrador.
  IF auth.uid() IS NOT NULL AND NOT has_role(auth.uid(), 'admin'::app_role) THEN
    RAISE EXCEPTION 'Apenas administradores distribuem clientes sem dono'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT COALESCE(NULLIF(valor, '')::int, 250) INTO v_max_por_closer
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA';
  v_max_por_closer := COALESCE(v_max_por_closer, 250);

  SELECT COALESCE(jsonb_object_agg(t.closer_destino_id::text, t.n), '{}'::jsonb),
         COALESCE(array_agg(t.closer_destino_id) FILTER (WHERE t.n >= v_max_por_closer), '{}')
    INTO v_por_closer, v_lotados
  FROM (
    SELECT st.closer_destino_id, count(*)::int AS n
      FROM public.rodizio_distribuicao_staging st
     WHERE st.onda = p_onda AND st.closer_destino_id IS NOT NULL AND st.status <> 'REJEITADO'
     GROUP BY st.closer_destino_id
  ) t;

  FOR v_customer IN
    SELECT cu.id
      FROM public.customers cu
      JOIN public.companies c ON c.id = cu.company_id
     WHERE cu.deleted_at IS NULL
       AND cu.vendedor_id IS NULL
       AND c.status = 'ativo'
       AND c.deleted_at IS NULL
       AND NOT EXISTS (
         SELECT 1 FROM public.rodizio_distribuicao_staging st
          WHERE st.onda = p_onda AND st.customer_id = cu.id
       )
       AND NOT public.fn_rodizio_cliente_retido(cu.id)
     ORDER BY cu.created_at
     LIMIT COALESCE(p_limit, 5000)
  LOOP
    v_sugerido_id := public.fn_proximo_closer(v_customer.id, v_lotados);
    IF v_sugerido_id IS NULL AND public.fn_rodizio_sem_vaga_teto(NULL, v_lotados) THEN
      v_adiados := v_adiados + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.rodizio_distribuicao_staging
      (onda, customer_id, closer_origem_id, closer_destino_id, status, criado_por_id)
    VALUES
      (p_onda, v_customer.id, NULL, v_sugerido_id, 'RASCUNHO', p_criado_por_id)
    ON CONFLICT DO NOTHING;

    v_lotados := v_lotados || CASE
      WHEN v_sugerido_id IS NOT NULL
       AND COALESCE((v_por_closer ->> v_sugerido_id::text)::int, 0) + 1 >= v_max_por_closer
      THEN ARRAY[v_sugerido_id]
      ELSE '{}'::integer[]
    END;
    v_por_closer := jsonb_set(v_por_closer, ARRAY[v_sugerido_id::text],
      to_jsonb(COALESCE((v_por_closer ->> v_sugerido_id::text)::int, 0) + 1));
    v_count := v_count + 1;
  END LOOP;

  RETURN jsonb_build_object('status', 'success', 'onda', p_onda, 'sugeridos', v_count,
    'adiados_sem_vaga', v_adiados, 'sem_closer_disponivel', v_count - v_adiados);
END;
$function$;

REVOKE ALL ON FUNCTION public.rodizio_sugerir_distribuicao_sem_dono(integer, integer, integer) FROM PUBLIC;

COMMENT ON FUNCTION public.rodizio_sugerir_distribuicao_sem_dono(integer, integer, integer) IS
  'Coloca no rascunho da onda os clientes sem dono. O rodizio_sugerir_distribuicao nao os enxerga porque ele filtra por vendedor/segmento (A4-002).';
