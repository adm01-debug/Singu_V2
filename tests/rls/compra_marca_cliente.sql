-- Compra registrada faz da empresa um cliente (migration 20270101160000):
--   1. sem ficha: a compra entra, cria a ficha, marca e fica com o vendedor do pedido;  2. fornecedor que compra continua fornecedor;
--   3. pedido sem vendedor conhecido: gestor define;  4. quem já tem vendedor não muda;  5. ficha sem vendedor recebe o do pedido;
--   6. pedido repetido não repete nada;  7. empresa arquivada continua erro;  8. fichas da marca: conta, cria, não inventa compra;
--   9. o funil conta quem tem a marca.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'compra.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'compra.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.pedido(p_empresa uuid, p_numero text, p_dp text DEFAULT NULL) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v uuid := gen_random_uuid();
BEGIN
  PERFORM set_config('request.jwt.claims', '{"role":"service_role"}', true), set_config('request.jwt.claim.sub', '', true);
  SET LOCAL ROLE service_role;
  PERFORM public.eventos_receber(v, 'pedido.formalizado', 'champions', now(), jsonb_strip_nulls(jsonb_build_object('champions_pedido_id', p_numero, 'singu_empresa_id', p_empresa, 'dp_colaborador_id', p_dp)),
    '{"formalizado_em":"2026-12-20T12:00:00Z","valor_total":100}');
  RESET ROLE;
  RETURN coalesce((SELECT erro FROM public.evento_inbox_erros WHERE evento_id = v AND resolvido_em IS NULL), 'OK');
END $$;
-- ficha:origem:vendedor:primeira compra:pedidos:marca:papéis
CREATE FUNCTION pg_temp.como_ficou(p_empresa uuid) RETURNS text LANGUAGE sql AS $$
  SELECT concat_ws(':', (SELECT concat_ws(':', coalesce(cu.origem_cadastro, '-'), coalesce(cu.vendedor_id::text, '-'), coalesce(cu.data_primeira_compra::text, '-'), cu.total_pedidos)
                           FROM public.customers cu WHERE cu.company_id = c.id), c.is_customer,
         (SELECT string_agg(r.papel, '+' ORDER BY r.papel) FROM public.company_roles r WHERE r.company_id = c.id AND r.encerrado_em IS NULL))
    FROM public.companies c WHERE c.id = p_empresa $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  g uuid := gen_random_uuid(); a uuid; b uuid; c uuid; d uuid; e uuid; f uuid; m uuid; n int; r jsonb; v_antes bigint;
