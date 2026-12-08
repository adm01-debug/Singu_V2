CREATE OR REPLACE FUNCTION public.fn_company_regime_tributario_sync()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_company_id uuid := COALESCE(NEW.company_id, OLD.company_id);
  v_regime text;
BEGIN
  SELECT fn_regime_tributario_label(r.regime) INTO v_regime
    FROM public.company_regime_tributario r
   WHERE r.company_id = v_company_id
   ORDER BY r.ano_base DESC
   LIMIT 1;

  UPDATE public.companies
     SET regime_tributario = v_regime,
         updated_at = now()
   WHERE id = v_company_id
     AND regime_tributario IS DISTINCT FROM v_regime;

  RETURN NULL;
END;
$function$
