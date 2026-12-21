-- Compras e orçamentos do cliente chegam ao Singu pela malha de eventos (16/12/2026).
--
-- Donos (manual do ecossistema, parte 2.2): orçamento = Promo Gifts; pedido = Promo Champions.
-- O Singu NÃO copia o documento: guarda o vínculo (empresa + contato) e um resumo, para status do
-- cliente (ativo / ex-cliente / prospect), carteira, rodízio e histórico de relacionamento.
-- Regra do dono (24/09/2026): compra = pedido emitido no Champions -> evento `pedido.formalizado`.
--
-- 1. customer_purchases ganha o contato que comprou.
-- 2. customer_quotes: resumo de cada orçamento enviado (evento `orcamento.enviado`).
-- 3. Processador da caixa de entrada (evento_inbox): transforma o evento no registro de negócio.
-- 4. Vendedor enxerga compras e orçamentos da própria carteira.
-- 5. Fornecedor é o contrário: o que NÓS compramos dele. supplier_purchases guarda o resumo da ordem
--    de compra (`compra.emitida`, dono Promo Supply) e supplier_purchase_events os pagamentos
--    (`pagamento.efetuado`, Promo Finance) e as divergências no recebimento (`ocorrencia.aberta`, Estoki).
BEGIN;

-- ------------------------------------------------------------------ 1. contato na compra
ALTER TABLE public.customer_purchases
  ADD COLUMN IF NOT EXISTS contact_id uuid REFERENCES public.contacts(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS idx_customer_purchases_contact
  ON public.customer_purchases (contact_id) WHERE contact_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_customer_purchases_company_data
  ON public.customer_purchases (company_id, data_pedido DESC);
COMMENT ON COLUMN public.customer_purchases.contact_id IS
  'Contato do Singu que fez o pedido (ids.singu_contato_id do evento pedido.formalizado).';

-- ------------------------------------------------------------------ 2. orçamentos enviados
CREATE TABLE IF NOT EXISTS public.customer_quotes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id),
  contact_id uuid REFERENCES public.contacts(id) ON DELETE SET NULL,
  origem text NOT NULL DEFAULT 'GIFTS' CHECK (origem IN ('GIFTS', 'MANUAL')),
  origem_orcamento_id text NOT NULL,
  numero text,
  enviado_em timestamptz NOT NULL,
  validade date,
  valor_total numeric(14,2),
  canais text[] NOT NULL DEFAULT '{}',
  -- pedido do Champions que nasceu deste orçamento (preenchido por pedido.formalizado)
  pedido_id text,
  convertido_em timestamptz,
  raw jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (origem, origem_orcamento_id)
);
COMMENT ON TABLE public.customer_quotes IS
  'Resumo de orçamento enviado ao cliente. O documento (itens, PDF) é do Promo Gifts; aqui fica só o vínculo com empresa/contato e o marco, para o histórico de relacionamento.';
CREATE INDEX IF NOT EXISTS idx_customer_quotes_company ON public.customer_quotes (company_id, enviado_em DESC);
CREATE INDEX IF NOT EXISTS idx_customer_quotes_contact ON public.customer_quotes (contact_id) WHERE contact_id IS NOT NULL;

ALTER TABLE public.customer_quotes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.customer_quotes FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.customer_quotes TO authenticated;
GRANT ALL ON public.customer_quotes TO service_role;

DROP POLICY IF EXISTS customer_quotes_service ON public.customer_quotes;
CREATE POLICY customer_quotes_service ON public.customer_quotes
  FOR ALL TO service_role USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS customer_quotes_gestor_select ON public.customer_quotes;
CREATE POLICY customer_quotes_gestor_select ON public.customer_quotes
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
      OR (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));
DROP POLICY IF EXISTS customer_quotes_carteira_select ON public.customer_quotes;
CREATE POLICY customer_quotes_carteira_select ON public.customer_quotes
  FOR SELECT TO authenticated
  USING (company_id IN (SELECT public.fn_carteira_minhas_empresas()));

-- ------------------------------------------------------------------ 4. carteira vê as próprias compras
DROP POLICY IF EXISTS customer_purchases_carteira_select ON public.customer_purchases;
CREATE POLICY customer_purchases_carteira_select ON public.customer_purchases
  FOR SELECT TO authenticated
  USING (company_id IN (SELECT public.fn_carteira_minhas_empresas()));