BEGIN
  INSERT INTO auth.users(id, email) VALUES (g, 'g@compra.example.invalid');
  INSERT INTO public.profiles(id, email, full_name, is_active) VALUES (g, 'g@compra.example.invalid', 'Gestor', true) ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.user_roles(user_id, role) VALUES (g, 'manager') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor, is_active, dp_colaborador_id) VALUES (987660001, 'Vendedora do Pedido', true, true, 'dp-v'), (987660002, 'Vendedor da Carteira', true, true, 'dp-c'), (987660003, 'Saiu', true, false, 'dp-s');
  INSERT INTO public.companies(nome_crm) VALUES ('Compra A') RETURNING id INTO a;
  INSERT INTO public.companies(nome_crm, is_supplier) VALUES ('Compra B', true) RETURNING id INTO b;
  INSERT INTO public.companies(nome_crm) VALUES ('Compra C') RETURNING id INTO c;
  INSERT INTO public.companies(nome_crm) VALUES ('Compra D') RETURNING id INTO d;
  INSERT INTO public.companies(nome_crm) VALUES ('Compra E') RETURNING id INTO e;
  INSERT INTO public.companies(nome_crm, deleted_at) VALUES ('Compra F', now()) RETURNING id INTO f;
  INSERT INTO public.companies(nome_crm, is_customer) VALUES ('Marca M', true) RETURNING id INTO m;
  INSERT INTO public.companies(nome_crm) VALUES ('Sem marca S');
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (d, 987660002), (e, NULL);

  PERFORM pg_temp.confere('1. entrou', pg_temp.pedido(a, 'P-1', 'dp-v'), 'OK');
  PERFORM pg_temp.confere('1. ficha', pg_temp.como_ficou(a), 'PEDIDO:987660001:2026-12-20:1:t:cliente');
  PERFORM pg_temp.confere('1. compra com o vendedor', (SELECT string_agg(vendedor_id || '/' || valor, ',') FROM public.customer_purchases WHERE company_id = a), '987660001/100.00');
  PERFORM pg_temp.confere('1. histórico', (SELECT string_agg(vendedor_id::text, ',') FROM public.customer_ownership_history WHERE company_id = a AND data_fim IS NULL), '987660001');
  PERFORM pg_temp.confere('1. aviso', (SELECT string_agg(title || '|' || action_url, ',') FROM public.notifications WHERE user_id = g AND entity_id = a), 'Cliente novo na carteira|/empresas/' || a);
  PERFORM pg_temp.confere('2. entrou', pg_temp.pedido(b, 'P-2', 'dp-v'), 'OK');
  PERFORM pg_temp.confere('2. fornecedor continua', pg_temp.como_ficou(b), 'PEDIDO:987660001:2026-12-20:1:t:cliente+fornecedor');
  IF NOT (SELECT is_supplier FROM public.companies WHERE id = b) THEN RAISE EXCEPTION '2. perdeu a marca de fornecedor'; END IF;
  PERFORM pg_temp.confere('3. sem vendedor no pedido', pg_temp.pedido(c, 'P-3', 'dp-s'), 'OK');
  PERFORM pg_temp.confere('3. ficha', pg_temp.como_ficou(c), 'PEDIDO:-:2026-12-20:1:t:cliente');
  PERFORM pg_temp.confere('3. aviso', (SELECT string_agg(title, ',') FROM public.notifications WHERE user_id = g AND entity_id = c), 'Cliente comprou e está sem vendedor');
  PERFORM pg_temp.confere('4. entrou', pg_temp.pedido(d, 'P-4', 'dp-v'), 'OK');
  PERFORM pg_temp.confere('4. vendedor da carteira fica', pg_temp.como_ficou(d), '-:987660002:2026-12-20:1:t:cliente');
  PERFORM public.fn_cliente_pela_compra(d, 'dp-v', 'ao mesmo tempo');
  PERFORM pg_temp.confere('4. nem com dois pedidos juntos', pg_temp.como_ficou(d), '-:987660002:2026-12-20:1:t:cliente');
  IF EXISTS (SELECT 1 FROM public.notifications WHERE entity_id = d) THEN RAISE EXCEPTION '4. avisou sem ter mudado'; END IF;
  PERFORM pg_temp.confere('5. entrou', pg_temp.pedido(e, 'P-5', 'dp-v'), 'OK');
  PERFORM pg_temp.confere('5. ficha sem vendedor', pg_temp.como_ficou(e), '-:987660001:2026-12-20:1:t:cliente');
  PERFORM pg_temp.confere('6. repetido', pg_temp.pedido(a, 'P-1', 'dp-c'), 'OK');
  PERFORM pg_temp.confere('6. nada mudou', pg_temp.como_ficou(a), 'PEDIDO:987660001:2026-12-20:1:t:cliente');
  PERFORM pg_temp.confere('7. arquivada', pg_temp.pedido(f, 'P-7', 'dp-v'), 'CLIENTE_NAO_ENCONTRADO');
  IF EXISTS (SELECT 1 FROM public.customers WHERE company_id = f) THEN RAISE EXCEPTION '7. criou ficha de empresa arquivada'; END IF;

  r := public.clientes_criar_fichas_da_marca();
  IF NOT (r->>'simulacao')::boolean OR (r->>'criadas')::int <> 0 OR (r->>'faltam')::int < 1 OR EXISTS (SELECT 1 FROM public.customers WHERE company_id = m) THEN RAISE EXCEPTION '8. a simulação gravou: %', r; END IF;
  r := public.clientes_criar_fichas_da_marca(100000, false);
  IF EXISTS (SELECT 1 FROM public.customers cu JOIN public.companies co ON co.id = cu.company_id WHERE co.nome_crm = 'Sem marca S') THEN RAISE EXCEPTION '8. criou ficha de quem não é cliente'; END IF;
  PERFORM pg_temp.confere('8. ficha da marca', pg_temp.como_ficou(m), 'MARCA_DE_CLIENTE:-:-:0:t:cliente');
  r := public.clientes_criar_fichas_da_marca(100000, false);
  IF (r->>'criadas')::int <> 0 OR (r->>'faltam')::int <> 0 THEN RAISE EXCEPTION '8. repetir criou de novo: %', r; END IF;
  INSERT INTO public.deals(titulo, user_id, company_id, status, valor) VALUES ('Um', g, m, 'aberto', 1), ('Dois', g, m, 'aberto', 1);
  SELECT x.count INTO v_antes FROM public.get_sales_funnel() x WHERE x.stage = 'cliente';
  IF v_antes < 1 OR v_antes <> (SELECT count(*) FROM public.companies co WHERE co.is_customer AND co.deleted_at IS NULL) THEN
    RAISE EXCEPTION '9. o funil mostra % clientes', v_antes; END IF;

  IF has_function_privilege('authenticated', 'public.clientes_criar_fichas_da_marca(integer, boolean)', 'EXECUTE') OR has_function_privilege('authenticated', 'public.fn_cliente_pela_compra(uuid, text, text)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.registrar_pedido_erp(jsonb)', 'EXECUTE') THEN RAISE EXCEPTION 'aberta à API'; END IF;
END $prova$;
SELECT 'compra_marca_cliente: OK' AS result;
ROLLBACK;
