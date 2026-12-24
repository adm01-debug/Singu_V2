-- A4-002: 9.024 empresas ativas nao tinham registro em `customers`. Sem esse registro a empresa
-- nao entra no rodizio (que so le `customers`), nao aparece na carga do vendedor e nunca recebe dono.
-- `fn_carteira_minhas_empresas()` ja resolve o escopo do vendedor por `customers.vendedor_id`,
-- entao materializar a linha basta para a empresa passar a ser distribuivel e visivel.
--
-- `carteira_materializar_empresas` (materializacao em lotes) esta em
-- `20261221132000_sync_company_type_flags_guarda.sql`, junto com a correcao do trigger que
-- tornava a operacao lenta demais para rodar em producao.
-- A `rodizio_distribuicao_staging.origem` so aceitava MANUAL, SUGESTAO_MOTOR e IMPORT_CSV.
-- A origem nova separa na tela o que veio de cliente sem dono do rodizio normal.
ALTER TABLE public.rodizio_distribuicao_staging
  DROP CONSTRAINT IF EXISTS rodizio_distribuicao_staging_origem_check;
ALTER TABLE public.rodizio_distribuicao_staging
  ADD CONSTRAINT rodizio_distribuicao_staging_origem_check
  CHECK (origem = ANY (ARRAY['MANUAL'::text, 'SUGESTAO_MOTOR'::text, 'IMPORT_CSV'::text, 'SUGESTAO_SEM_DONO'::text]));
CREATE OR REPLACE FUNCTION public.rodizio_sugerir_distribuicao_sem_dono(
  p_onda integer,
  p_limit integer DEFAULT 5000,
  p_criado_por_id integer DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_count int := 0;
  v_sugerido_id integer;
  v_max_por_closer int;
  v_recebeu integer;
  v_por_closer jsonb;
  v_lotados integer[];
  v_adiados int := 0;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('rodizio_sugerir_distribuicao_sem_dono'));

  -- Chamada pela edge (service role) ou por administrador.
  IF auth.uid() IS NOT NULL AND NOT has_role(auth.uid(), 'admin'::app_role) THEN
    RAISE EXCEPTION 'Apenas administradores distribuem clientes sem dono'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT COALESCE(NULLIF(valor, '')::int, 250) INTO v_max_por_closer
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA';
  v_max_por_closer := COALESCE(v_max_por_closer, 250);

  SELECT COALESCE(jsonb_object_agg(t.closer_destino_id::text, t.n), '{}'::jsonb),
         COALESCE(array_agg(t.closer_destino_id) FILTER (WHERE t.n >= v_max_por_closer), '{}')
    INTO v_por_closer, v_lotados
  FROM (
    SELECT st.closer_destino_id, count(*)::int AS n
      FROM public.rodizio_distribuicao_staging st
     WHERE st.onda = p_onda AND st.closer_destino_id IS NOT NULL AND st.status <> 'REJEITADO'
     GROUP BY st.closer_destino_id
  ) t;
  IF v_max_por_closer <= 0 THEN
    SELECT COALESCE(array_agg(u.id), '{}') INTO v_lotados
      FROM public.users u WHERE u.participa_rodizio_closer;
  END IF;

  -- Diferenca para `rodizio_sugerir_distribuicao`: aqui o alvo e o cliente SEM DONO.
  -- A funcao original filtra por vendedor/segmento e por isso nunca os encontra.
  FOR v_customer IN
    SELECT cu.id, cu.vendedor_id
      FROM public.customers cu
      JOIN public.companies c ON c.id = cu.company_id
     WHERE cu.deleted_at IS NULL
       AND cu.vendedor_id IS NULL
       AND c.status = 'ativo'
       AND c.deleted_at IS NULL
       AND NOT EXISTS (
         SELECT 1 FROM public.rodizio_distribuicao_staging st
          WHERE st.onda = p_onda AND st.customer_id = cu.id
       )
       -- Mesmas tres regras de `fn_rodizio_cliente_retido`, aplicadas so ate agora em
       -- `customers` sem dono. Evita a chamada por linha (160 us): 826 ms -> 195 ms para 300.
       AND NOT (
         EXISTS (
           SELECT 1 FROM public.carteira_protecoes p
            WHERE p.customer_id = cu.id AND p.encerrada_em IS NULL)
         OR c.ic_reprovada_em IS NOT NULL
         -- IS NOT DISTINCT FROM (e nao =) para nao anular o NOT quando a origem e NULL.
         OR (cu.origem_cadastro IS NOT DISTINCT FROM 'CADASTRO_VENDEDOR'
             AND NOT EXISTS (SELECT 1 FROM public.customer_purchases cp WHERE cp.customer_id = cu.id)
             AND NOT EXISTS (SELECT 1 FROM public.validacoes_ic v
                              WHERE v.customer_id = cu.id AND v.status = 'APROVADA'))
       )
     ORDER BY cu.created_at
     LIMIT COALESCE(p_limit, 5000)
  LOOP
    v_sugerido_id := public.fn_proximo_closer(v_customer.id, v_lotados);
    IF v_sugerido_id IS NULL AND public.fn_rodizio_sem_vaga_teto(v_customer.vendedor_id, v_lotados) THEN
      v_adiados := v_adiados + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.rodizio_distribuicao_staging
      (onda, customer_id, closer_destino_id, origem, status, criado_por_id)
    VALUES
      (p_onda, v_customer.id, v_sugerido_id, 'SUGESTAO_SEM_DONO', 'RASCUNHO', p_criado_por_id)
    ON CONFLICT (onda, customer_id) DO NOTHING;

    v_count := v_count + 1;
    IF v_sugerido_id IS NOT NULL THEN
      v_recebeu := COALESCE((v_por_closer ->> v_sugerido_id::text)::integer, 0) + 1;
      v_por_closer := jsonb_set(v_por_closer, ARRAY[v_sugerido_id::text], to_jsonb(v_recebeu));
      IF v_recebeu >= v_max_por_closer AND NOT (v_sugerido_id = ANY (v_lotados)) THEN
        v_lotados := array_append(v_lotados, v_sugerido_id);
      END IF;
    END IF;
  END LOOP;

  RETURN jsonb_build_object('status', 'success', 'onda', p_onda, 'clientes_sugeridos', v_count,
    'teto_por_closer', v_max_por_closer, 'por_closer', v_por_closer, 'adiados_teto', v_adiados);
END;
$function$;

REVOKE ALL ON FUNCTION public.rodizio_sugerir_distribuicao_sem_dono(integer, integer, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.rodizio_sugerir_distribuicao_sem_dono(integer, integer, integer) TO authenticated, service_role;

COMMENT ON FUNCTION public.rodizio_sugerir_distribuicao_sem_dono(integer, integer, integer) IS
  'Coloca no rascunho da onda os clientes sem dono. O rodizio_sugerir_distribuicao nao os enxerga porque ele filtra por vendedor/segmento (A4-002).';