-- Corrige as 5 funcoes de carteira que leem co.name em companies (42703 em producao)
--
-- CAUSA
--   As migrations deste bloco (20261206220000_carteira_pesquisa_existencia,
--   20261206220100_carteira_situacao_selos_e_listas e
--   20261206220200_carteira_alertas_saida_e_primeiro_contato) escreveram co.name para o
--   nome da empresa. public.companies nao tem coluna name nem nome: o nome vive em
--   nome_fantasia e em nome_crm (retorno do Bitrix). Em producao as 5 funcoes de leitura
--   da carteira passaram a falhar em runtime com 42703 "column co.name does not exist":
--   carteira_minha_listar, carteira_pesquisar_existencia, carteira_protecoes_listar,
--   carteira_alertas_listar e ic_fila_listar. Confirmado com plpgsql_check em 2026-12-07.
--
-- CORRECAO
--   Recriar as 5 funcoes exatamente como estao no banco, trocando co.name pela expressao
--   canonica de nome da empresa, coalesce(co.nome_fantasia, co.nome_crm). Nenhuma outra
--   mudanca: mesma assinatura, mesma volatilidade, mesmo SECURITY e mesmo search_path.
--   Os corpos foram extraidos de producao com pg_get_functiondef() em 2026-12-07.
--
-- IDEMPOTENCIA
--   Todas as instrucoes sao CREATE OR REPLACE de funcao: reaplicar nao tem efeito
--   colateral. Nao ha DDL de tabela nem DML.
--
-- ROLLBACK
--   Nao altera dados. Para voltar, reaplicar as definicoes anteriores (as migrations do
--   bloco de carteira) com CREATE OR REPLACE.


CREATE OR REPLACE FUNCTION public.carteira_alertas_listar()
 RETURNS TABLE(tipo text, customer_id uuid, company_id uuid, empresa text, vendedor_id integer, vendedor_nome text, dias integer, marco integer, data_referencia date, rodizio_trava text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_gestor boolean := public.fn_eh_gestor_ou_admin();
  v_ids uuid[];
  v_aviso_dias int;
  v_desde date;
  v_trava text := public.fn_rodizio_trava_motivo(true);
BEGIN
  IF auth.uid() IS NULL OR (v_vendedor IS NULL AND NOT v_gestor) THEN
    RETURN;
  END IF;

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS'), '')::int, 7),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE'), '')::date, CURRENT_DATE)
    INTO v_aviso_dias, v_desde
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS', 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE');
  v_aviso_dias := COALESCE(v_aviso_dias, 7);
  v_desde := COALESCE(v_desde, CURRENT_DATE);

  SELECT array_agg(s.customer_id) INTO v_ids
  FROM public.customer_rotation_state s
  JOIN public.customers c ON c.id = s.customer_id
  WHERE c.vendedor_id IS NOT NULL AND c.deleted_at IS NULL
    AND (v_gestor OR c.vendedor_id = v_vendedor)
    AND s.proxima_rotacao_closer <= CURRENT_DATE + 90;

  RETURN QUERY
  (SELECT 'SAIDA'::text, x.customer_id, x.company_id, coalesce(co.nome_fantasia, co.nome_crm), x.vendedor_id, u.name, x.dias_para_sair,
          CASE WHEN x.dias_para_sair <= 15 THEN 15 WHEN x.dias_para_sair <= 30 THEN 30
               WHEN x.dias_para_sair <= 60 THEN 60 ELSE 90 END,
          x.saida_em, x.rodizio_trava
   FROM public.fn_carteira_situacao(COALESCE(v_ids, '{}'::uuid[])) x
   LEFT JOIN public.companies co ON co.id = x.company_id
   LEFT JOIN public.users u ON u.id = x.vendedor_id
   WHERE x.saida_tipo = 'RODIZIO' AND x.dias_para_sair <= 90
   ORDER BY x.dias_para_sair, coalesce(co.nome_fantasia, co.nome_crm)
   LIMIT 500)
  UNION ALL
  (SELECT 'PRIMEIRO_CONTATO'::text, c.id, c.company_id, coalesce(co.nome_fantasia, co.nome_crm), c.vendedor_id, u.name,
          CURRENT_DATE - h.data_inicio, v_aviso_dias, h.data_inicio, v_trava
   FROM public.customer_ownership_history h
   JOIN public.customers c ON c.id = h.customer_id AND c.vendedor_id = h.vendedor_id
   LEFT JOIN public.companies co ON co.id = c.company_id
   LEFT JOIN public.users u ON u.id = c.vendedor_id
   WHERE h.data_fim IS NULL AND c.deleted_at IS NULL
     AND (v_gestor OR c.vendedor_id = v_vendedor)
     AND (h.motivo_entrada = 'RODIZIO' OR h.execucao_id IS NOT NULL)
     AND h.data_inicio >= v_desde
     AND CURRENT_DATE - h.data_inicio >= v_aviso_dias
     AND NOT public.fn_carteira_teve_contato(c.company_id, c.vendedor_id, h.data_inicio)
   ORDER BY h.data_inicio
   LIMIT 500);
