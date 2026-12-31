CREATE OR REPLACE FUNCTION public.trg_fn_validacao_ic_compra()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.validacoes_ic
  SET status = 'CANCELADA', motivo = 'COMPROU', decidido_em = now()
  WHERE customer_id = NEW.customer_id AND status = 'PENDENTE';
  RETURN NEW;
END;
$function$
