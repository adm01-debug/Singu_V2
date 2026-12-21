-- A4-002: contagem para a tela "Empresas sem dono" (aba Redistribuicao).
-- `carteira_sanear_flag_cliente` e `carteira_materializar_empresas` sao reservadas ao service role
-- (edge `carteira-admin`); este resumo e somente leitura e pode ser consultado pelo admin no front.
CREATE OR REPLACE FUNCTION public.carteira_sem_dono_resumo()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_empresas_sem_cadastro int;
  v_clientes_sem_dono int;
  v_elegiveis int;
BEGIN
  IF auth.uid() IS NOT NULL AND NOT has_role(auth.uid(), 'admin'::app_role) THEN
    RAISE EXCEPTION 'Apenas administradores consultam o resumo de clientes sem dono'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT count(*) INTO v_empresas_sem_cadastro
    FROM public.companies c
   WHERE c.status = 'ativo'
     AND c.deleted_at IS NULL
     AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id);

  SELECT count(*),
         count(*) FILTER (WHERE NOT (
           EXISTS (SELECT 1 FROM public.carteira_protecoes p
                    WHERE p.customer_id = cu.id AND p.encerrada_em IS NULL)
           OR c.ic_reprovada_em IS NOT NULL
           OR (cu.origem_cadastro IS NOT DISTINCT FROM 'CADASTRO_VENDEDOR'
               AND NOT EXISTS (SELECT 1 FROM public.customer_purchases cp WHERE cp.customer_id = cu.id)
               AND NOT EXISTS (SELECT 1 FROM public.validacoes_ic v
                                WHERE v.customer_id = cu.id AND v.status = 'APROVADA'))
         ))
    INTO v_clientes_sem_dono, v_elegiveis
    FROM public.customers cu
    JOIN public.companies c ON c.id = cu.company_id
   WHERE cu.deleted_at IS NULL
     AND cu.vendedor_id IS NULL
     AND c.status = 'ativo'
     AND c.deleted_at IS NULL;

  RETURN jsonb_build_object(
    'empresas_sem_cadastro', v_empresas_sem_cadastro,
    'clientes_sem_dono', v_clientes_sem_dono,
    'clientes_sem_dono_elegiveis', v_elegiveis
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_sem_dono_resumo() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.carteira_sem_dono_resumo() TO authenticated, service_role;

COMMENT ON FUNCTION public.carteira_sem_dono_resumo() IS
  'Contagem de empresas ativas sem cadastro em customers e de clientes ativos sem vendedor, com quantos sao elegiveis ao rodizio (A4-002).';
