CREATE OR REPLACE FUNCTION public.carteira_materializar_empresas(p_limite integer DEFAULT 2000)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_lote integer := GREATEST(COALESCE(p_limite, 2000), 1);
  v_total integer := 0;
  v_criados integer := 0;
  v_falhas integer := 0;
  v_restantes integer;
  v_company_id uuid;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Esta funcao e reservada ao service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  LOOP
    v_criados := 0;
    FOR v_company_id IN
      SELECT c.id
        FROM public.companies c
       WHERE c.status = 'ativo'
         AND c.deleted_at IS NULL
         AND NOT c.is_customer
         AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id)
       ORDER BY c.created_at
       LIMIT v_lote
    LOOP
      BEGIN
        -- `origem_cadastro` so aceita NULL ou 'CADASTRO_VENDEDOR'
        -- (customers_origem_cadastro_check); o cliente nasce sem vendedor.
        INSERT INTO public.customers (company_id) VALUES (v_company_id);
        v_criados := v_criados + 1;
      EXCEPTION WHEN unique_violation THEN
        NULL;
      WHEN OTHERS THEN
        v_falhas := v_falhas + 1;
      END;
    END LOOP;

    v_total := v_total + v_criados;
    EXIT WHEN v_criados = 0;
  END LOOP;

  SELECT count(*) INTO v_restantes
    FROM public.companies c
   WHERE c.status = 'ativo'
     AND c.deleted_at IS NULL
     AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id);

  RETURN jsonb_build_object('success', true, 'clientes_criados', v_total,
    'falhas', v_falhas, 'pendentes', v_restantes);
END;
$function$
