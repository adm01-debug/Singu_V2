CREATE OR REPLACE FUNCTION public.sync_company_type_flags()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
    IF TG_TABLE_NAME = 'customers' THEN
        IF TG_OP = 'INSERT' THEN
            -- So escreve quando o flag muda (ver cabecalho da migration).
            UPDATE companies SET is_customer = true
             WHERE id = NEW.company_id AND is_customer IS DISTINCT FROM true;
        ELSIF TG_OP = 'DELETE' THEN
            IF NOT EXISTS (SELECT 1 FROM customers WHERE company_id = OLD.company_id AND id != OLD.id) THEN
                UPDATE companies SET is_customer = false
                 WHERE id = OLD.company_id AND is_customer IS DISTINCT FROM false;
            END IF;
        END IF;
    END IF;
    RETURN COALESCE(NEW, OLD);
END;
$function$
