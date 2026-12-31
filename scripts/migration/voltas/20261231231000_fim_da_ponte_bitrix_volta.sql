-- Volta da 20261231231000_fim_da_ponte_bitrix.sql (fim da ponte do Bitrix24).
--
-- Devolve as 11 funcoes ao texto que tinham antes da ida (voltam a ler
-- profiles.bitrix_user_id, coluna que a ida NUNCA apaga nem esvazia) e so entao
-- derruba a chave estrangeira, o indice e a coluna propria
-- profiles.equipe_user_id. Os valores de equipe_user_id sao copia fiel dos de
-- bitrix_user_id, entao o sistema volta exatamente ao comportamento anterior.
--
-- Nao ha DELETE nem TRUNCATE aqui: dado de gente continua onde esta.
-- Os textos abaixo vieram do catalogo com a ida aplicada, com
-- 'equipe_user_id' trocado de volta por 'bitrix_user_id' (mesma posicao).

DO $guarda$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                  WHERE table_schema = 'public' AND table_name = 'profiles'
                    AND column_name = 'equipe_user_id') THEN
    RAISE EXCEPTION 'a 20261231231000_fim_da_ponte_bitrix nao esta aplicada; nada a desfazer';
  END IF;
END $guarda$;

BEGIN;

-- fn_usuario_app_id
                                 pg_get_functiondef                                  
-------------------------------------------------------------------------------------
 CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()                              +
  RETURNS integer                                                                   +
  LANGUAGE sql                                                                      +
  STABLE SECURITY DEFINER                                                           +
  SET search_path TO 'public', 'pg_catalog', 'pg_temp'                              +
 AS $function$                                                                      +
   SELECT COALESCE(                                                                 +
            (SELECT u.id                                                            +
               FROM public.users u                                                  +
               JOIN auth.users a ON lower(btrim(a.email)) = lower(btrim(u.email))   +
              WHERE a.id = auth.uid()                                               +
              ORDER BY u.is_active DESC, u.id                                       +
              LIMIT 1),                                                             +
            (SELECT p.bitrix_user_id FROM public.profiles p WHERE p.id = auth.uid())+
          );                                                                        +
 $function$                                                                         +
 
(1 row)


-- fn_carteira_teve_contato
                                                 pg_get_functiondef                                                 
--------------------------------------------------------------------------------------------------------------------
 CREATE OR REPLACE FUNCTION public.fn_carteira_teve_contato(p_company_id uuid, p_vendedor_id integer, p_desde date)+
  RETURNS boolean                                                                                                  +
  LANGUAGE sql                                                                                                     +
  STABLE                                                                                                           +
  SET search_path TO 'public', 'pg_catalog'                                                                        +
 AS $function$                                                                                                     +
   SELECT EXISTS (                                                                                                 +
     SELECT 1 FROM public.interactions i                                                                           +
     WHERE (i.company_id = p_company_id                                                                            +
            OR i.contact_id IN (SELECT ct.id FROM public.contacts ct WHERE ct.company_id = p_company_id))          +
       AND COALESCE(i.data_interacao, i.created_at) >= p_desde                                                     +
       AND i.usuario_responsavel_id = p_vendedor_id                                                                +
   );                                                                                                              +
 $function$                                                                                                        +
 
(1 row)


-- trg_fn_empresa_nova_vendedor
                                                 pg_get_functiondef                                                  
