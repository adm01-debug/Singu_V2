-- Empresa nova cadastrada pelo vendedor: 6 meses com ele + validação da Inteligência Comercial (IC)
-- (dono, 06/12/2026; regras.md, seção 4).
--
-- Como era: um vendedor cadastra empresa com INSERT em companies (policy singu_companies_insert,
-- user_id = auth.uid()), mas nada criava o registro de carteira (customers só aceita INSERT de admin).
-- A empresa ficava fora da carteira e do motor.
--
-- O que muda:
--   1. trigger AFTER INSERT em companies: se quem cadastrou tem o papel salesperson e a ponte
--      profiles.bitrix_user_id, cria customers com o vendedor (origem_cadastro = 'CADASTRO_VENDEDOR'),
--      abre a posse (customer_ownership_history) e põe proxima_rotacao_closer = cadastro + 6 meses.
--      Sem a ponte, registra o problema em integration_logs (a empresa é criada normalmente);
--   2. ela não roda sozinha: fn_rodizio_cliente_retido segura o cliente CADASTRO_VENDEDOR que nunca
--      comprou até a IC aprovar. Job diário carteira_enviar_validacao_ic(): vencidos os 6 meses sem
--      compra, abre validação PENDENTE com prazo de 7 dias; durante o prazo a empresa continua com o
--      vendedor. Prazo vencido sem decisão: registra o atraso (atraso_registrado_em + evento) e não
--      decide sozinho;
--   3. ic_aprovar(validacao_id) → APROVADA, entra no rodízio normal (proxima_rotacao_closer = hoje;
--      a trava de 20261206210000 continua valendo). ic_reprovar(validacao_id, motivo) → motivo
--      obrigatório; a empresa fica marcada em companies (ic_reprovada_em/_motivo/_por), sai da carteira e
--      do rodízio;
--   4. acesso: policy RESTRICTIVE em companies esconde a reprovada de quem não é admin, gestor (manager)
--      ou IC. Não mexe na regra geral de visibilidade (dono da linha ou admin); só exclui as reprovadas.
--      A IC ganha leitura só das empresas que estão na fila dela.
-- Compra durante a validação cancela a validação pendente (status CANCELADA, motivo COMPROU).

DO $migration$
BEGIN
  ALTER TABLE public.customers
    ADD COLUMN IF NOT EXISTS origem_cadastro text
      CHECK (origem_cadastro IS NULL OR origem_cadastro IN ('CADASTRO_VENDEDOR')),
    ADD COLUMN IF NOT EXISTS cadastrado_por_id integer REFERENCES public.users(id),
    ADD COLUMN IF NOT EXISTS cadastro_vendedor_em date;

  ALTER TABLE public.companies
    ADD COLUMN IF NOT EXISTS ic_reprovada_em timestamptz,
    ADD COLUMN IF NOT EXISTS ic_reprovada_motivo text,
    ADD COLUMN IF NOT EXISTS ic_reprovada_por uuid;

  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
      ('RODIZIO_MESES_EMPRESA_NOVA', '6',
       'Meses que a empresa nova cadastrada pelo vendedor fica com ele antes da validação da IC (dono, 06/12/2026).'),
      ('RODIZIO_PRAZO_VALIDACAO_IC_DIAS', '7',
       'Prazo da Inteligência Comercial para validar a empresa nova; enquanto isso ela fica com o vendedor (dono, 06/12/2026).')
    ON CONFLICT (chave) DO NOTHING;
  END IF;
END;
$migration$;

COMMENT ON COLUMN public.customers.origem_cadastro IS
  'CADASTRO_VENDEDOR = empresa nova cadastrada pelo vendedor (fica 6 meses com ele e passa pela IC antes do rodízio).';
COMMENT ON COLUMN public.companies.ic_reprovada_em IS
  'Preenchido = reprovada pela Inteligência Comercial (fora do IPC): sem acesso de vendedor e fora do rodízio.';

CREATE INDEX IF NOT EXISTS idx_customers_origem_cadastro
  ON public.customers (cadastro_vendedor_em) WHERE origem_cadastro IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.validacoes_ic (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid NOT NULL REFERENCES public.customers(id),
  company_id uuid NOT NULL REFERENCES public.companies(id),
  vendedor_id integer REFERENCES public.users(id),
  entrou_em timestamptz NOT NULL DEFAULT now(),
  prazo date NOT NULL,
  status text NOT NULL DEFAULT 'PENDENTE'
    CHECK (status IN ('PENDENTE', 'APROVADA', 'REPROVADA', 'CANCELADA')),
  motivo text,
  decidido_por uuid,
  decidido_em timestamptz,
  atraso_registrado_em timestamptz,
  CONSTRAINT validacoes_ic_reprovacao_com_motivo
    CHECK (status <> 'REPROVADA' OR NULLIF(btrim(motivo), '') IS NOT NULL)
);

