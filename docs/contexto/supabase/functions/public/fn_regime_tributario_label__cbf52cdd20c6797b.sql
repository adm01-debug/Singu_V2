CREATE OR REPLACE FUNCTION public.fn_regime_tributario_label(p_regime text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public'
AS $function$
  SELECT CASE p_regime
    WHEN 'mei' THEN 'MEI'
    WHEN 'simples_nacional' THEN 'Simples Nacional'
    WHEN 'lucro_presumido' THEN 'Lucro Presumido'
    WHEN 'lucro_real' THEN 'Lucro Real'
    WHEN 'lucro_arbitrado' THEN 'Lucro Arbitrado'
    WHEN 'imune_isenta' THEN 'Imune/Isenta'
    ELSE NULL
  END;
$function$
