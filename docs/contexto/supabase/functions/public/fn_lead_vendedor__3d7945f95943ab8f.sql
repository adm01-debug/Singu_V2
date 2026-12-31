CREATE OR REPLACE FUNCTION public.fn_lead_vendedor(p_contato uuid, p_empresa uuid, OUT vendedor uuid, OUT nome text, OUT criterio text, OUT motivo text)
 RETURNS record
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_app integer;
BEGIN
  IF public.fn_empresa_reprovada_ic(p_empresa) THEN
    motivo := 'empresa_reprovada';
    RETURN;
  END IF;
  SELECT coalesce(
    (SELECT c.vendedor_id FROM public.customers c WHERE c.company_id = p_empresa AND c.deleted_at IS NULL),
    (SELECT max(p.vendedor_id) FROM public.carteira_protecoes p WHERE p.company_id = p_empresa AND p.encerrada_em IS NULL))
    INTO v_app;
  IF v_app IS NOT NULL THEN
    SELECT u.name INTO nome FROM public.users u WHERE u.id = v_app;
    SELECT p.id INTO vendedor FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id AND u.is_active IS TRUE
     WHERE p.bitrix_user_id = v_app AND p.is_active IS TRUE ORDER BY p.created_at LIMIT 1;
    IF vendedor IS NULL THEN
      motivo := 'vendedor_sem_acesso';
    ELSE
      criterio := 'carteira';
    END IF;
    RETURN;
  END IF;
  SELECT p.id, coalesce(nullif(btrim(p.full_name), ''), p.email) INTO vendedor, nome
    FROM public.contacts c JOIN public.profiles p ON p.id = c.user_id AND p.is_active IS TRUE
   WHERE c.id = p_contato
     AND EXISTS (SELECT 1 FROM public.users u WHERE u.id = p.bitrix_user_id AND u.is_active IS TRUE AND u.is_vendedor IS TRUE);
  IF vendedor IS NOT NULL THEN
    criterio := 'contato';
  ELSE
    motivo := 'sem_vendedor';
  END IF;
END;
$function$