COMMENT ON TABLE public.validacoes_ic IS
  'Fila da Inteligência Comercial: empresa nova do vendedor sem compra em 6 meses; 7 dias para validar (dono, 06/12/2026).';

CREATE UNIQUE INDEX IF NOT EXISTS uq_validacoes_ic_pendente_cliente
  ON public.validacoes_ic (customer_id) WHERE status = 'PENDENTE';
CREATE INDEX IF NOT EXISTS idx_validacoes_ic_cliente ON public.validacoes_ic (customer_id);
CREATE INDEX IF NOT EXISTS idx_validacoes_ic_company ON public.validacoes_ic (company_id);
CREATE INDEX IF NOT EXISTS idx_validacoes_ic_pendente_prazo
  ON public.validacoes_ic (prazo) WHERE status = 'PENDENTE';

-- admin, gestor (manager) ou IC. Compara o papel como texto: o valor 'inteligencia_comercial' do enum
-- nasce na migration anterior e não pode aparecer como literal na mesma transação.
CREATE OR REPLACE FUNCTION public.fn_pode_ver_reprovadas_ic()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT auth.uid() IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = auth.uid() AND ur.role::text IN ('admin', 'manager', 'inteligencia_comercial')
  );
$function$;

CREATE OR REPLACE FUNCTION public.fn_eh_inteligencia_comercial()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT auth.uid() IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = auth.uid() AND ur.role::text = 'inteligencia_comercial'
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_pode_ver_reprovadas_ic() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.fn_eh_inteligencia_comercial() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_pode_ver_reprovadas_ic() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.fn_eh_inteligencia_comercial() TO authenticated, service_role;

ALTER TABLE public.validacoes_ic ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS validacoes_ic_select ON public.validacoes_ic;
CREATE POLICY validacoes_ic_select ON public.validacoes_ic
  FOR SELECT TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()));

REVOKE ALL ON TABLE public.validacoes_ic FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.validacoes_ic TO authenticated;
GRANT ALL ON TABLE public.validacoes_ic TO service_role;

-- Reprovada pela IC: invisível para vendedor (só admin/gestor/IC). RESTRICTIVE = soma-se, como "E",
-- às policies que já existem; não altera quem vê as demais empresas.
DROP POLICY IF EXISTS companies_reprovada_ic_restrita ON public.companies;
CREATE POLICY companies_reprovada_ic_restrita ON public.companies
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (ic_reprovada_em IS NULL OR (SELECT public.fn_pode_ver_reprovadas_ic()))
  WITH CHECK (ic_reprovada_em IS NULL OR (SELECT public.fn_pode_ver_reprovadas_ic()));

-- A IC lê as empresas da própria fila (hoje companies só abre para o dono da linha e admin).
DROP POLICY IF EXISTS companies_ic_fila_select ON public.companies;
CREATE POLICY companies_ic_fila_select ON public.companies
  FOR SELECT TO authenticated
  USING (
    (SELECT public.fn_eh_inteligencia_comercial())
    AND EXISTS (SELECT 1 FROM public.validacoes_ic v WHERE v.company_id = companies.id)
  );

