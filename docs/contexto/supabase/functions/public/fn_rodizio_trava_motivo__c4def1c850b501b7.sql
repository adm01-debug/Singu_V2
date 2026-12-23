CREATE OR REPLACE FUNCTION public.fn_rodizio_trava_motivo(p_exigir_liberado boolean DEFAULT true)
 RETURNS text
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.customer_purchases) THEN
    RETURN 'SEM_COMPRAS';
  END IF;

  IF p_exigir_liberado AND NOT EXISTS (
    SELECT 1 FROM public.config_regras_negocio
    WHERE chave = 'RODIZIO_LIBERADO' AND lower(btrim(valor)) = 'true'
  ) THEN
    RETURN 'RODIZIO_NAO_LIBERADO';
  END IF;

  RETURN NULL;
END;
$function$
