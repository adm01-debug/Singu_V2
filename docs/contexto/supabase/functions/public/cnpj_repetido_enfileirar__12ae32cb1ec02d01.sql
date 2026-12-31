CREATE OR REPLACE FUNCTION public.cnpj_repetido_enfileirar()
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_n integer;
BEGIN
  INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload)
  SELECT 'cnpj_repetido', p.cnpj || ':' || p.arquiva_id, 'cadastro de empresas',
         public.fn_revisao_payload_juncao('CNPJ repetido: ' || coalesce(p.detalhe->'fica'->>'nome', 'sem nome'), p.motivo_codigo,
           CASE p.motivo_codigo
             WHEN 'tres_ou_mais' THEN 'Três ou mais cadastros com o mesmo CNPJ'
             WHEN 'vendedores_diferentes' THEN 'Cada cadastro está com um vendedor'
             WHEN 'reprovada_ic' THEN 'Um dos cadastros foi reprovado pela Inteligência Comercial'
             WHEN 'tipos_diferentes' THEN 'Um é cooperativa ou agência e o outro não, ou são de tipos diferentes'
             ELSE 'Mesmo CNPJ com nomes diferentes' END,
           p.cnpj, p.fica_id, p.arquiva_id, p.detalhe)
    FROM public.cnpj_repetido_pares() p WHERE p.classe = 'duvidoso'
  ON CONFLICT (tipo, chave_origem) DO NOTHING;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END;
$function$
