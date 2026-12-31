CREATE OR REPLACE FUNCTION public.trg_fn_carteira_protecao_compra()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.carteira_protecoes
  SET encerrada_em = now(), motivo_fim = 'COMPROU'
  WHERE customer_id = NEW.customer_id AND encerrada_em IS NULL;
  RETURN NEW;
END;
$function$