---------------------------------------------------------------------------------------------------------------------
 CREATE OR REPLACE FUNCTION public.trg_fn_empresa_nova_vendedor()                                                   +
  RETURNS trigger                                                                                                   +
  LANGUAGE plpgsql                                                                                                  +
  SECURITY DEFINER                                                                                                  +
  SET search_path TO 'public', 'pg_catalog', 'pg_temp'                                                              +
 AS $function$                                                                                                      +
 DECLARE                                                                                                            +
   v_uid uuid := auth.uid();                                                                                        +
   v_vendedor integer;                                                                                              +
   v_vendedor_nome text;                                                                                            +
   v_meses int;                                                                                                     +
   v_customer_id uuid;                                                                                              +
 BEGIN                                                                                                              +
   IF v_uid IS NULL OR NEW.deleted_at IS NOT NULL THEN                                                              +
     RETURN NEW;                                                                                                    +
   END IF;                                                                                                          +
                                                                                                                    +
   IF NOT EXISTS (SELECT 1 FROM public.user_roles ur                                                                +
                  WHERE ur.user_id = v_uid AND ur.role::text = 'salesperson') THEN                                  +
     RETURN NEW;                                                                                                    +
   END IF;                                                                                                          +
                                                                                                                    +
   v_vendedor := public.fn_usuario_app_id();                                                                        +
   IF v_vendedor IS NULL THEN                                                                                       +
     INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)                   +
     VALUES ('empresa_nova_vendedor', 'internal', 'error',                                                          +
       jsonb_build_object('company_id', NEW.id, 'auth_uid', v_uid),                                                 +
       'VENDEDOR_SEM_VINCULO: o login nao esta ligado a uma ficha da equipe; a empresa nao entrou na carteira');    +
     RETURN NEW;                                                                                                    +
   END IF;                                                                                                          +
                                                                                                                    +
   IF EXISTS (SELECT 1 FROM public.customers WHERE company_id = NEW.id) THEN                                        +
     RETURN NEW;                                                                                                    +
   END IF;                                                                                                          +
                                                                                                                    +
   SELECT COALESCE(NULLIF(valor, '')::int, 6) INTO v_meses                                                          +
     FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MESES_EMPRESA_NOVA';                                  +
   v_meses := COALESCE(v_meses, 6);                                                                                 +
                                                                                                                    +
   SELECT name INTO v_vendedor_nome FROM public.users WHERE id = v_vendedor;                                        +
                                                                                                                    +
   INSERT INTO public.customers                                                                                     +
     (company_id, vendedor_id, vendedor_nome, data_entrada_carteira,                                                +
      origem_cadastro, cadastrado_por_id, cadastro_vendedor_em)                                                     +
   VALUES                                                                                                           +
     (NEW.id, v_vendedor, v_vendedor_nome, CURRENT_DATE,                                                            +
      'CADASTRO_VENDEDOR', v_vendedor, CURRENT_DATE)                                                                +
   RETURNING id INTO v_customer_id;                                                                                 +
                                                                                                                    +
   INSERT INTO public.customer_rotation_state (customer_id, segmento, proxima_rotacao_closer, updated_at)           +
   VALUES (v_customer_id, 'NAO_ATIVADO', (CURRENT_DATE + make_interval(months => v_meses))::date, now())            +
   ON CONFLICT (customer_id) DO UPDATE                                                                              +
     SET proxima_rotacao_closer = EXCLUDED.proxima_rotacao_closer, updated_at = now();                              +
                                                                                                                    +
   INSERT INTO public.customer_ownership_history                                                                    +
     (customer_id, company_id, vendedor_id, vendedor_nome, data_inicio, motivo_entrada)                             +
   VALUES (v_customer_id, NEW.id, v_vendedor, v_vendedor_nome, CURRENT_DATE, 'CADASTRO_VENDEDOR');                  +
                                                                                                                    +
   INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)+
   VALUES (v_customer_id, NEW.id, 'CADASTRO_VENDEDOR', CURRENT_DATE, v_vendedor,                                    +
     jsonb_build_object('fica_com_vendedor_ate', (CURRENT_DATE + make_interval(months => v_meses))::date));         +
                                                                                                                    +
   RETURN NEW;                                                                                                      +
 END;                                                                                                               +
 $function$                                                                                                         +
 
(1 row)


-- fn_profiles_campos_da_administracao
                                                                        pg_get_functiondef                                                                         