-- ------------------------------------------------------------------ 5. compras feitas com o fornecedor
CREATE TABLE IF NOT EXISTS public.supplier_purchases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id),
  supplier_id uuid REFERENCES public.suppliers(id) ON DELETE SET NULL,
  origem text NOT NULL DEFAULT 'SUPPLY' CHECK (origem IN ('SUPPLY', 'MANUAL')),
  origem_compra_id text NOT NULL,
  numero text,
  emitida_em timestamptz NOT NULL,
  previsao_chegada timestamptz,
  valor_total numeric(14,2),
  moeda text,
  qtd_itens integer NOT NULL DEFAULT 0,
  -- pedidos de venda do Champions atendidos por esta ordem de compra
  pedidos_champions text[] NOT NULL DEFAULT '{}',
  raw jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (origem, origem_compra_id)
);
COMMENT ON TABLE public.supplier_purchases IS
  'Resumo de ordem de compra emitida a um fornecedor. O documento (itens, preços, negociação) é do Promo Supply; aqui fica o vínculo com o cadastro do fornecedor, para o histórico e a nota dele.';
CREATE INDEX IF NOT EXISTS idx_supplier_purchases_company ON public.supplier_purchases (company_id, emitida_em DESC);

CREATE TABLE IF NOT EXISTS public.supplier_purchase_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  purchase_id uuid NOT NULL REFERENCES public.supplier_purchases(id),
  tipo text NOT NULL CHECK (tipo IN ('PAGAMENTO', 'OCORRENCIA')),
  -- id do pagamento no Finance ou da ocorrência no Estoki: é o que impede contar duas vezes
  origem_ref text NOT NULL,
  ocorrido_em timestamptz NOT NULL,
  valor numeric(14,2),
  parcela_numero integer,
  quantidade numeric,
  motivo text,
  raw jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tipo, origem_ref)
);
COMMENT ON TABLE public.supplier_purchase_events IS
  'Pagamentos feitos e divergências de recebimento de cada compra com fornecedor (resumo; o comprovante fica no Promo Finance e a ocorrência no Estoki).';
CREATE INDEX IF NOT EXISTS idx_supplier_purchase_events_purchase ON public.supplier_purchase_events (purchase_id, ocorrido_em DESC);

ALTER TABLE public.supplier_purchases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.supplier_purchase_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.supplier_purchases, public.supplier_purchase_events FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.supplier_purchases, public.supplier_purchase_events TO authenticated;
GRANT ALL ON public.supplier_purchases, public.supplier_purchase_events TO service_role;

DROP POLICY IF EXISTS supplier_purchases_service ON public.supplier_purchases;
CREATE POLICY supplier_purchases_service ON public.supplier_purchases
  FOR ALL TO service_role USING (true) WITH CHECK (true);
-- Quem lê: gestão, compras e financeiro, além do responsável pelo cadastro do fornecedor.
DROP POLICY IF EXISTS supplier_purchases_select ON public.supplier_purchases;
CREATE POLICY supplier_purchases_select ON public.supplier_purchases
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
      OR (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role))
      OR (SELECT public.has_role((SELECT auth.uid()), 'compras'::public.app_role))
      OR (SELECT public.has_role((SELECT auth.uid()), 'financeiro'::public.app_role))
      OR EXISTS (SELECT 1 FROM public.companies c
                  WHERE c.id = supplier_purchases.company_id AND c.deleted_at IS NULL
                    AND c.user_id = (SELECT auth.uid())));
DROP POLICY IF EXISTS supplier_purchase_events_service ON public.supplier_purchase_events;
CREATE POLICY supplier_purchase_events_service ON public.supplier_purchase_events
  FOR ALL TO service_role USING (true) WITH CHECK (true);
-- O evento segue a compra: quem enxerga a compra (policy acima) enxerga os eventos dela.
DROP POLICY IF EXISTS supplier_purchase_events_select ON public.supplier_purchase_events;
CREATE POLICY supplier_purchase_events_select ON public.supplier_purchase_events
  FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.supplier_purchases p WHERE p.id = supplier_purchase_events.purchase_id));

