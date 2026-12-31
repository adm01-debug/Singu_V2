CREATE OR REPLACE FUNCTION public.fn_companies_cnpj_unico()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_chave text := public.fn_cnpj_chave(NEW.cnpj);
BEGIN
  IF NEW.deleted_at IS NOT NULL OR length(coalesce(v_chave, '')) <> 14 THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND OLD.deleted_at IS NULL AND public.fn_cnpj_chave(OLD.cnpj) IS NOT DISTINCT FROM v_chave THEN
    RETURN NEW;
  END IF;
  IF coalesce(current_setting('singu.desfazendo_fusao', true), '') = NEW.id::text THEN
    RETURN NEW;
  END IF;
  -- Dois cadastros do mesmo CNPJ ao mesmo tempo: o segundo espera o primeiro terminar.
  PERFORM pg_advisory_xact_lock(hashtextextended('companies.cnpj:' || v_chave, 0));
  IF EXISTS (SELECT 1 FROM public.companies c
              WHERE public.fn_cnpj_chave(c.cnpj) = v_chave AND c.deleted_at IS NULL AND c.id <> NEW.id) THEN
    RAISE EXCEPTION 'Este CNPJ já está cadastrado em outra empresa. Pesquise pelo CNPJ ou fale com o gestor.'
      USING ERRCODE = 'unique_violation', CONSTRAINT = 'companies_cnpj_unico', TABLE = 'companies';
  END IF;
  RETURN NEW;
END;
$function$
