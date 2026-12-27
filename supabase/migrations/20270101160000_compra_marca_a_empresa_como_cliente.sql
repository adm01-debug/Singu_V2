-- Compra registrada faz da empresa um cliente (decisão do coordenador, 27/12/2026).
--
-- Antes: pedido.formalizado de empresa sem ficha de cliente voltava com CLIENTE_NAO_ENCONTRADO e a compra não entrava.
-- Agora a compra cria a ficha que falta. A marca e o papel de cliente vêm com ela, com data e origem; os outros papéis ficam.
--   * Empresa sem vendedor na carteira fica com o vendedor do próprio pedido, e o gestor é avisado e pode trocar.
--   * Sem vendedor no pedido, o gestor é avisado para definir. Quem já tem vendedor não muda.
--   * Empresa marcada como cliente sem ficha: clientes_criar_fichas_da_marca cria, sem inventar data de compra. É passo separado.
-- Funil de vendas: "Clientes" passa a contar quem tem a marca de cliente, e empresa com dois negócios abertos conta uma vez.

SET lock_timeout TO '5s';

ALTER TABLE public.customers DROP CONSTRAINT IF EXISTS customers_origem_cadastro_check;
ALTER TABLE public.customers ADD CONSTRAINT customers_origem_cadastro_check
  CHECK (origem_cadastro IS NULL OR origem_cadastro IN ('CADASTRO_VENDEDOR', 'PEDIDO', 'MARCA_DE_CLIENTE'));
COMMENT ON COLUMN public.customers.origem_cadastro IS
  'De onde veio a ficha: CADASTRO_VENDEDOR, PEDIDO (primeira compra) ou MARCA_DE_CLIENTE (empresa já marcada como cliente). Nulo: anterior a isto.';

CREATE OR REPLACE FUNCTION public.fn_cliente_pela_compra(p_company_id uuid, p_dp_colaborador_id text, p_pedido text)
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_nome text;
  v_cliente uuid;
  v_vendedor record;
