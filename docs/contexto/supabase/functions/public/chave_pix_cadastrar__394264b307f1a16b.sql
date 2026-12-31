CREATE OR REPLACE FUNCTION public.chave_pix_cadastrar(p_company_id uuid, p_pix_tipo text, p_pix_chave text, p_favorecido text, p_titular_documento text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_cnpj    text;
  v_titular text := regexp_replace(coalesce(p_titular_documento, ''), '\D', '', 'g');
  v_chave   text := btrim(coalesce(p_pix_chave, ''));
  v_id      uuid;
BEGIN
  IF auth.uid() IS NULL OR NOT public.fn_chave_pix_tem_papel(ARRAY['compras', 'financeiro']) THEN
    RAISE EXCEPTION 'só Compras ou Financeiro cadastram chave PIX de fornecedor' USING ERRCODE = '42501';
  END IF;

  SELECT regexp_replace(coalesce(c.cnpj, ''), '\D', '', 'g') INTO v_cnpj
    FROM public.companies c
   WHERE c.id = p_company_id
     AND (coalesce(c.is_supplier, false)
          OR EXISTS (SELECT 1 FROM public.suppliers s WHERE s.company_id = c.id));
  IF NOT FOUND THEN
    RAISE EXCEPTION 'empresa não encontrada ou não é fornecedor' USING ERRCODE = 'P0002';
  END IF;
  IF v_cnpj !~ '^[0-9]{14}$' THEN
    RAISE EXCEPTION 'fornecedor sem CNPJ válido na ficha: corrija o CNPJ antes de cadastrar a chave'
      USING ERRCODE = '22023';
  END IF;
  IF v_titular <> v_cnpj THEN
    RAISE EXCEPTION 'o titular da chave tem de ser o CNPJ do fornecedor (%)', v_cnpj USING ERRCODE = '22023';
  END IF;

  CASE p_pix_tipo
    WHEN 'cnpj' THEN
      v_chave := regexp_replace(v_chave, '\D', '', 'g');
      IF v_chave <> v_cnpj THEN
        RAISE EXCEPTION 'chave do tipo CNPJ tem de ser o CNPJ do próprio fornecedor' USING ERRCODE = '22023';
      END IF;
    WHEN 'email' THEN
      v_chave := lower(v_chave);
      IF v_chave !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
        RAISE EXCEPTION 'e-mail inválido' USING ERRCODE = '22023';
      END IF;
    WHEN 'telefone' THEN
      v_chave := '+' || regexp_replace(v_chave, '\D', '', 'g');
      IF v_chave !~ '^\+[0-9]{12,13}$' THEN
        RAISE EXCEPTION 'telefone inválido: use DDI + DDD + número (ex.: +5511999998888)' USING ERRCODE = '22023';
      END IF;
    WHEN 'aleatoria' THEN
      v_chave := lower(v_chave);
      IF v_chave !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        RAISE EXCEPTION 'chave aleatória inválida' USING ERRCODE = '22023';
      END IF;
    WHEN 'cpf' THEN
      RAISE EXCEPTION 'chave CPF não é aceita: o titular tem de ser o CNPJ do fornecedor' USING ERRCODE = '22023';
    ELSE
      RAISE EXCEPTION 'tipo de chave inválido' USING ERRCODE = '22023';
  END CASE;

  BEGIN
    INSERT INTO public.pix_accounts
      (company_id, pix_tipo, pix_chave, pix_favorecido, titular_documento, status, liberada_em,
       is_active, created_by, updated_by)
    VALUES
      (p_company_id, p_pix_tipo, v_chave, nullif(btrim(coalesce(p_favorecido, '')), ''), v_titular,
       'cadastrada', now() + interval '24 hours', true, auth.uid(), auth.uid())
    RETURNING id INTO v_id;
  EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'esta chave já está cadastrada e ativa para o fornecedor' USING ERRCODE = '23505';
  END;
  RETURN v_id;
END;
$function$