-- Processa os três eventos de fornecedor. Chamado por fn_evento_inbox_aplicar.
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_fornecedor(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  v_ref text := nullif(p_evento.ids->>'supply_pedido_compra_id', '');
  v_forn text := coalesce(p_evento.ids->>'singu_fornecedor_id', '');
  v_empresa uuid;
  v_fornecedor uuid;
  v_compra uuid;
  v_itens jsonb;
  v_resultado text;
  r public.evento_inbox;
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
BEGIN
  IF v_ref IS NULL THEN
    RETURN 'SEM_COMPRA';
  END IF;

  IF p_evento.tipo = 'compra.emitida' THEN
    IF v_forn !~ c_uuid THEN
      RETURN 'SEM_FORNECEDOR_DO_SINGU';
    END IF;
    -- o id pode ser o do cadastro de fornecedor ou o da empresa marcada como fornecedora
    SELECT s.id, s.company_id INTO v_fornecedor, v_empresa FROM public.suppliers s WHERE s.id = v_forn::uuid;
    IF v_empresa IS NULL THEN
      SELECT c.id INTO v_empresa FROM public.companies c WHERE c.id = v_forn::uuid;
      SELECT s.id INTO v_fornecedor FROM public.suppliers s WHERE s.company_id = v_empresa ORDER BY s.created_at LIMIT 1;
    END IF;
    IF v_empresa IS NULL THEN
      RETURN 'FORNECEDOR_NAO_ENCONTRADO';
    END IF;
    v_itens := CASE WHEN jsonb_typeof(p_evento.dados->'itens') = 'array' THEN p_evento.dados->'itens' ELSE '[]'::jsonb END;
    INSERT INTO public.supplier_purchases
      (company_id, supplier_id, origem, origem_compra_id, numero, emitida_em, previsao_chegada, valor_total,
       moeda, qtd_itens, pedidos_champions, raw)
    VALUES
      (v_empresa, v_fornecedor, 'SUPPLY', v_ref, p_evento.dados->>'numero',
       coalesce(nullif(p_evento.dados->>'emitida_em', '')::timestamptz, p_evento.ocorrido_em, now()),
       nullif(p_evento.dados->>'previsao_chegada', '')::timestamptz,
       nullif(p_evento.dados->>'valor_total', '')::numeric(14,2),
       nullif(p_evento.dados->>'moeda', ''),
       jsonb_array_length(v_itens),
       coalesce(ARRAY(SELECT DISTINCT i->>'champions_pedido_id' FROM jsonb_array_elements(v_itens) i
                       WHERE nullif(i->>'champions_pedido_id', '') IS NOT NULL ORDER BY 1), '{}'),
       jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids))
    ON CONFLICT (origem, origem_compra_id) DO UPDATE SET
      -- reemissão da mesma ordem: vale o dado mais recente; a data de emissão original é preservada
      numero = coalesce(EXCLUDED.numero, public.supplier_purchases.numero),
      previsao_chegada = coalesce(EXCLUDED.previsao_chegada, public.supplier_purchases.previsao_chegada),
      valor_total = coalesce(EXCLUDED.valor_total, public.supplier_purchases.valor_total),
      moeda = coalesce(EXCLUDED.moeda, public.supplier_purchases.moeda),
      qtd_itens = EXCLUDED.qtd_itens,
      pedidos_champions = EXCLUDED.pedidos_champions,
      raw = EXCLUDED.raw,
      updated_at = now();
    -- pagamento ou ocorrência que chegou antes da compra estava esperando por ela
    FOR r IN
      SELECT * FROM public.evento_inbox e
       WHERE e.processado_em IS NULL AND e.tipo IN ('pagamento.efetuado', 'ocorrencia.aberta')
         AND e.ids->>'supply_pedido_compra_id' = v_ref AND e.evento_id <> p_evento.evento_id
       ORDER BY e.recebido_em
    LOOP
      BEGIN
        v_resultado := public.fn_evento_inbox_aplicar_fornecedor(r);
      EXCEPTION WHEN OTHERS THEN
        v_resultado := 'ERRO';
      END;
      IF v_resultado = 'OK' THEN
        UPDATE public.evento_inbox e SET processado_em = now() WHERE e.evento_id = r.evento_id;
      END IF;
    END LOOP;
    RETURN 'OK';
  END IF;

  SELECT p.id INTO v_compra FROM public.supplier_purchases p WHERE p.origem = 'SUPPLY' AND p.origem_compra_id = v_ref;
  IF v_compra IS NULL THEN
    RETURN 'COMPRA_NAO_ENCONTRADA';  -- fica pendente até a compra.emitida chegar
  END IF;

  IF p_evento.tipo = 'pagamento.efetuado' THEN
    IF nullif(p_evento.dados->>'pagamento_id', '') IS NULL THEN
      RETURN 'SEM_PAGAMENTO';
    END IF;
    INSERT INTO public.supplier_purchase_events (purchase_id, tipo, origem_ref, ocorrido_em, valor, parcela_numero, raw)
    VALUES (v_compra, 'PAGAMENTO', p_evento.dados->>'pagamento_id',
            coalesce(nullif(p_evento.dados->>'pago_em', '')::timestamptz, p_evento.ocorrido_em, now()),
            nullif(p_evento.dados->>'valor', '')::numeric(14,2),
            nullif(p_evento.dados->>'parcela_numero', '')::integer,
            jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids))
    ON CONFLICT (tipo, origem_ref) DO NOTHING;
    RETURN 'OK';
  END IF;

  -- ocorrencia.aberta
  IF nullif(p_evento.dados->>'ocorrencia_id', '') IS NULL THEN
    RETURN 'SEM_OCORRENCIA';
  END IF;
  INSERT INTO public.supplier_purchase_events (purchase_id, tipo, origem_ref, ocorrido_em, quantidade, motivo, raw)
  VALUES (v_compra, 'OCORRENCIA', p_evento.dados->>'ocorrencia_id',
          coalesce(nullif(p_evento.dados->>'aberta_em', '')::timestamptz, p_evento.ocorrido_em, now()),
          nullif(p_evento.dados->>'quantidade_divergente', '')::numeric,
          left(p_evento.dados->>'motivo', 500),
          jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids))
  ON CONFLICT (tipo, origem_ref) DO NOTHING;
  RETURN 'OK';
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_evento_inbox_aplicar_fornecedor(public.evento_inbox) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_evento_inbox_aplicar_fornecedor(public.evento_inbox) TO service_role;

