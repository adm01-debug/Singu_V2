-- Selos da carteira, lista "Minha carteira", lista de proteções do gestor e fila da Inteligência
-- Comercial (dono, 06/12/2026; regras.md, seções 4, 6 e 6.1).
--
-- customers, companies e users só abrem para admin (RLS); o vendedor não lê a própria carteira direto.
-- Por isso as telas usam RPCs SECURITY DEFINER que devolvem só o que cada perfil pode ver:
--   * vendedor → só clientes com customers.vendedor_id = fn_usuario_app_id();
--   * gestor (manager) e admin → todos;
--   * fila da IC → IC, gestor e admin (fn_pode_ver_reprovadas_ic()).
--
-- Situação do cliente (nomes novos; "inativo" aposentado):
--   ATIVO (comprou há menos de RODIZIO_DIAS_PROTECAO_POS_PEDIDO = 180 dias), EX_CLIENTE (comprou, parou),
--   PROSPECT (nunca comprou) e SEM_DADOS_COMPRA: enquanto customer_purchases estiver vazia (06/12/2026)
--   não dá para separar ativo de prospect, e o selo diz "sem dados de compra" em vez de um número errado.
-- Saída da carteira: até customer_rotation_state.proxima_rotacao_closer; protegida não conta; empresa nova
--   do vendedor ainda não aprovada pela IC conta até a validação (saida_tipo VALIDACAO_IC); a trava do
--   rodízio (fn_rodizio_trava_motivo) vai junto para a tela dizer "rodízio suspenso".
-- Marca IPC: ainda não existe campo; não é inventada.

-- Situação de uma lista de clientes. Interna: só as RPCs abaixo (DEFINER) chamam.
CREATE OR REPLACE FUNCTION public.fn_carteira_situacao(p_customer_ids uuid[])
RETURNS TABLE (
  customer_id uuid,
  company_id uuid,
  vendedor_id integer,
  situacao text,
  ultima_compra date,
  dias_sem_compra integer,
  na_carteira_desde date,
  dias_na_carteira integer,
  protegida boolean,
  protecao_expira_em date,
  saida_em date,
  dias_para_sair integer,
  saida_tipo text,
  rodizio_trava text
)
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_tem_compras boolean := EXISTS (SELECT 1 FROM public.customer_purchases);
  v_trava text := public.fn_rodizio_trava_motivo(true);
  v_dias_ativo int;
  v_meses_nova int;
BEGIN
  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO'), '')::int, 180),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MESES_EMPRESA_NOVA'), '')::int, 6)
    INTO v_dias_ativo, v_meses_nova
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_DIAS_PROTECAO_POS_PEDIDO', 'RODIZIO_MESES_EMPRESA_NOVA');
  v_dias_ativo := COALESCE(v_dias_ativo, 180);
  v_meses_nova := COALESCE(v_meses_nova, 6);

  RETURN QUERY
  WITH base AS (
    SELECT c.id, c.company_id, c.vendedor_id, c.origem_cadastro, c.cadastro_vendedor_em, c.data_entrada_carteira,
           (SELECT max(cp.data_pedido) FROM public.customer_purchases cp WHERE cp.customer_id = c.id) AS ultima,
           (SELECT max(h.data_inicio) FROM public.customer_ownership_history h
             WHERE h.customer_id = c.id AND h.data_fim IS NULL AND h.vendedor_id = c.vendedor_id) AS posse_desde,
           p.expira_em AS prot_expira,
           s.proxima_rotacao_closer, s.segmento,
           co.ic_reprovada_em,
           EXISTS (SELECT 1 FROM public.validacoes_ic v WHERE v.customer_id = c.id AND v.status = 'APROVADA') AS ic_aprovada
    FROM public.customers c
    LEFT JOIN public.carteira_protecoes p ON p.customer_id = c.id AND p.encerrada_em IS NULL
    LEFT JOIN public.customer_rotation_state s ON s.customer_id = c.id
    LEFT JOIN public.companies co ON co.id = c.company_id
    WHERE c.id = ANY (p_customer_ids) AND c.deleted_at IS NULL
  ), sit AS (
    SELECT b.*,
      CASE
        WHEN NOT v_tem_compras THEN 'SEM_DADOS_COMPRA'
        WHEN b.ultima IS NULL THEN 'PROSPECT'
        WHEN CURRENT_DATE - b.ultima < v_dias_ativo THEN 'ATIVO'
        ELSE 'EX_CLIENTE'
      END AS sit,
      COALESCE(b.posse_desde, b.data_entrada_carteira) AS desde
    FROM base b
  ), saida AS (
    SELECT x.*,
      CASE
        WHEN x.vendedor_id IS NULL OR x.prot_expira IS NOT NULL OR x.ic_reprovada_em IS NOT NULL
          OR x.sit = 'ATIVO' THEN NULL
        WHEN x.origem_cadastro = 'CADASTRO_VENDEDOR' AND x.ultima IS NULL AND NOT x.ic_aprovada
          THEN 'VALIDACAO_IC'
        WHEN x.proxima_rotacao_closer IS NOT NULL
          AND COALESCE(x.segmento, 'NAO_ATIVADO') IN ('NAO_ATIVADO', 'INATIVO') THEN 'RODIZIO'
        ELSE NULL
      END AS tipo_saida
    FROM sit x
  )
  SELECT z.id, z.company_id, z.vendedor_id, z.sit, z.ultima,
         CASE WHEN z.ultima IS NULL THEN NULL ELSE CURRENT_DATE - z.ultima END,
         z.desde,
         CASE WHEN z.desde IS NULL THEN NULL ELSE CURRENT_DATE - z.desde END,
         z.prot_expira IS NOT NULL, z.prot_expira,
         CASE z.tipo_saida
           WHEN 'VALIDACAO_IC' THEN (z.cadastro_vendedor_em + make_interval(months => v_meses_nova))::date
           WHEN 'RODIZIO' THEN z.proxima_rotacao_closer
         END,
         CASE z.tipo_saida
           WHEN 'VALIDACAO_IC' THEN (z.cadastro_vendedor_em + make_interval(months => v_meses_nova))::date - CURRENT_DATE
           WHEN 'RODIZIO' THEN z.proxima_rotacao_closer - CURRENT_DATE
         END,
         z.tipo_saida,
         CASE WHEN z.tipo_saida = 'RODIZIO' THEN v_trava END
  FROM saida z;
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_carteira_situacao(uuid[]) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_carteira_situacao(uuid[]) TO service_role;