-------------------------------------------------------------------------------------------------------------------------------------------------------------------
 CREATE OR REPLACE FUNCTION public.fn_profiles_campos_da_administracao()                                                                                          +
  RETURNS trigger                                                                                                                                                 +
  LANGUAGE plpgsql                                                                                                                                                +
  SET search_path TO 'public', 'pg_temp'                                                                                                                          +
 AS $function$                                                                                                                                                    +
 BEGIN                                                                                                                                                            +
   -- Servidor, cadastro de login novo e rotinas do banco não têm auth.uid(). Administrador, com segundo fator.                                                   +
   IF auth.uid() IS NULL OR (auth.jwt()->>'aal' = 'aal2' AND public.has_role(auth.uid(), 'admin'::public.app_role)) THEN                                          +
     RETURN NEW;                                                                                                                                                  +
   END IF;                                                                                                                                                        +
   IF TG_OP = 'INSERT' THEN                                                                                                                                       +
     IF NEW.bitrix_user_id IS NOT NULL THEN                                                                                                                       +
       RAISE EXCEPTION 'A ficha da equipe é definida pelo administrador' USING ERRCODE = '42501';                                                                 +
     END IF;                                                                                                                                                      +
   ELSIF NEW.bitrix_user_id IS DISTINCT FROM OLD.bitrix_user_id OR NEW.is_active IS DISTINCT FROM OLD.is_active                                                   +
      OR lower(NEW.email) IS DISTINCT FROM lower(OLD.email) OR NEW.plan IS DISTINCT FROM OLD.plan OR NEW.plan_expires_at IS DISTINCT FROM OLD.plan_expires_at THEN+
     RAISE EXCEPTION 'Ficha da equipe, situação, e-mail e plano são definidos pelo administrador' USING ERRCODE = '42501';                                        +
   END IF;                                                                                                                                                        +
   RETURN NEW;                                                                                                                                                    +
 END;                                                                                                                                                             +
 $function$                                                                                                                                                       +
 
(1 row)


-- fn_equipe_uma_ficha_por_login
                                                                                                 pg_get_functiondef                                                                                                 
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
 CREATE OR REPLACE FUNCTION public.fn_equipe_uma_ficha_por_login()                                                                                                                                                 +
  RETURNS trigger                                                                                                                                                                                                  +
  LANGUAGE plpgsql                                                                                                                                                                                                 +
  SET search_path TO 'public', 'pg_temp'                                                                                                                                                                           +
 AS $function$                                                                                                                                                                                                     +
 DECLARE                                                                                                                                                                                                           +
   v_ficha integer;                                                                                                                                                                                                +
 BEGIN                                                                                                                                                                                                             +
   IF TG_TABLE_NAME = 'users' THEN                                                                                                                                                                                 +
     SELECT p.bitrix_user_id INTO v_ficha FROM public.profiles p                                                                                                                                                   +
      WHERE lower(btrim(p.email)) = lower(btrim(NEW.email))                                                                                                                                                        +
        AND p.bitrix_user_id IS NOT NULL                                                                                                                                                                           +
        AND p.bitrix_user_id <> NEW.id                                                                                                                                                                             +
      LIMIT 1;                                                                                                                                                                                                     +
   ELSE                                                                                                                                                                                                            +
     SELECT u.id INTO v_ficha FROM public.users u                                                                                                                                                                  +
      WHERE lower(btrim(u.email)) = lower(btrim(NEW.email))                                                                                                                                                        +
        AND u.id <> NEW.bitrix_user_id                                                                                                                                                                             +
      LIMIT 1;                                                                                                                                                                                                     +
     -- Todo login novo ganha uma ficha vazia. Ligar a pessoa à ficha antiga dela solta a vazia; ficha em uso, quem decide é gente.                                                                                +
     IF v_ficha IS NOT NULL                                                                                                                                                                                        +
        AND NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_ficha AND (u.is_vendedor OR u.is_sdr OR u.participa_rodizio_closer OR u.participa_rodizio_sdr))                                                +
        AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.vendedor_id = v_ficha OR c.sdr_id = v_ficha)                                                                                                      +
        AND NOT EXISTS (SELECT 1 FROM public.customer_ownership_history h WHERE h.vendedor_id = v_ficha) THEN                                                                                                      +
       INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)                                                                                                                                  +
       SELECT 'users', u.id::text, jsonb_build_object('email', u.email, 'is_active', u.is_active), 'ficha vazia do login: vale a ficha ' || NEW.bitrix_user_id, 'ligacao' FROM public.users u WHERE u.id = v_ficha;+
       UPDATE public.users SET email = NULL, is_active = false WHERE id = v_ficha;                                                                                                                                 +
       v_ficha := NULL;                                                                                                                                                                                            +
     END IF;                                                                                                                                                                                                       +
   END IF;                                                                                                                                                                                                         +
   IF v_ficha IS NOT NULL THEN                                                                                                                                                                                     +
     RAISE EXCEPTION 'Este login já tem a ficha % na equipe. Use essa ficha, ou solte antes o e-mail dela.', v_ficha USING ERRCODE = 'unique_violation';                                                           +
   END IF;                                                                                                                                                                                                         +
   RETURN NEW;                                                                                                                                                                                                     +
 END;                                                                                                                                                                                                              +
 $function$                                                                                                                                                                                                        +
 