END;
$function$;

CREATE OR REPLACE FUNCTION public.carteira_minha_listar(p_busca text DEFAULT NULL::text, p_filtro text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS TABLE(customer_id uuid, company_id uuid, nome text, situacao text, dias_sem_compra integer, dias_na_carteira integer, protegida boolean, protecao_expira_em date, saida_em date, dias_para_sair integer, saida_tipo text, rodizio_trava text, total_count bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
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
    AND (v_busca IS NULL OR coalesce(co.nome_fantasia, co.nome_crm) ILIKE '%' || v_busca || '%' OR co.cnpj LIKE '%' || v_busca || '%');

  IF v_ids IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT s.customer_id, s.company_id, coalesce(co.nome_fantasia, co.nome_crm), s.situacao, s.dias_sem_compra, s.dias_na_carteira,
         s.protegida, s.protecao_expira_em, s.saida_em, s.dias_para_sair, s.saida_tipo, s.rodizio_trava,
         count(*) OVER ()
  FROM public.fn_carteira_situacao(v_ids) s
  JOIN public.companies co ON co.id = s.company_id
  WHERE p_filtro IS NULL
     OR (p_filtro = 'PROTEGIDAS' AND s.protegida)
     OR (p_filtro = 'SAINDO' AND s.dias_para_sair IS NOT NULL AND s.dias_para_sair <= 90)
  ORDER BY s.protegida DESC, s.dias_para_sair ASC NULLS LAST, coalesce(co.nome_fantasia, co.nome_crm)
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 200) OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;

CREATE OR REPLACE FUNCTION public.carteira_pesquisar_existencia(p_termo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_termo text := btrim(COALESCE(p_termo, ''));
  v_digitos text;
  v_tipo text;
  v_padrao text;
  v_recentes int;
  v_resultados jsonb := '[]'::jsonb;
  v_vereditos text[] := '{}';
  v_linha RECORD;
  v_veredito text;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;

  v_digitos := regexp_replace(v_termo, '\D', '', 'g');
  IF v_termo <> '' AND v_termo !~ '[[:alpha:]]' AND length(v_digitos) >= 8 THEN
    -- parece CNPJ (só dígitos e pontuação): precisa ter os 14 dígitos
    IF length(v_digitos) <> 14 THEN
      RETURN jsonb_build_object('status', 'error', 'code', 'CNPJ_INVALIDO',
        'message', 'O CNPJ precisa ter 14 dígitos');
    END IF;
    v_tipo := 'CNPJ';
  ELSE
    IF char_length(v_termo) < 4 THEN
      RETURN jsonb_build_object('status', 'error', 'code', 'TERMO_CURTO',
        'message', 'Digite pelo menos 4 letras do nome ou o CNPJ completo');
    END IF;
    v_termo := left(v_termo, 120);
    v_tipo := 'NOME';
  END IF;

  -- limite simples por usuário (serializa as consultas do mesmo usuário para a contagem valer)
  PERFORM pg_advisory_xact_lock(hashtext('carteira_pesquisa:' || v_uid::text));
  SELECT count(*) INTO v_recentes FROM public.carteira_pesquisas_existencia
  WHERE user_id = v_uid AND created_at > now() - interval '10 minutes';
  IF v_recentes >= 30 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'LIMITE_CONSULTAS',
      'message', 'Limite de 30 consultas a cada 10 minutos. Tente de novo em alguns minutos');
  END IF;

  v_vendedor := public.fn_usuario_app_id();

  IF v_tipo = 'NOME' THEN
    v_padrao := '%' || replace(replace(replace(v_termo, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  END IF;

  FOR v_linha IN
    SELECT co.id, coalesce(co.nome_fantasia, co.nome_crm) AS name, co.ic_reprovada_em, cu.vendedor_id, (cu.id IS NOT NULL) AS tem_carteira
    FROM public.companies co
    LEFT JOIN public.customers cu ON cu.company_id = co.id AND cu.deleted_at IS NULL
    WHERE co.deleted_at IS NULL
      AND (
        (v_tipo = 'CNPJ' AND co.cnpj IS NOT NULL AND regexp_replace(co.cnpj, '\D', '', 'g') = v_digitos)
        OR (v_tipo = 'NOME' AND (coalesce(co.nome_fantasia, co.nome_crm) ILIKE v_padrao OR co.nome_fantasia ILIKE v_padrao
                                 OR co.razao_social ILIKE v_padrao OR co.nome_crm ILIKE v_padrao))
      )
    ORDER BY (coalesce(co.nome_fantasia, co.nome_crm) ILIKE v_termo) DESC, coalesce(co.nome_fantasia, co.nome_crm)
    LIMIT 5
  LOOP
    v_veredito := CASE
      WHEN v_linha.ic_reprovada_em IS NOT NULL THEN 'FORA_DO_PERFIL'
      WHEN v_linha.vendedor_id IS NOT NULL AND v_linha.vendedor_id = v_vendedor THEN 'SUA'
      WHEN v_linha.vendedor_id IS NOT NULL THEN 'DE_OUTRO_VENDEDOR'
      ELSE 'SEM_RESPONSAVEL'
    END;
    v_vereditos := v_vereditos || v_veredito;
    v_resultados := v_resultados || CASE
      WHEN v_veredito = 'SUA' THEN
        jsonb_build_object('veredito', v_veredito, 'company_id', v_linha.id, 'nome', v_linha.name)
      ELSE jsonb_build_object('veredito', v_veredito)
    END;
  END LOOP;

  IF jsonb_array_length(v_resultados) = 0 THEN
    v_vereditos := ARRAY['NAO_CADASTRADA'];
    v_resultados := jsonb_build_array(jsonb_build_object('veredito', 'NAO_CADASTRADA'));
  END IF;

  INSERT INTO public.carteira_pesquisas_existencia (user_id, vendedor_id, tipo, termo, vereditos, resultados)
  VALUES (v_uid, v_vendedor, v_tipo, CASE WHEN v_tipo = 'CNPJ' THEN v_digitos ELSE v_termo END,
          v_vereditos, CASE WHEN v_vereditos = ARRAY['NAO_CADASTRADA'] THEN 0 ELSE cardinality(v_vereditos) END);

  RETURN jsonb_build_object('status', 'success', 'tipo', v_tipo,
    'cnpj', CASE WHEN v_tipo = 'CNPJ' THEN v_digitos END,
    'resultados', v_resultados);
END;
$function$;

CREATE OR REPLACE FUNCTION public.carteira_protecoes_listar(p_incluir_encerradas boolean DEFAULT false)
 RETURNS TABLE(protecao_id uuid, customer_id uuid, company_id uuid, empresa text, vendedor_id integer, vendedor_nome text, protegida_em date, expira_em date, encerrada_em timestamp with time zone, motivo_fim text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  IF NOT public.fn_eh_gestor_ou_admin() THEN
    RETURN;
  END IF;
  RETURN QUERY
  SELECT p.id, p.customer_id, p.company_id, coalesce(co.nome_fantasia, co.nome_crm), p.vendedor_id, u.name, p.protegida_em, p.expira_em,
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

CREATE OR REPLACE FUNCTION public.ic_fila_listar(p_incluir_decididas boolean DEFAULT false)
 RETURNS TABLE(validacao_id uuid, customer_id uuid, company_id uuid, empresa text, cnpj text, vendedor_nome text, entrou_em timestamp with time zone, prazo date, dias_para_prazo integer, atrasada boolean, status text, motivo text, decidido_em timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  IF NOT public.fn_pode_ver_reprovadas_ic() THEN
    RETURN;
  END IF;
  RETURN QUERY
  SELECT v.id, v.customer_id, v.company_id, coalesce(co.nome_fantasia, co.nome_crm), co.cnpj, u.name, v.entrou_em, v.prazo,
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