BEGIN
  SELECT coalesce(nullif(btrim(c.nome_crm), ''), c.razao_social, 'Empresa sem nome') INTO v_nome
    FROM public.companies c WHERE c.id = p_company_id AND c.deleted_at IS NULL;
  IF v_nome IS NULL THEN
    RETURN;  -- inexistente ou arquivada: quem chama responde o erro
  END IF;
  INSERT INTO public.customers (company_id, origem_cadastro) VALUES (p_company_id, 'PEDIDO') ON CONFLICT (company_id) DO NOTHING;
  SELECT cu.id INTO v_cliente FROM public.customers cu WHERE cu.company_id = p_company_id AND cu.vendedor_id IS NULL AND cu.deleted_at IS NULL FOR UPDATE;
  IF v_cliente IS NULL THEN
    RETURN;  -- outro pedido ao mesmo tempo já definiu o vendedor
  END IF;
  SELECT u.id, u.name INTO v_vendedor FROM public.users u
   WHERE u.dp_colaborador_id = nullif(btrim(p_dp_colaborador_id), '') AND u.is_active AND (u.is_vendedor OR u.participa_rodizio_closer);
  IF v_vendedor.id IS NOT NULL THEN
    PERFORM public.transferir_cliente(v_cliente, v_vendedor.id, v_vendedor.name, NULL, 'Pedido ' || p_pedido);
  END IF;
  INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id, action_url)
  SELECT g, CASE WHEN v_vendedor.id IS NULL THEN 'Cliente comprou e está sem vendedor' ELSE 'Cliente novo na carteira' END,
         v_nome || CASE WHEN v_vendedor.id IS NULL THEN ' comprou e ninguém cuida da conta. Escolha o vendedor.'
                        ELSE ' comprou e ficou com ' || v_vendedor.name || ', que fez o pedido. Se for outra pessoa, troque na ficha.' END,
         'action_required', 'company', p_company_id, '/empresas/' || p_company_id
    FROM public.fn_leads_gestores() g;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.registrar_pedido_erp(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_company_id uuid;
  v_pedido_id text;
  v_cnpj text;
  v_data_pedido date;
  v_valor numeric(14,2);
  v_purchase_id uuid;
  v_is_primeira_compra boolean;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  v_pedido_id := p->>'pedido_id';
  v_data_pedido := (p->>'data_pedido')::date;
  v_valor := NULLIF(p->>'valor','')::numeric(14,2);

  IF v_pedido_id IS NULL OR v_data_pedido IS NULL THEN
    RETURN jsonb_build_object('status','error','code','PARAMETROS_INVALIDOS',
      'message','pedido_id e data_pedido são obrigatórios');
  END IF;

  IF p ? 'company_id' THEN
    v_company_id := (p->>'company_id')::uuid;
  ELSE
    v_cnpj := regexp_replace(COALESCE(p->>'cnpj',''), '\D', '', 'g');
    SELECT id INTO v_company_id FROM public.companies
      WHERE regexp_replace(COALESCE(cnpj,''), '\D', '', 'g') = v_cnpj
      LIMIT 1;
  END IF;

  IF v_company_id IS NULL THEN
    INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)
    VALUES ('registrar_pedido_erp', 'inbound', 'error', p, 'CLIENTE_NAO_ENCONTRADO');
    RETURN jsonb_build_object('status','error','code','CLIENTE_NAO_ENCONTRADO');
  END IF;

  SELECT cu.* INTO v_customer FROM public.customers cu
    WHERE cu.company_id = v_company_id LIMIT 1;

  -- Sem ficha de cliente, ou com ficha e sem vendedor: quem compra é cliente, e fica com o vendedor do pedido.
  IF v_customer.id IS NULL OR (v_customer.vendedor_id IS NULL AND v_customer.deleted_at IS NULL) THEN
    PERFORM public.fn_cliente_pela_compra(v_company_id, p->'ids'->>'dp_colaborador_id', v_pedido_id);
    SELECT cu.* INTO v_customer FROM public.customers cu WHERE cu.company_id = v_company_id LIMIT 1;
  END IF;
  IF v_customer.id IS NULL THEN
    INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)
    VALUES ('registrar_pedido_erp', 'inbound', 'error', p, 'CLIENTE_NAO_ENCONTRADO');
    RETURN jsonb_build_object('status','error','code','CLIENTE_NAO_ENCONTRADO');
  END IF;

  v_is_primeira_compra := v_customer.data_primeira_compra IS NULL;

  INSERT INTO public.customer_purchases
    (customer_id, company_id, origem, origem_pedido_id, data_pedido, valor,
     vendedor_id, vendedor_credito_id, raw)
  VALUES
    (v_customer.id, v_company_id, COALESCE(p->>'origem','MANUAL'), v_pedido_id, v_data_pedido, v_valor,
     v_customer.vendedor_id, v_customer.vendedor_id, p)
  ON CONFLICT (origem, origem_pedido_id) DO NOTHING
  RETURNING id INTO v_purchase_id;

  IF v_purchase_id IS NULL THEN
    RETURN jsonb_build_object('status','ok','code','JA_PROCESSADO','pedido_id',v_pedido_id);
  END IF;

  RETURN jsonb_build_object('status','success','purchase_id',v_purchase_id,
    'customer_id', v_customer.id, 'primeira_compra', v_is_primeira_compra);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_sales_funnel()
 RETURNS TABLE(stage text, stage_order integer, count bigint, value numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  RETURN QUERY
  WITH stages AS (
    SELECT unnest(ARRAY['novo', 'contatado', 'qualificando', 'qualificado', 'negociacao', 'proposta', 'fechamento', 'cliente', 'perdido']) as stage_name,
           generate_series(1, 9) as stage_order
  )
  SELECT 
    s.stage_name::text as stage,
    s.stage_order::int,
    COUNT(DISTINCT c.id)::bigint as count,
    COALESCE(SUM(d.valor), 0)::numeric as value
  FROM stages s
  -- cliente é quem tem a marca de cliente; o estágio do lead ninguém preenche depois da venda
  LEFT JOIN companies c ON CASE WHEN c.is_customer THEN 'cliente' ELSE c.lead_status END = s.stage_name AND c.deleted_at IS NULL
  LEFT JOIN deals d ON d.company_id = c.id AND d.status NOT IN ('ganho', 'perdido')
  GROUP BY s.stage_name, s.stage_order
  ORDER BY s.stage_order;
END;
$function$;

-- Empresa marcada como cliente e sem ficha. Só conta por padrão; repetir não cria outra. Volta: arquivar as fichas desta origem.
CREATE OR REPLACE FUNCTION public.clientes_criar_fichas_da_marca(p_limite integer DEFAULT 1000, p_simular boolean DEFAULT true)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_n integer := 0;
  v_faltam integer;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF NOT p_simular THEN
    INSERT INTO public.customers (company_id, origem_cadastro)
    SELECT c.id, 'MARCA_DE_CLIENTE' FROM public.companies c
     WHERE c.is_customer AND c.deleted_at IS NULL AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id)
     ORDER BY c.id LIMIT greatest(p_limite, 1)
    ON CONFLICT (company_id) DO NOTHING;
    GET DIAGNOSTICS v_n = ROW_COUNT;
  END IF;
  SELECT count(*) INTO v_faltam FROM public.companies c
   WHERE c.is_customer AND c.deleted_at IS NULL AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id);
  RETURN jsonb_build_object('simulacao', p_simular, 'criadas', v_n, 'faltam', v_faltam);
END;
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_cliente_pela_compra(uuid, text, text)', 'clientes_criar_fichas_da_marca(integer, boolean)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; fichas, compras e vendedores já gravados ficam):
-- recriar registrar_pedido_erp e get_sales_funnel como estavam (estado anterior guardado antes de aplicar) e
-- DROP FUNCTION IF EXISTS public.fn_cliente_pela_compra(uuid, text, text), public.clientes_criar_fichas_da_marca(integer, boolean);
-- a regra de origem_cadastro fica: as fichas novas usam os dois valores a mais.
