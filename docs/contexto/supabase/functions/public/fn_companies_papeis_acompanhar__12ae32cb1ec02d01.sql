CREATE OR REPLACE FUNCTION public.fn_companies_papeis_acompanhar()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_agora timestamptz := now();
BEGIN
  IF NEW.is_customer IS TRUE THEN
    INSERT INTO public.company_roles (company_id, papel) VALUES (NEW.id, 'cliente')
    ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(v_agora, r.iniciado_em)
     WHERE r.company_id = NEW.id AND r.papel = 'cliente' AND r.encerrado_em IS NULL;
  END IF;
  IF NEW.is_carrier IS TRUE THEN
    INSERT INTO public.company_roles (company_id, papel) VALUES (NEW.id, 'transportadora')
    ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(v_agora, r.iniciado_em)
     WHERE r.company_id = NEW.id AND r.papel = 'transportadora' AND r.encerrado_em IS NULL;
  END IF;
  -- is_supplier cobre fornecedor e prestador: já havendo um dos dois aberto, não abre outro.
  IF NEW.is_supplier IS TRUE THEN
    IF NOT EXISTS (SELECT 1 FROM public.company_roles r
                    WHERE r.company_id = NEW.id AND r.papel IN ('fornecedor', 'prestador') AND r.encerrado_em IS NULL) THEN
      INSERT INTO public.company_roles (company_id, papel) VALUES (NEW.id, 'fornecedor')
      ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;
    END IF;
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(v_agora, r.iniciado_em)
     WHERE r.company_id = NEW.id AND r.papel IN ('fornecedor', 'prestador') AND r.encerrado_em IS NULL;
  END IF;
  RETURN NULL;
END;
$function$
