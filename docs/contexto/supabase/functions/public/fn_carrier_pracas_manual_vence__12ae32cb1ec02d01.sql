CREATE OR REPLACE FUNCTION public.fn_carrier_pracas_manual_vence()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.origem = 'manual' THEN
    NEW.conferida := true;
    NEW.conferida_em := COALESCE(NEW.conferida_em, now());
    NEW.conferida_por := COALESCE(NEW.conferida_por, (SELECT auth.uid()));

    IF TG_OP = 'INSERT' THEN
      DELETE FROM public.carrier_pracas
       WHERE carrier_id = NEW.carrier_id
         AND uf = NEW.uf
         AND lower(btrim(cidade)) = lower(btrim(NEW.cidade))
         AND origem <> 'manual';
    END IF;

    RETURN NEW;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.carrier_pracas p
     WHERE p.carrier_id = NEW.carrier_id
       AND p.uf = NEW.uf
       AND lower(btrim(p.cidade)) = lower(btrim(NEW.cidade))
       AND p.origem = 'manual'
       AND p.id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
  ) THEN
    -- Automatico nunca sobrescreve manual.
    RETURN NULL;
  END IF;

  NEW.conferida := false;
  NEW.conferida_em := NULL;
  NEW.conferida_por := NULL;
  RETURN NEW;
END;
$function$
