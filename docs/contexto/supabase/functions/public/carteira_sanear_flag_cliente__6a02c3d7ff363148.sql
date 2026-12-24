CREATE OR REPLACE FUNCTION public.carteira_sanear_flag_cliente(p_lote integer DEFAULT 2000)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_afetadas integer := 0;
  v_total integer := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Esta funcao e reservada ao service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  LOOP
    WITH alvo AS (
      SELECT c.id
        FROM public.companies c
       WHERE c.is_customer
         AND c.deleted_at IS NULL
         AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id)
       LIMIT GREATEST(COALESCE(p_lote, 2000), 1)
    )
    UPDATE public.companies c
       SET is_customer = false
      FROM alvo
     WHERE c.id = alvo.id;

    GET DIAGNOSTICS v_afetadas = ROW_COUNT;
    v_total := v_total + v_afetadas;
    EXIT WHEN v_afetadas = 0;
  END LOOP;

  RETURN jsonb_build_object('success', true, 'empresas_corrigidas', v_total);
END;
$function$
