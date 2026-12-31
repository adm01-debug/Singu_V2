CREATE OR REPLACE FUNCTION public.fn_company_roles_guarda()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF auth.uid() IS NOT NULL THEN
      NEW.criado_por := auth.uid();
      NEW.encerrado_por := CASE WHEN NEW.encerrado_em IS NULL THEN NULL ELSE auth.uid() END;
    END IF;
    RETURN NEW;
  END IF;
  IF NEW.company_id IS DISTINCT FROM OLD.company_id THEN
    IF current_user = 'authenticated' THEN
      RAISE EXCEPTION 'O papel não muda de empresa' USING ERRCODE = '42501';
    END IF;
    IF NEW.encerrado_em IS NULL AND EXISTS (SELECT 1 FROM public.company_roles r
        WHERE r.company_id = NEW.company_id AND r.papel = NEW.papel AND r.encerrado_em IS NULL AND r.id <> NEW.id) THEN
      NEW.encerrado_em := greatest(now(), NEW.iniciado_em);
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.encerrado_em IS NOT NULL OR NEW.papel IS DISTINCT FROM OLD.papel
     OR NEW.iniciado_em IS DISTINCT FROM OLD.iniciado_em OR NEW.criado_por IS DISTINCT FROM OLD.criado_por
     OR NEW.origem IS DISTINCT FROM OLD.origem THEN
    RAISE EXCEPTION 'Histórico de papel não é reescrito: encerre e abra outro' USING ERRCODE = '42501';
  END IF;
  IF NEW.encerrado_em IS NOT NULL THEN
    NEW.encerrado_por := coalesce(auth.uid(), NEW.encerrado_por);
  END IF;
  RETURN NEW;
END;
$function$