-- Cliente fora do rodízio automático por regra do dono: proteção ativa (20 protegidas), empresa
-- reprovada pela IC, ou empresa nova do vendedor que nunca comprou e ainda não foi aprovada pela IC.
CREATE OR REPLACE FUNCTION public.fn_rodizio_cliente_retido(p_customer_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT EXISTS (
      SELECT 1 FROM public.carteira_protecoes p
      WHERE p.customer_id = p_customer_id AND p.encerrada_em IS NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.customers c
      JOIN public.companies co ON co.id = c.company_id
      WHERE c.id = p_customer_id AND co.ic_reprovada_em IS NOT NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.customers c
      WHERE c.id = p_customer_id
        AND c.origem_cadastro = 'CADASTRO_VENDEDOR'
        AND NOT EXISTS (SELECT 1 FROM public.customer_purchases cp WHERE cp.customer_id = c.id)
        AND NOT EXISTS (SELECT 1 FROM public.validacoes_ic v
                        WHERE v.customer_id = c.id AND v.status = 'APROVADA')
    );
$function$;

-- Empresa nova cadastrada por vendedor → entra na carteira dele por 6 meses.
CREATE OR REPLACE FUNCTION public.trg_fn_empresa_nova_vendedor()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_vendedor_nome text;
  v_meses int;
  v_customer_id uuid;
BEGIN
  IF v_uid IS NULL OR NEW.deleted_at IS NOT NULL THEN
    RETURN NEW;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.user_roles ur
                 WHERE ur.user_id = v_uid AND ur.role::text = 'salesperson') THEN
    RETURN NEW;
  END IF;

  SELECT p.bitrix_user_id INTO v_vendedor FROM public.profiles p WHERE p.id = v_uid;
  IF v_vendedor IS NULL THEN
    INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)
    VALUES ('empresa_nova_vendedor', 'internal', 'error',
      jsonb_build_object('company_id', NEW.id, 'auth_uid', v_uid),
      'VENDEDOR_SEM_VINCULO: profiles.bitrix_user_id vazio; a empresa não entrou na carteira');
    RETURN NEW;
  END IF;

  IF EXISTS (SELECT 1 FROM public.customers WHERE company_id = NEW.id) THEN
    RETURN NEW;
  END IF;

  SELECT COALESCE(NULLIF(valor, '')::int, 6) INTO v_meses
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MESES_EMPRESA_NOVA';
  v_meses := COALESCE(v_meses, 6);

  SELECT name INTO v_vendedor_nome FROM public.users WHERE id = v_vendedor;

  INSERT INTO public.customers
    (company_id, vendedor_id, vendedor_nome, data_entrada_carteira,
     origem_cadastro, cadastrado_por_id, cadastro_vendedor_em)
  VALUES
    (NEW.id, v_vendedor, v_vendedor_nome, CURRENT_DATE,
     'CADASTRO_VENDEDOR', v_vendedor, CURRENT_DATE)
  RETURNING id INTO v_customer_id;

  INSERT INTO public.customer_rotation_state (customer_id, segmento, proxima_rotacao_closer, updated_at)
  VALUES (v_customer_id, 'NAO_ATIVADO', (CURRENT_DATE + make_interval(months => v_meses))::date, now())
  ON CONFLICT (customer_id) DO UPDATE
    SET proxima_rotacao_closer = EXCLUDED.proxima_rotacao_closer, updated_at = now();

  INSERT INTO public.customer_ownership_history
    (customer_id, company_id, vendedor_id, vendedor_nome, data_inicio, motivo_entrada)
  VALUES (v_customer_id, NEW.id, v_vendedor, v_vendedor_nome, CURRENT_DATE, 'CADASTRO_VENDEDOR');

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (v_customer_id, NEW.id, 'CADASTRO_VENDEDOR', CURRENT_DATE, v_vendedor,
    jsonb_build_object('fica_com_vendedor_ate', (CURRENT_DATE + make_interval(months => v_meses))::date));

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.trg_fn_empresa_nova_vendedor() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_companies_empresa_nova_vendedor ON public.companies;
CREATE TRIGGER trg_companies_empresa_nova_vendedor
  AFTER INSERT ON public.companies
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_empresa_nova_vendedor();

