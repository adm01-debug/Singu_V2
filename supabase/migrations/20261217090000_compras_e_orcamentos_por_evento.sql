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
  v_quando timestamptz;
  v_res jsonb;
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
BEGIN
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
    IF nullif(p_evento.ids->>'gifts_orcamento_id', '') IS NOT NULL THEN
      UPDATE public.customer_quotes SET pedido_id = v_ref, convertido_em = v_quando, updated_at = now()
       WHERE origem = 'GIFTS' AND origem_orcamento_id = p_evento.ids->>'gifts_orcamento_id' AND pedido_id IS NULL;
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
     WHERE e.processado_em IS NULL AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado')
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
-- DROP POLICY IF EXISTS customer_purchases_carteira_select ON public.customer_purchases;
-- DROP TABLE IF EXISTS public.customer_quotes;
-- ALTER TABLE public.customer_purchases DROP COLUMN IF EXISTS contact_id;
