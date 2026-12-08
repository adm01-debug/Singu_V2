CREATE OR REPLACE FUNCTION public.fn_cooperativa_indicadores_append_only()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    RAISE EXCEPTION
      'cooperativa_indicadores_ifdata e historico append-only: registre uma nova revisao para corrigir o trimestre % (company %)',
      OLD.data_base, OLD.company_id
      USING ERRCODE = 'check_violation';
  END IF;
  RAISE EXCEPTION
    'cooperativa_indicadores_ifdata e historico append-only: DELETE bloqueado (company %, data-base %)',
    OLD.company_id, OLD.data_base
    USING ERRCODE = 'check_violation';
END;
$function$