-- Job diário: abre a validação da IC para quem venceu os 6 meses sem compra e registra prazos vencidos.
-- Só service role/cron.
CREATE OR REPLACE FUNCTION public.carteira_enviar_validacao_ic()
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_meses int;
  v_prazo_dias int;
  v_abertas int;
  v_atrasadas int;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role' USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MESES_EMPRESA_NOVA'), '')::int, 6),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRAZO_VALIDACAO_IC_DIAS'), '')::int, 7)
    INTO v_meses, v_prazo_dias
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_MESES_EMPRESA_NOVA', 'RODIZIO_PRAZO_VALIDACAO_IC_DIAS');

  WITH novas AS (
    INSERT INTO public.validacoes_ic (customer_id, company_id, vendedor_id, prazo)
    SELECT c.id, c.company_id, c.vendedor_id, CURRENT_DATE + v_prazo_dias
    FROM public.customers c
    JOIN public.companies co ON co.id = c.company_id
    WHERE c.origem_cadastro = 'CADASTRO_VENDEDOR'
      AND c.deleted_at IS NULL AND co.deleted_at IS NULL
      AND co.ic_reprovada_em IS NULL
      AND (c.cadastro_vendedor_em + make_interval(months => v_meses))::date <= CURRENT_DATE
      AND NOT EXISTS (SELECT 1 FROM public.customer_purchases cp WHERE cp.customer_id = c.id)
      AND NOT EXISTS (SELECT 1 FROM public.validacoes_ic v
                      WHERE v.customer_id = c.id AND v.status <> 'CANCELADA')
    RETURNING id, customer_id, company_id, vendedor_id, prazo
  )
  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  SELECT n.customer_id, n.company_id, 'IC_VALIDACAO_ABERTA', CURRENT_DATE, n.vendedor_id,
         jsonb_build_object('validacao_id', n.id, 'prazo', n.prazo)
  FROM novas n;
  GET DIAGNOSTICS v_abertas = ROW_COUNT;

  -- prazo vencido sem decisão: a empresa continua com o vendedor; só registra o atraso
  WITH atrasadas AS (
    UPDATE public.validacoes_ic v
    SET atraso_registrado_em = now()
    WHERE v.status = 'PENDENTE' AND v.prazo < CURRENT_DATE AND v.atraso_registrado_em IS NULL
    RETURNING v.id, v.customer_id, v.company_id, v.vendedor_id, v.prazo
  )
  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  SELECT a.customer_id, a.company_id, 'IC_VALIDACAO_ATRASADA', CURRENT_DATE, a.vendedor_id,
         jsonb_build_object('validacao_id', a.id, 'prazo', a.prazo)
  FROM atrasadas a;
  GET DIAGNOSTICS v_atrasadas = ROW_COUNT;

  RETURN jsonb_build_object('status', 'success', 'validacoes_abertas', v_abertas, 'atrasos_registrados', v_atrasadas);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_enviar_validacao_ic() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.carteira_enviar_validacao_ic() TO service_role;

CREATE OR REPLACE FUNCTION public.ic_aprovar(p_validacao_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_val RECORD;
BEGIN
  IF v_uid IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = v_uid AND ur.role::text IN ('inteligencia_comercial', 'admin')
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só a Inteligência Comercial (ou admin) valida empresa nova');
  END IF;

  SELECT * INTO v_val FROM public.validacoes_ic WHERE id = p_validacao_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_NAO_ENCONTRADA');
  END IF;
  IF v_val.status <> 'PENDENTE' THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_JA_DECIDIDA', 'status_atual', v_val.status);
  END IF;

  UPDATE public.validacoes_ic
  SET status = 'APROVADA', decidido_por = v_uid, decidido_em = now()
  WHERE id = p_validacao_id;

  -- entra no rodízio normal (a trava de compras/RODIZIO_LIBERADO continua valendo)
  INSERT INTO public.customer_rotation_state (customer_id, proxima_rotacao_closer, updated_at)
  VALUES (v_val.customer_id, CURRENT_DATE, now())
  ON CONFLICT (customer_id) DO UPDATE SET proxima_rotacao_closer = CURRENT_DATE, updated_at = now();

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (v_val.customer_id, v_val.company_id, 'IC_APROVADA', CURRENT_DATE, v_val.vendedor_id,
    jsonb_build_object('validacao_id', v_val.id, 'decidido_por', v_uid));

  RETURN jsonb_build_object('status', 'success', 'validacao_id', v_val.id, 'resultado', 'APROVADA');
END;
$function$;

CREATE OR REPLACE FUNCTION public.ic_reprovar(p_validacao_id uuid, p_motivo text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_val RECORD;
  v_motivo text := NULLIF(btrim(COALESCE(p_motivo, '')), '');
BEGIN
  IF v_uid IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = v_uid AND ur.role::text IN ('inteligencia_comercial', 'admin')
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só a Inteligência Comercial (ou admin) valida empresa nova');
  END IF;

  IF v_motivo IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'MOTIVO_OBRIGATORIO');
  END IF;

  SELECT * INTO v_val FROM public.validacoes_ic WHERE id = p_validacao_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_NAO_ENCONTRADA');
  END IF;
  IF v_val.status <> 'PENDENTE' THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_JA_DECIDIDA', 'status_atual', v_val.status);
  END IF;

  UPDATE public.validacoes_ic
  SET status = 'REPROVADA', motivo = v_motivo, decidido_por = v_uid, decidido_em = now()
  WHERE id = p_validacao_id;

  -- empresa marcada: continua no banco, sem acesso de vendedor (policy companies_reprovada_ic_restrita)
  UPDATE public.companies
  SET ic_reprovada_em = now(), ic_reprovada_motivo = v_motivo, ic_reprovada_por = v_uid
  WHERE id = v_val.company_id;

  -- sai da carteira e do rodízio
  UPDATE public.customer_ownership_history
  SET data_fim = CURRENT_DATE, motivo_saida = 'REPROVADA_IC'
  WHERE customer_id = v_val.customer_id AND data_fim IS NULL;

  UPDATE public.customers
  SET vendedor_id = NULL, vendedor_nome = NULL, updated_at = now()
  WHERE id = v_val.customer_id;

  INSERT INTO public.customer_rotation_state (customer_id, segmento, proxima_rotacao_closer, updated_at)
  VALUES (v_val.customer_id, 'FORA_RODIZIO', NULL, now())
  ON CONFLICT (customer_id) DO UPDATE
    SET segmento = 'FORA_RODIZIO', proxima_rotacao_closer = NULL, updated_at = now();

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, motivo, dados_extras)
  VALUES (v_val.customer_id, v_val.company_id, 'IC_REPROVADA', CURRENT_DATE, v_val.vendedor_id, v_motivo,
    jsonb_build_object('validacao_id', v_val.id, 'decidido_por', v_uid));

  RETURN jsonb_build_object('status', 'success', 'validacao_id', v_val.id, 'resultado', 'REPROVADA');
