CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar(p_contact_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$ SELECT EXISTS (SELECT 1 FROM public.contato_nao_contatar n WHERE n.contact_id = p_contact_id AND n.situacao = 'valendo') $function$
