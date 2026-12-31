CREATE OR REPLACE FUNCTION public.cron_rodizio_closer_tick()
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_ativo boolean;
  v_trava text;
  v_limit integer;
BEGIN
  v_trava := public.fn_rodizio_trava_motivo(true);
  IF v_trava IS NOT NULL THEN
    INSERT INTO public.rodizio_execucoes
      (tipo, modo, parametros, total_elegiveis, total_rotacionados, finalizado_em, erros)
    VALUES ('CLOSER', 'TRAVADO', jsonb_build_object('origem', 'cron', 'motivo', v_trava), 0, 0, now(),
      jsonb_build_array(jsonb_build_object('motivo', v_trava)));
    RETURN;
  END IF;

  SELECT COALESCE(valor,'false')='true' INTO v_ativo
    FROM public.config_regras_negocio WHERE chave='RODIZIO_CLOSER_ATIVO';
  IF v_ativo THEN
    SELECT COALESCE(NULLIF(btrim(valor), '')::integer, 250) INTO v_limit
      FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_POR_EXECUCAO';
    PERFORM public.rodizio_closer_executar('REAL', COALESCE(v_limit, 250));
  END IF;
END;
$function$
