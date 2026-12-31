CREATE OR REPLACE FUNCTION public.cnpj_repetido_juntar_claros(p_limite integer DEFAULT 20, p_simular boolean DEFAULT true)
 RETURNS TABLE(cnpj text, fica_id uuid, arquiva_id uuid, resultado text)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT p.* FROM public.cnpj_repetido_pares() p WHERE p.classe = 'claro' ORDER BY p.cnpj LIMIT greatest(coalesce(p_limite, 20), 1) LOOP
    cnpj := r.cnpj; fica_id := r.fica_id; arquiva_id := r.arquiva_id;
    IF coalesce(p_simular, true) THEN
      resultado := 'simulado';
    ELSE
      BEGIN
        PERFORM public.empresa_juntar_duplicada(r.fica_id, r.arquiva_id, 'Mesmo CNPJ e mesmo nome');
        resultado := 'juntada';
      EXCEPTION WHEN OTHERS THEN
        resultado := 'ERRO: ' || SQLERRM;
      END;
    END IF;
    RETURN NEXT;
  END LOOP;
END;
$function$