-- ------------------------------------------------------------------ 3. processador da caixa de entrada
-- Roda dentro do INSERT da edge `eventos-inbox` (service_role). Nunca derruba o recebimento:
-- evento que não dá para processar fica com processado_em nulo e o motivo em integration_logs,
-- e pode ser reprocessado por fn_evento_inbox_reprocessar().
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  v_empresa uuid;
  v_contato uuid;
  v_ref text;
  v_orc text;
  v_quando timestamptz;
  v_res jsonb;
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
BEGIN
  IF p_evento.tipo IN ('compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta') THEN
    RETURN public.fn_evento_inbox_aplicar_fornecedor(p_evento);
  END IF;
  IF p_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado') THEN
    RETURN 'IGNORADO';  -- tipo que o Singu recebe mas não transforma em registro
  END IF;

  IF coalesce(p_evento.ids->>'singu_empresa_id', '') !~ c_uuid THEN
    RETURN 'SEM_EMPRESA_DO_SINGU';
  END IF;
  SELECT id INTO v_empresa FROM public.companies WHERE id = (p_evento.ids->>'singu_empresa_id')::uuid;
  IF v_empresa IS NULL THEN
    RETURN 'EMPRESA_NAO_ENCONTRADA';
  END IF;
  IF coalesce(p_evento.ids->>'singu_contato_id', '') ~ c_uuid THEN
    SELECT id INTO v_contato FROM public.contacts WHERE id = (p_evento.ids->>'singu_contato_id')::uuid;
  END IF;

  IF p_evento.tipo = 'pedido.formalizado' THEN
    v_ref := nullif(p_evento.ids->>'champions_pedido_id', '');
    v_quando := coalesce(nullif(p_evento.dados->>'formalizado_em', '')::timestamptz, p_evento.ocorrido_em, now());
    IF v_ref IS NULL THEN
      RETURN 'SEM_PEDIDO';
    END IF;
    v_res := public.registrar_pedido_erp(jsonb_build_object(
      'company_id', v_empresa,
      'pedido_id', v_ref,
      'data_pedido', (v_quando AT TIME ZONE 'America/Sao_Paulo')::date,
      'valor', p_evento.dados->>'valor_total',
      'origem', 'ERP',
      'evento_id', p_evento.evento_id,
      'ids', p_evento.ids,
      'dados', p_evento.dados));
    IF v_res->>'status' = 'error' THEN
      RETURN v_res->>'code';
    END IF;
    IF v_contato IS NOT NULL THEN
      UPDATE public.customer_purchases SET contact_id = v_contato
       WHERE origem = 'ERP' AND origem_pedido_id = v_ref AND contact_id IS NULL;
    END IF;
    -- o contrato do pedido.formalizado fecha `ids`; o orçamento de origem viaja em `dados`
    v_orc := coalesce(nullif(p_evento.dados->>'gifts_orcamento_id', ''), nullif(p_evento.ids->>'gifts_orcamento_id', ''));
    IF v_orc IS NOT NULL THEN
      UPDATE public.customer_quotes SET pedido_id = v_ref, convertido_em = v_quando, updated_at = now()
       WHERE origem = 'GIFTS' AND origem_orcamento_id = v_orc AND pedido_id IS NULL;
    END IF;
    RETURN 'OK';
  END IF;

  -- orcamento.enviado
  v_ref := nullif(p_evento.ids->>'gifts_orcamento_id', '');
  IF v_ref IS NULL THEN
    RETURN 'SEM_ORCAMENTO';
  END IF;
  v_quando := coalesce(nullif(p_evento.dados->>'enviado_em', '')::timestamptz, p_evento.ocorrido_em, now());
  INSERT INTO public.customer_quotes
    (company_id, contact_id, origem, origem_orcamento_id, numero, enviado_em, validade, valor_total, canais, raw)
  VALUES
    (v_empresa, v_contato, 'GIFTS', v_ref, p_evento.dados->>'numero', v_quando,
     nullif(p_evento.dados->>'validade', '')::date,
     nullif(p_evento.dados->>'valor_total', '')::numeric(14,2),
     coalesce(ARRAY(SELECT jsonb_array_elements_text(
       CASE WHEN jsonb_typeof(p_evento.dados->'canais') = 'array' THEN p_evento.dados->'canais' ELSE '[]'::jsonb END)), '{}'),
     jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids, 'dados', p_evento.dados))
  ON CONFLICT (origem, origem_orcamento_id) DO UPDATE SET
    -- reenvio do mesmo orçamento: vale o envio mais recente; o vínculo com o pedido é preservado
    contact_id = coalesce(EXCLUDED.contact_id, public.customer_quotes.contact_id),
    numero = coalesce(EXCLUDED.numero, public.customer_quotes.numero),
    enviado_em = GREATEST(EXCLUDED.enviado_em, public.customer_quotes.enviado_em),
    validade = coalesce(EXCLUDED.validade, public.customer_quotes.validade),
    valor_total = coalesce(EXCLUDED.valor_total, public.customer_quotes.valor_total),
    canais = EXCLUDED.canais,
    raw = EXCLUDED.raw,
    updated_at = now();
  RETURN 'OK';
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_evento_inbox_aplicar(public.evento_inbox) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_evento_inbox_aplicar(public.evento_inbox) TO service_role;

