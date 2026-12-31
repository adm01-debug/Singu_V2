CREATE OR REPLACE FUNCTION public.fn_chave_pix_tem_papel(p_papeis text[])
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles ur
     WHERE ur.user_id = auth.uid() AND ur.role::text = ANY (p_papeis)
  );
$function$
