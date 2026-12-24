CREATE OR REPLACE FUNCTION public.trg_contacts_abre_triagem()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  INSERT INTO public.cadastro_triagem (contact_id, origem, company_id)
  VALUES (
    NEW.id,
    CASE WHEN NEW.notes ILIKE '%hello%' THEN 'hello'
         WHEN NEW.source::text = 'WHATSAPP' THEN 'zapp'
         ELSE 'outro' END,
    NEW.company_id
  )
  ON CONFLICT (contact_id) DO NOTHING;
  RETURN NULL;
END;
$function$