CREATE OR REPLACE FUNCTION public.trg_evento_inbox_processar()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  v_resultado text;
BEGIN
  BEGIN
    v_resultado := public.fn_evento_inbox_aplicar(NEW);
  EXCEPTION WHEN OTHERS THEN
    v_resultado := 'ERRO: ' || SQLERRM;
  END;
  IF v_resultado IN ('OK', 'IGNORADO') THEN
    NEW.processado_em := now();
  ELSE
    INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)
    VALUES ('evento_inbox:' || NEW.tipo, 'inbound', 'error',
            jsonb_build_object('evento_id', NEW.evento_id, 'ids', NEW.ids), v_resultado);
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.trg_evento_inbox_processar() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_evento_inbox_processar ON public.evento_inbox;
CREATE TRIGGER trg_evento_inbox_processar
  BEFORE INSERT ON public.evento_inbox
  FOR EACH ROW EXECUTE FUNCTION public.trg_evento_inbox_processar();

-- Reprocessa o que ficou pendente (ex.: a empresa foi cadastrada depois do evento).
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
RETURNS TABLE (evento_id uuid, tipo text, resultado text)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  r public.evento_inbox;
  v_resultado text;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT * FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    BEGIN
      v_resultado := public.fn_evento_inbox_aplicar(r);
    EXCEPTION WHEN OTHERS THEN
      v_resultado := 'ERRO: ' || SQLERRM;
    END;
    IF v_resultado = 'OK' THEN
      UPDATE public.evento_inbox e SET processado_em = now() WHERE e.evento_id = r.evento_id;
    END IF;
    evento_id := r.evento_id; tipo := r.tipo; resultado := v_resultado;
    RETURN NEXT;
  END LOOP;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_evento_inbox_reprocessar(integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_evento_inbox_reprocessar(integer) TO service_role;

COMMIT;

-- DOWN MIGRATION (Rollback):
-- DROP TRIGGER IF EXISTS trg_evento_inbox_processar ON public.evento_inbox;
-- DROP FUNCTION IF EXISTS public.fn_evento_inbox_reprocessar(integer), public.trg_evento_inbox_processar(),
--   public.fn_evento_inbox_aplicar(public.evento_inbox);
-- DROP FUNCTION IF EXISTS public.fn_evento_inbox_aplicar_fornecedor(public.evento_inbox);
-- DROP TABLE IF EXISTS public.supplier_purchase_events, public.supplier_purchases;
-- DROP POLICY IF EXISTS customer_purchases_carteira_select ON public.customer_purchases;
-- DROP TABLE IF EXISTS public.customer_quotes;
-- ALTER TABLE public.customer_purchases DROP COLUMN IF EXISTS contact_id;
