CREATE OR REPLACE FUNCTION public.trg_pix_accounts_historico_somente_insere()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  RAISE EXCEPTION 'histórico de chave PIX não se altera nem se apaga' USING ERRCODE = '42501';
END;
$function$