(1 row)


-- carteira_proteger
                                                    pg_get_functiondef                                                     
---------------------------------------------------------------------------------------------------------------------------
 CREATE OR REPLACE FUNCTION public.carteira_proteger(p_customer_id uuid)                                                  +
  RETURNS jsonb                                                                                                           +
  LANGUAGE plpgsql                                                                                                        +
  SECURITY DEFINER                                                                                                        +
  SET search_path TO 'public', 'pg_catalog'                                                                               +
 AS $function$                                                                                                            +
 DECLARE                                                                                                                  +
   v_uid uuid := auth.uid();                                                                                              +
   v_vendedor integer;                                                                                                    +
   v_customer RECORD;                                                                                                     +
   v_ultima_compra date;                                                                                                  +
   v_dias_ativo int;                                                                                                      +
   v_max int;                                                                                                             +
   v_meses int;                                                                                                           +
   v_ativas int;                                                                                                          +
   v_expira date;                                                                                                         +
   v_id uuid;                                                                                                             +
 BEGIN                                                                                                                    +
   IF v_uid IS NULL THEN                                                                                                  +
     RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');                                             +
   END IF;                                                                                                                +
                                                                                                                          +
   v_vendedor := public.fn_usuario_app_id();                                                                              +
   IF v_vendedor IS NULL THEN                                                                                             +
     RETURN jsonb_build_object('status', 'error', 'code', 'SEM_VINCULO_VENDEDOR',                                         +
       'message', 'Seu login não está ligado a uma ficha da equipe (fale com o administrador)');                          +
   END IF;                                                                                                                +
                                                                                                                          +
   SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR'), '')::int, 20),         +
          COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MESES_PROTECAO'), '')::int, 6),                       +
          COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO'), '')::int, 180)            +
     INTO v_max, v_meses, v_dias_ativo                                                                                    +
     FROM public.config_regras_negocio                                                                                    +
     WHERE chave IN ('RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR', 'RODIZIO_MESES_PROTECAO', 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO');+
                                                                                                                          +
   -- serializa as proteções do mesmo vendedor (duas abas não furam o limite de 20)                                       +
   PERFORM pg_advisory_xact_lock(hashtext('carteira_protecoes:vendedor:' || v_vendedor));                                 +
                                                                                                                          +
   SELECT * INTO v_customer FROM public.customers                                                                         +
   WHERE id = p_customer_id AND deleted_at IS NULL                                                                        +
   FOR UPDATE;                                                                                                            +
   IF NOT FOUND THEN                                                                                                      +
     RETURN jsonb_build_object('status', 'error', 'code', 'CLIENTE_NAO_ENCONTRADO');                                      +
   END IF;                                                                                                                +
                                                                                                                          +
   IF v_customer.vendedor_id IS DISTINCT FROM v_vendedor THEN                                                             +
     RETURN jsonb_build_object('status', 'error', 'code', 'FORA_DA_SUA_CARTEIRA');                                        +
   END IF;                                                                                                                +
                                                                                                                          +
   SELECT max(data_pedido) INTO v_ultima_compra                                                                           +
   FROM public.customer_purchases WHERE customer_id = p_customer_id;                                                      +
                                                                                                                          +
   IF v_ultima_compra IS NOT NULL AND CURRENT_DATE - v_ultima_compra < v_dias_ativo THEN                                  +
     RETURN jsonb_build_object('status', 'error', 'code', 'CLIENTE_ATIVO',                                                +
       'message', 'Cliente ativo não ocupa vaga: já não sai no rodízio');                                                 +
   END IF;                                                                                                                +
                                                                                                                          +
   IF EXISTS (SELECT 1 FROM public.carteira_protecoes                                                                     +
              WHERE customer_id = p_customer_id AND encerrada_em IS NULL) THEN                                            +
     RETURN jsonb_build_object('status', 'error', 'code', 'JA_PROTEGIDA');                                                +
   END IF;                                                                                                                +
                                                                                                                          +
   -- uma vez por ciclo: proteção encerrada sem compra depois da última compra (ou sem compra nenhuma)                    +
   IF EXISTS (                                                                                                            +
     SELECT 1 FROM public.carteira_protecoes                                                                              +
     WHERE customer_id = p_customer_id                                                                                    +
       AND encerrada_em IS NOT NULL                                                                                       +
       AND motivo_fim <> 'COMPROU'                                                                                        +
       AND (v_ultima_compra IS NULL OR protegida_em > v_ultima_compra)                                                    +
   ) THEN                                                                                                                 +
     RETURN jsonb_build_object('status', 'error', 'code', 'JA_FOI_PROTEGIDA',                                             +
       'message', 'Esta empresa já usou a proteção neste ciclo; só volta a poder depois de uma nova compra');             +
   END IF;                                                                                                                +
                                                                                                                          +
   SELECT count(*) INTO v_ativas FROM public.carteira_protecoes                                                           +
   WHERE vendedor_id = v_vendedor AND encerrada_em IS NULL;                                                               +
                                                                                                                          +
   IF v_ativas >= v_max THEN                                                                                              +
     RETURN jsonb_build_object('status', 'error', 'code', 'LIMITE_ATINGIDO',                                              +
       'vagas_usadas', v_ativas, 'vagas_max', v_max);                                                                     +
   END IF;                                                                                                                +
                                                                                                                          +
   v_expira := (CURRENT_DATE + make_interval(months => v_meses))::date;                                                   +
                                                                                                                          +
   INSERT INTO public.carteira_protecoes                                                                                  +
     (customer_id, company_id, vendedor_id, protegida_em, expira_em, criada_por)                                          +
   VALUES                                                                                                                 +
     (p_customer_id, v_customer.company_id, v_vendedor, CURRENT_DATE, v_expira, v_uid)                                    +
   RETURNING id INTO v_id;                                                                                                +
                                                                                                                          +
   INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)      +
   VALUES (p_customer_id, v_customer.company_id, 'CARTEIRA_PROTEGIDA', CURRENT_DATE, v_vendedor,                          +
     jsonb_build_object('protecao_id', v_id, 'expira_em', v_expira));                                                     +
                                                                                                                          +
   RETURN jsonb_build_object('status', 'success', 'protecao_id', v_id, 'expira_em', v_expira,                             +
     'vagas_usadas', v_ativas + 1, 'vagas_max', v_max);                                                                   +
 END;                                                                                                                     +
 $function$                                                                                                               +
 
