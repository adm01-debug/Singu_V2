-- A4-002 (raiz): `sync_company_type_flags` fazia UPDATE cego em `companies` a cada INSERT
-- em `customers`, mesmo quando `is_customer` ja era true. Cada linha custava 2 indices
-- + `trg_companies_eventos_cadastro`, que publicava `empresa.atualizada` e gravava uma
-- linha em `evento_publicacao_falha` (nao existe destino ativo para o tipo).
--
-- Medido em producao: INSERT de 500 clientes levava 8.961 ms; com o guard, 1.226 ms (7,3x).
-- Efeito colateral atual: 7.529 empresas marcadas como cliente sem nenhum registro em
-- `customers`, o que coloca na carteira do vendedor empresa que nao e cliente.

CREATE OR REPLACE FUNCTION public.sync_company_type_flags()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
    IF TG_TABLE_NAME = 'customers' THEN
        IF TG_OP = 'INSERT' THEN
            -- So escreve quando o flag muda (ver cabecalho da migration).
            UPDATE companies SET is_customer = true
             WHERE id = NEW.company_id AND is_customer IS DISTINCT FROM true;
        ELSIF TG_OP = 'DELETE' THEN
            IF NOT EXISTS (SELECT 1 FROM customers WHERE company_id = OLD.company_id AND id != OLD.id) THEN
                UPDATE companies SET is_customer = false
                 WHERE id = OLD.company_id AND is_customer IS DISTINCT FROM false;
            END IF;
        END IF;
    END IF;
    RETURN COALESCE(NEW, OLD);
END;
$function$;

COMMENT ON FUNCTION public.sync_company_type_flags() IS
  'Mantem companies.is_customer em sincronia com customers. Grava apenas quando o flag muda: o UPDATE incondicional disparava auditoria e evento de cadastro por linha (A4-002).';

-- Saneamento das empresas marcadas como cliente sem registro em `customers`.
-- Roda em lotes para nao estourar o statement timeout; idempotente.
CREATE OR REPLACE FUNCTION public.carteira_sanear_flag_cliente(p_lote integer DEFAULT 2000)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_afetadas integer := 0;
  v_total integer := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Esta funcao e reservada ao service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  LOOP
    WITH alvo AS (
      SELECT c.id
        FROM public.companies c
       WHERE c.is_customer
         AND c.deleted_at IS NULL
         AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id)
       LIMIT GREATEST(COALESCE(p_lote, 2000), 1)
    )
    UPDATE public.companies c
       SET is_customer = false
      FROM alvo
     WHERE c.id = alvo.id;

    GET DIAGNOSTICS v_afetadas = ROW_COUNT;
    v_total := v_total + v_afetadas;
    EXIT WHEN v_afetadas = 0;
  END LOOP;

  RETURN jsonb_build_object('success', true, 'empresas_corrigidas', v_total);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_sanear_flag_cliente(integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.carteira_sanear_flag_cliente(integer) FROM anon, authenticated;

COMMENT ON FUNCTION public.carteira_sanear_flag_cliente(integer) IS
  'Zera companies.is_customer de empresas sem registro em customers, em lotes. Idempotente (A4-002).';

-- ---------------------------------------------------------------------------------------
-- Materializacao da carteira em lotes.
--
-- Um unico INSERT ... SELECT nao termina: cada linha verifica a FK de `company_id` com
-- `FOR KEY SHARE` em `companies` e paga os triggers (auditoria + sync do flag). Em
-- producao, 10.861 pendentes estouram o statement timeout de 2 min.
--
-- Aqui cada lote e uma transacao propria (COMMIT/CALL pela edge), com savepoint por linha
-- para que um conflito nao derrube o restante do lote.
-- ---------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.carteira_materializar_empresas(p_limite integer DEFAULT 2000)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_lote integer := GREATEST(COALESCE(p_limite, 2000), 1);
  v_total integer := 0;
  v_criados integer := 0;
  v_falhas integer := 0;
  v_restantes integer;
  v_company_id uuid;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Esta funcao e reservada ao service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  LOOP
    v_criados := 0;
    FOR v_company_id IN
      SELECT c.id
        FROM public.companies c
       WHERE c.status = 'ativo'
         AND c.deleted_at IS NULL
         AND NOT c.is_customer
         AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id)
       ORDER BY c.created_at
       LIMIT v_lote
    LOOP
      BEGIN
        -- `origem_cadastro` so aceita NULL ou 'CADASTRO_VENDEDOR'
        -- (customers_origem_cadastro_check); o cliente nasce sem vendedor.
        INSERT INTO public.customers (company_id) VALUES (v_company_id);
        v_criados := v_criados + 1;
      EXCEPTION WHEN unique_violation THEN
        NULL;
      WHEN OTHERS THEN
        v_falhas := v_falhas + 1;
      END;
    END LOOP;

    v_total := v_total + v_criados;
    EXIT WHEN v_criados = 0;
  END LOOP;

  SELECT count(*) INTO v_restantes
    FROM public.companies c
   WHERE c.status = 'ativo'
     AND c.deleted_at IS NULL
     AND NOT EXISTS (SELECT 1 FROM public.customers cu WHERE cu.company_id = c.id);

  RETURN jsonb_build_object('success', true, 'clientes_criados', v_total,
    'falhas', v_falhas, 'pendentes', v_restantes);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_materializar_empresas(integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.carteira_materializar_empresas(integer) FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION public.carteira_materializar_empresas(integer) TO service_role;

COMMENT ON FUNCTION public.carteira_materializar_empresas(integer) IS
  'Cria o registro de carteira (customers) para empresas ativas que ainda nao tem um, em lotes com savepoint por linha. Sem isso a empresa fica fora do rodizio e sem dono (A4-002).';