END;
$function$;

REVOKE ALL ON FUNCTION public.ic_aprovar(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.ic_reprovar(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ic_aprovar(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.ic_reprovar(uuid, text) TO authenticated, service_role;

-- Compra durante a validação: vira cliente ativo e fica com o vendedor; a validação pendente é cancelada.
CREATE OR REPLACE FUNCTION public.trg_fn_validacao_ic_compra()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  UPDATE public.validacoes_ic
  SET status = 'CANCELADA', motivo = 'COMPROU', decidido_em = now()
  WHERE customer_id = NEW.customer_id AND status = 'PENDENTE';
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.trg_fn_validacao_ic_compra() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_customer_purchases_cancela_validacao_ic ON public.customer_purchases;
CREATE TRIGGER trg_customer_purchases_cancela_validacao_ic
  AFTER INSERT ON public.customer_purchases
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_validacao_ic_compra();

DO $migration$
BEGIN
  IF to_regnamespace('cron') IS NOT NULL THEN
    PERFORM cron.schedule('singu-carteira-validacao-ic', '30 7 * * *',
      $$SELECT public.carteira_enviar_validacao_ic()$$);
  END IF;
END;
$migration$;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- SELECT cron.unschedule('singu-carteira-validacao-ic');
-- DROP TRIGGER IF EXISTS trg_customer_purchases_cancela_validacao_ic ON public.customer_purchases;
-- DROP FUNCTION IF EXISTS public.trg_fn_validacao_ic_compra();
-- DROP FUNCTION IF EXISTS public.ic_reprovar(uuid, text);
-- DROP FUNCTION IF EXISTS public.ic_aprovar(uuid);
-- DROP FUNCTION IF EXISTS public.carteira_enviar_validacao_ic();
-- DROP TRIGGER IF EXISTS trg_companies_empresa_nova_vendedor ON public.companies;
-- DROP FUNCTION IF EXISTS public.trg_fn_empresa_nova_vendedor();
-- -- recriar fn_rodizio_cliente_retido com o corpo de 20261206210300 (só proteção ativa);
-- DROP POLICY IF EXISTS companies_ic_fila_select ON public.companies;
-- DROP POLICY IF EXISTS companies_reprovada_ic_restrita ON public.companies;
-- DROP TABLE IF EXISTS public.validacoes_ic;
-- DROP FUNCTION IF EXISTS public.fn_eh_inteligencia_comercial();
-- DROP FUNCTION IF EXISTS public.fn_pode_ver_reprovadas_ic();
-- DROP INDEX IF EXISTS public.idx_customers_origem_cadastro;
-- ALTER TABLE public.companies DROP COLUMN IF EXISTS ic_reprovada_por,
--   DROP COLUMN IF EXISTS ic_reprovada_motivo, DROP COLUMN IF EXISTS ic_reprovada_em;
-- ALTER TABLE public.customers DROP COLUMN IF EXISTS cadastro_vendedor_em,
--   DROP COLUMN IF EXISTS cadastrado_por_id, DROP COLUMN IF EXISTS origem_cadastro;
-- DELETE FROM public.config_regras_negocio
--   WHERE chave IN ('RODIZIO_MESES_EMPRESA_NOVA', 'RODIZIO_PRAZO_VALIDACAO_IC_DIAS');
-- COMMIT;