-- admin ou gestor (manager) — o papel como texto, igual às RPCs da PR #557.
CREATE OR REPLACE FUNCTION public.fn_eh_gestor_ou_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT auth.uid() IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = auth.uid() AND ur.role::text IN ('admin', 'manager')
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_eh_gestor_ou_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_eh_gestor_ou_admin() TO authenticated, service_role;

-- Selos de uma lista de empresas (ficha, listas, contatos da empresa). Vendedor: só as da carteira dele;
-- gestor/admin: todas. Empresa fora do alcance não aparece no resultado.
CREATE OR REPLACE FUNCTION public.carteira_selos(p_company_ids uuid[])
RETURNS TABLE (
  company_id uuid,
  customer_id uuid,
  eh_sua boolean,
  situacao text,
  dias_sem_compra integer,
  dias_na_carteira integer,
  protegida boolean,
  protecao_expira_em date,
  saida_em date,
  dias_para_sair integer,
  saida_tipo text,
  rodizio_trava text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_vendedor integer;
  v_gestor boolean;
  v_ids uuid[];
BEGIN
  IF auth.uid() IS NULL OR p_company_ids IS NULL OR cardinality(p_company_ids) = 0 THEN
    RETURN;
  END IF;
  v_vendedor := public.fn_usuario_app_id();
  v_gestor := public.fn_eh_gestor_ou_admin();
  IF v_vendedor IS NULL AND NOT v_gestor THEN
    RETURN;
  END IF;

  SELECT array_agg(c.id) INTO v_ids
  FROM public.customers c
  WHERE c.company_id = ANY (p_company_ids[1:200]) AND c.deleted_at IS NULL
    AND (v_gestor OR c.vendedor_id = v_vendedor);

  IF v_ids IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT s.company_id, s.customer_id, (v_vendedor IS NOT NULL AND s.vendedor_id = v_vendedor),
         s.situacao, s.dias_sem_compra, s.dias_na_carteira, s.protegida, s.protecao_expira_em,
         s.saida_em, s.dias_para_sair, s.saida_tipo, s.rodizio_trava
  FROM public.fn_carteira_situacao(v_ids) s;
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_selos(uuid[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_selos(uuid[]) TO authenticated, service_role;

-- "Minha carteira": clientes do vendedor logado, com selo e proteção. Filtro: NULL (todos),
-- 'PROTEGIDAS' ou 'SAINDO' (saem em até 90 dias). Paginação por p_limit/p_offset; total em total_count.
CREATE OR REPLACE FUNCTION public.carteira_minha_listar(
  p_busca text DEFAULT NULL, p_filtro text DEFAULT NULL, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0
)
RETURNS TABLE (
  customer_id uuid,
  company_id uuid,
  nome text,
  situacao text,
  dias_sem_compra integer,
  dias_na_carteira integer,
  protegida boolean,
  protecao_expira_em date,
  saida_em date,
  dias_para_sair integer,
  saida_tipo text,
  rodizio_trava text,
  total_count bigint
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_ids uuid[];
  v_busca text := NULLIF(btrim(COALESCE(p_busca, '')), '');
BEGIN
  IF auth.uid() IS NULL OR v_vendedor IS NULL THEN
    RETURN;
  END IF;

  SELECT array_agg(c.id) INTO v_ids
  FROM public.customers c
  JOIN public.companies co ON co.id = c.company_id
  WHERE c.vendedor_id = v_vendedor AND c.deleted_at IS NULL AND co.deleted_at IS NULL
    AND (v_busca IS NULL OR co.name ILIKE '%' || v_busca || '%' OR co.cnpj LIKE '%' || v_busca || '%');

  IF v_ids IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT s.customer_id, s.company_id, co.name, s.situacao, s.dias_sem_compra, s.dias_na_carteira,
         s.protegida, s.protecao_expira_em, s.saida_em, s.dias_para_sair, s.saida_tipo, s.rodizio_trava,
         count(*) OVER ()
  FROM public.fn_carteira_situacao(v_ids) s
  JOIN public.companies co ON co.id = s.company_id
  WHERE p_filtro IS NULL
     OR (p_filtro = 'PROTEGIDAS' AND s.protegida)
     OR (p_filtro = 'SAINDO' AND s.dias_para_sair IS NOT NULL AND s.dias_para_sair <= 90)
  ORDER BY s.protegida DESC, s.dias_para_sair ASC NULLS LAST, co.name
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 200) OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_minha_listar(text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_minha_listar(text, text, integer, integer) TO authenticated, service_role;

-- Vagas de proteção do vendedor logado (x/20).
CREATE OR REPLACE FUNCTION public.carteira_minhas_vagas()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_max int;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;
  SELECT COALESCE(NULLIF(valor, '')::int, 20) INTO v_max
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR';
  RETURN jsonb_build_object('status', 'success',
    'vendedor_vinculado', v_vendedor IS NOT NULL,
    'usadas', (SELECT count(*) FROM public.carteira_protecoes
               WHERE vendedor_id = v_vendedor AND encerrada_em IS NULL),
    'max', COALESCE(v_max, 20));
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_minhas_vagas() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_minhas_vagas() TO authenticated, service_role;

-- Gestor/admin: todas as listas de proteção, com a data de vencimento (regras.md, seção 6).
CREATE OR REPLACE FUNCTION public.carteira_protecoes_listar(p_incluir_encerradas boolean DEFAULT false)
RETURNS TABLE (
  protecao_id uuid,
  customer_id uuid,
  company_id uuid,
  empresa text,
  vendedor_id integer,
  vendedor_nome text,
  protegida_em date,
  expira_em date,
  encerrada_em timestamptz,
  motivo_fim text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  IF NOT public.fn_eh_gestor_ou_admin() THEN
    RETURN;
  END IF;
  RETURN QUERY
  SELECT p.id, p.customer_id, p.company_id, co.name, p.vendedor_id, u.name, p.protegida_em, p.expira_em,
         p.encerrada_em, p.motivo_fim
  FROM public.carteira_protecoes p
  LEFT JOIN public.companies co ON co.id = p.company_id
  LEFT JOIN public.users u ON u.id = p.vendedor_id
  WHERE p.encerrada_em IS NULL
     OR (p_incluir_encerradas AND p.encerrada_em > now() - interval '90 days')
  ORDER BY (p.encerrada_em IS NULL) DESC, u.name, p.expira_em
  LIMIT 2000;
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_protecoes_listar(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_protecoes_listar(boolean) TO authenticated, service_role;

-- Fila da Inteligência Comercial (IC, gestor e admin). Decidir continua só por ic_aprovar/ic_reprovar.
CREATE OR REPLACE FUNCTION public.ic_fila_listar(p_incluir_decididas boolean DEFAULT false)
RETURNS TABLE (
  validacao_id uuid,
  customer_id uuid,
  company_id uuid,
  empresa text,
  cnpj text,
  vendedor_nome text,
  entrou_em timestamptz,
  prazo date,
  dias_para_prazo integer,
  atrasada boolean,
  status text,
  motivo text,
  decidido_em timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  IF NOT public.fn_pode_ver_reprovadas_ic() THEN
    RETURN;
  END IF;
  RETURN QUERY
  SELECT v.id, v.customer_id, v.company_id, co.name, co.cnpj, u.name, v.entrou_em, v.prazo,
         v.prazo - CURRENT_DATE, (v.status = 'PENDENTE' AND v.prazo < CURRENT_DATE),
         v.status, v.motivo, v.decidido_em
  FROM public.validacoes_ic v
  LEFT JOIN public.companies co ON co.id = v.company_id
  LEFT JOIN public.users u ON u.id = v.vendedor_id
  WHERE v.status = 'PENDENTE'
     OR (p_incluir_decididas AND v.decidido_em > now() - interval '90 days')
  ORDER BY (v.status = 'PENDENTE') DESC, v.prazo ASC, v.entrou_em ASC
  LIMIT 1000;
END;
$function$;

REVOKE ALL ON FUNCTION public.ic_fila_listar(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ic_fila_listar(boolean) TO authenticated, service_role;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- DROP FUNCTION IF EXISTS public.ic_fila_listar(boolean);
-- DROP FUNCTION IF EXISTS public.carteira_protecoes_listar(boolean);
-- DROP FUNCTION IF EXISTS public.carteira_minhas_vagas();
-- DROP FUNCTION IF EXISTS public.carteira_minha_listar(text, text, integer, integer);
-- DROP FUNCTION IF EXISTS public.carteira_selos(uuid[]);
-- DROP FUNCTION IF EXISTS public.fn_eh_gestor_ou_admin();
-- DROP FUNCTION IF EXISTS public.fn_carteira_situacao(uuid[]);
-- COMMIT;
