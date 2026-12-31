CREATE OR REPLACE FUNCTION public.fn_dono_do_cadastro()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF current_user <> 'authenticated' OR OLD.user_id = auth.uid()
     OR (auth.jwt()->>'aal' = 'aal2' AND public.has_role(auth.uid(), 'admin'::public.app_role)) THEN
    RETURN NEW;
  END IF;
  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    RAISE EXCEPTION 'Só o dono do cadastro ou o administrador passa a outra pessoa' USING ERRCODE = '42501';
  END IF;
  -- Daqui em diante é contato mudando de empresa ou sendo arquivado: além do dono, só o vendedor que tem a empresa dele na carteira.
  IF OLD.company_id IN (SELECT public.fn_carteira_minhas_empresas()) THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'Quem recebeu o contato edita os dados. Trocar de empresa ou arquivar é do dono' USING ERRCODE = '42501';
END;
$function$