(1 row)


-- carteira_gerar_alertas
                                                      pg_get_functiondef                                                       
-------------------------------------------------------------------------------------------------------------------------------
 CREATE OR REPLACE FUNCTION public.carteira_gerar_alertas()                                                                   +
  RETURNS jsonb                                                                                                               +
  LANGUAGE plpgsql                                                                                                            +
  SET search_path TO 'public', 'pg_catalog'                                                                                   +
 AS $function$                                                                                                                +
 DECLARE                                                                                                                      +
   v_trava text;                                                                                                              +
   v_aviso_dias int;                                                                                                          +
   v_devolve_dias int;                                                                                                        +
   v_desde date;                                                                                                              +
   v_ids uuid[];                                                                                                              +
   v_saida int := 0;                                                                                                          +
   v_aviso int := 0;                                                                                                          +
   v_devolvidos int := 0;                                                                                                     +
   v_notif int := 0;                                                                                                          +
   v_n int;                                                                                                                   +
 BEGIN                                                                                                                        +
   IF auth.uid() IS NOT NULL THEN                                                                                             +
     RAISE EXCEPTION 'This function is reserved for the service role' USING ERRCODE = 'insufficient_privilege';               +
   END IF;                                                                                                                    +
                                                                                                                              +
   v_trava := public.fn_rodizio_trava_motivo(true);                                                                           +
                                                                                                                              +
   SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS'), '')::int, 7),                +
          COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRIMEIRO_CONTATO_DEVOLVE_DIAS'), '')::int, 15),           +
          COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE'), '')::date, CURRENT_DATE)+
     INTO v_aviso_dias, v_devolve_dias, v_desde                                                                               +
     FROM public.config_regras_negocio                                                                                        +
     WHERE chave IN ('RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS', 'RODIZIO_PRIMEIRO_CONTATO_DEVOLVE_DIAS',                            +
                     'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE');                                                               +
   v_aviso_dias := COALESCE(v_aviso_dias, 7);                                                                                 +
   v_devolve_dias := COALESCE(v_devolve_dias, 15);                                                                            +
   v_desde := COALESCE(v_desde, CURRENT_DATE);                                                                                +
                                                                                                                              +
   CREATE TEMP TABLE IF NOT EXISTS _carteira_alertas_novos (                                                                  +
     vendedor_id integer, tipo text, marco integer, devolvido boolean                                                         +
   ) ON COMMIT DROP;                                                                                                          +
   TRUNCATE _carteira_alertas_novos;                                                                                          +
                                                                                                                              +
   -- 1. Primeiro contato: posse aberta vinda do rodízio, sem interação do vendedor desde o início                            +
   CREATE TEMP TABLE IF NOT EXISTS _carteira_sem_contato (                                                                    +
     customer_id uuid, company_id uuid, vendedor_id integer, vendedor_nome text, historico_id uuid,                           +
     data_inicio date, dias integer                                                                                           +
   ) ON COMMIT DROP;                                                                                                          +
   TRUNCATE _carteira_sem_contato;                                                                                            +
                                                                                                                              +
   INSERT INTO _carteira_sem_contato                                                                                          +
   SELECT c.id, c.company_id, c.vendedor_id, c.vendedor_nome, h.id, h.data_inicio, CURRENT_DATE - h.data_inicio               +
   FROM public.customer_ownership_history h                                                                                   +
   JOIN public.customers c ON c.id = h.customer_id AND c.vendedor_id = h.vendedor_id                                          +
   WHERE h.data_fim IS NULL AND c.deleted_at IS NULL                                                                          +
     AND (h.motivo_entrada = 'RODIZIO' OR h.execucao_id IS NOT NULL)                                                          +
     AND h.data_inicio >= v_desde                                                                                             +
     AND CURRENT_DATE - h.data_inicio >= v_aviso_dias                                                                         +
     AND NOT public.fn_carteira_teve_contato(c.company_id, c.vendedor_id, h.data_inicio);                                     +
                                                                                                                              +
   WITH novos AS (                                                                                                            +
     INSERT INTO public.carteira_alertas (customer_id, company_id, vendedor_id, tipo, marco, referencia)                      +
     SELECT s.customer_id, s.company_id, s.vendedor_id, 'PRIMEIRO_CONTATO',                                                   +
            -- marco 15 = devolvido; travado, o cliente fica e o marco gravado é o do aviso (7)                               +
            CASE WHEN s.dias >= v_devolve_dias AND v_trava IS NULL THEN v_devolve_dias ELSE v_aviso_dias END,                 +
            s.data_inicio                                                                                                     +
     FROM _carteira_sem_contato s                                                                                             +
     ON CONFLICT ON CONSTRAINT carteira_alertas_unico DO NOTHING                                                              +
     RETURNING vendedor_id, marco                                                                                             +
   )                                                                                                                          +
   INSERT INTO _carteira_alertas_novos SELECT n.vendedor_id, 'PRIMEIRO_CONTATO', n.marco, false FROM novos n;                 +
   GET DIAGNOSTICS v_aviso = ROW_COUNT;                                                                                       +
                                                                                                                              +
   UPDATE public.customer_rotation_state rs SET sla_contato_vencido = true, updated_at = now()                                +
   FROM _carteira_sem_contato s                                                                                               +
   WHERE rs.customer_id = s.customer_id AND rs.sla_contato_vencido IS DISTINCT FROM true;                                     +
                                                                                                                              +
   -- devolução ao gestor: só com o rodízio liberado                                                                          +
   IF v_trava IS NULL THEN                                                                                                    +
     UPDATE public.customer_ownership_history h                                                                               +
     SET data_fim = CURRENT_DATE, motivo_saida = 'SEM_PRIMEIRO_CONTATO', updated_at = now()                                   +
     FROM _carteira_sem_contato s                                                                                             +
     WHERE h.id = s.historico_id AND s.dias >= v_devolve_dias;                                                                +
                                                                                                                              +
     UPDATE public.customers c                                                                                                +
     SET vendedor_id = NULL, vendedor_nome = NULL, updated_at = now()                                                         +
     FROM _carteira_sem_contato s                                                                                             +
     WHERE c.id = s.customer_id AND s.dias >= v_devolve_dias AND c.vendedor_id = s.vendedor_id;                               +
     GET DIAGNOSTICS v_devolvidos = ROW_COUNT;                                                                                +
                                                                                                                              +
     UPDATE public.carteira_alertas a SET devolvido_ao_gestor = true                                                          +
     FROM _carteira_sem_contato s                                                                                             +
     WHERE s.dias >= v_devolve_dias AND a.customer_id = s.customer_id AND a.tipo = 'PRIMEIRO_CONTATO'                         +
       AND a.marco = v_devolve_dias AND a.referencia = s.data_inicio;                                                         +
                                                                                                                              +
     INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, vendedor_nome,       +
                                         motivo, dados_extras)                                                                +
     SELECT s.customer_id, s.company_id, 'DEVOLVIDO_AO_GESTOR', CURRENT_DATE, s.vendedor_id, s.vendedor_nome,                 +
            'SEM_PRIMEIRO_CONTATO',                                                                                           +
            jsonb_build_object('posse_desde', s.data_inicio, 'dias_sem_contato', s.dias)                                      +
     FROM _carteira_sem_contato s                                                                                             +
     WHERE s.dias >= v_devolve_dias;                                                                                          +
                                                                                                                              +
     UPDATE _carteira_alertas_novos n SET devolvido = true                                                                    +
     WHERE n.tipo = 'PRIMEIRO_CONTATO' AND n.marco = v_devolve_dias;                                                          +
   END IF;                                                                                                                    +
                                                                                                                              +
   -- 2. Saída da carteira (só com o rodízio liberado; ver cabeçalho). Depois da devolução, para não                          +
   --    avisar o vendedor sobre cliente que acabou de voltar ao gestor                                                       +
   IF v_trava IS NULL THEN                                                                                                    +
     SELECT array_agg(s.customer_id) INTO v_ids                                                                               +
     FROM public.customer_rotation_state s                                                                                    +
     JOIN public.customers c ON c.id = s.customer_id                                                                          +
     WHERE c.vendedor_id IS NOT NULL AND c.deleted_at IS NULL                                                                 +
       AND s.proxima_rotacao_closer BETWEEN CURRENT_DATE AND CURRENT_DATE + 90;                                               +
                                                                                                                              +
     IF v_ids IS NOT NULL THEN                                                                                                +
       WITH novos AS (                                                                                                        +
         INSERT INTO public.carteira_alertas (customer_id, company_id, vendedor_id, tipo, marco, referencia)                  +
         SELECT x.customer_id, x.company_id, x.vendedor_id, 'SAIDA',                                                          +
                CASE WHEN x.dias_para_sair <= 15 THEN 15 WHEN x.dias_para_sair <= 30 THEN 30                                  +
                     WHEN x.dias_para_sair <= 60 THEN 60 ELSE 90 END,                                                         +
                x.saida_em                                                                                                    +
         FROM public.fn_carteira_situacao(v_ids) x                                                                            +
         WHERE x.saida_tipo = 'RODIZIO' AND x.dias_para_sair BETWEEN 0 AND 90                                                 +
         ON CONFLICT ON CONSTRAINT carteira_alertas_unico DO NOTHING                                                          +
         RETURNING vendedor_id, marco                                                                                         +
       )                                                                                                                      +
       INSERT INTO _carteira_alertas_novos SELECT n.vendedor_id, 'SAIDA', n.marco, false FROM novos n;                        +
       GET DIAGNOSTICS v_saida = ROW_COUNT;                                                                                   +
     END IF;                                                                                                                  +
   END IF;                                                                                                                    +
                                                                                                                              +
   -- 3. Notificações (uma por vendedor e uma por gestor, resumindo o que é novo nesta execução)                              +
   INSERT INTO public.notifications (user_id, title, message, type, entity_type, action_url)                                  +
   SELECT pr.id,                                                                                                              +
          'Carteira: clientes precisam de atenção',                                                                           +
          concat_ws(' ',                                                                                                      +
            CASE WHEN sum((n.tipo = 'SAIDA')::int) > 0 THEN                                                                   +
              sum((n.tipo = 'SAIDA')::int) || ' cliente(s) chegaram a um marco de saída da sua carteira'                      +
              || ' (menor prazo: ' || min(n.marco) FILTER (WHERE n.tipo = 'SAIDA') || ' dias).' END,                          +
            CASE WHEN sum((n.tipo = 'PRIMEIRO_CONTATO' AND NOT n.devolvido)::int) > 0 THEN                                    +
              sum((n.tipo = 'PRIMEIRO_CONTATO' AND NOT n.devolvido)::int)                                                     +
              || ' cliente(s) recebido(s) no rodízio sem primeiro contato.' END,                                              +
            CASE WHEN sum(n.devolvido::int) > 0 THEN                                                                          +
              sum(n.devolvido::int) || ' cliente(s) voltaram ao gestor por falta de contato.' END),                           +
          'action_required', 'carteira', '/minha-carteira'                                                                    +
   FROM _carteira_alertas_novos n                                                                                             +
   JOIN public.users pr ON pr.id = n.vendedor_id                                                                              +
   GROUP BY pr.id, n.vendedor_id;                                                                                             +
   GET DIAGNOSTICS v_n = ROW_COUNT;                                                                                           +
   v_notif := v_n;                                                                                                            +
                                                                                                                              +
   INSERT INTO public.notifications (user_id, title, message, type, entity_type, action_url)                                  +
   SELECT g.user_id,                                                                                                          +
          'Carteira: primeiro contato atrasado',                                                                              +
          concat_ws(' ',                                                                                                      +
            CASE WHEN sum((NOT n.devolvido)::int) > 0 THEN                                                                    +
              sum((NOT n.devolvido)::int) || ' cliente(s) recebido(s) no rodízio sem primeiro contato do vendedor.' END,      +
            CASE WHEN sum(n.devolvido::int) > 0 THEN                                                                          +
              sum(n.devolvido::int) || ' cliente(s) voltaram para você redistribuir.' END),                                   +
          'action_required', 'carteira', '/minha-carteira'                                           