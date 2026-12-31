-- Fim da ponte do Bitrix24: o login passa a se ligar à equipe por uma coluna
-- própria (`profiles.equipe_user_id`), e nenhuma regra de negócio depende mais
-- de `profiles.bitrix_user_id`.
--
-- Medido em produção em 2026-12-30 (somente leitura):
--   * `customers.vendedor_id` -> 35.122 com vendedor, 0 sem ficha em `users.id`;
--   * `profiles.bitrix_user_id` -> 9 preenchidos, todos existentes em `users.id`,
--     e nenhum deles é referenciado por `interactions.user_id`/`created_by`
--     (`so_pela_ponte = 0`, logo o ramo que consultava `profiles` em
--     `fn_carteira_teve_contato` nunca casou nada);
--   * 8 funções do `public` ainda liam `bitrix_user_id`: `fn_usuario_app_id`,
--     `fn_carteira_teve_contato`, `carteira_gerar_alertas`, `carteira_proteger`,
--     `generate_auto_alerts`, `trg_fn_empresa_nova_vendedor`,
--     `fn_profiles_campos_da_administracao` e `fn_equipe_uma_ficha_por_login`.
--
-- O que muda: o vínculo login -> ficha da equipe vira dado próprio, com valor
-- igual ao que a ponte devolvia hoje (mesma pessoa, mesma carteira, mesmos
-- alertas). Nada de carteira, alerta, proteção ou empresa nova muda de dono
-- por causa desta migration. A coluna histórico `bitrix_user_id` NÃO é
-- apagada, nem esvaziada: ela continua guardando o dado migrado do CRM antigo.
--
-- Rollback no fim do arquivo (bloco `-- DOWN`).

-- ---------------------------------------------------------------------------
-- 1. A ponte própria
-- ---------------------------------------------------------------------------
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS equipe_user_id integer;

COMMENT ON COLUMN public.profiles.equipe_user_id IS
  'Ficha da equipe (public.users.id) do login. Substituta própria da ponte que '
  'usava profiles.bitrix_user_id; bitrix_user_id fica só como dado histórico.';

-- Espelha o valor da ponte antiga (medido: todos os 9 existem em users.id).
UPDATE public.profiles p
   SET equipe_user_id = p.bitrix_user_id
 WHERE p.equipe_user_id IS NULL
   AND p.bitrix_user_id IS NOT NULL
   AND EXISTS (SELECT 1 FROM public.users u WHERE u.id = p.bitrix_user_id);

-- Os logins que já casavam por e-mail também passam a ter o vínculo gravado
-- (é o caminho principal de `fn_usuario_app_id`, agora também persistido).
UPDATE public.profiles p
   SET equipe_user_id = u.id
  FROM public.users u
 WHERE p.equipe_user_id IS NULL
   AND lower(btrim(u.email)) = lower(btrim(p.email));

CREATE INDEX IF NOT EXISTS idx_profiles_equipe_user_id
  ON public.profiles (equipe_user_id)
  WHERE equipe_user_id IS NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
     WHERE conname = 'profiles_equipe_user_id_fkey'
       AND conrelid = 'public.profiles'::regclass
  ) THEN
    ALTER TABLE public.profiles
      ADD CONSTRAINT profiles_equipe_user_id_fkey
      FOREIGN KEY (equipe_user_id) REFERENCES public.users(id) ON DELETE SET NULL;
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 2. Uma ficha da equipe por login (agora pela ponte própria)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_equipe_uma_ficha_por_login()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_ficha integer;
BEGIN
  IF TG_TABLE_NAME = 'users' THEN
    SELECT p.equipe_user_id INTO v_ficha FROM public.profiles p
     WHERE lower(btrim(p.email)) = lower(btrim(NEW.email))
       AND p.equipe_user_id IS NOT NULL
       AND p.equipe_user_id <> NEW.id
     LIMIT 1;
  ELSE
    SELECT u.id INTO v_ficha FROM public.users u
     WHERE lower(btrim(u.email)) = lower(btrim(NEW.email))
       AND u.id <> NEW.equipe_user_id
     LIMIT 1;
    -- Todo login novo ganha uma ficha vazia. Ligar a pessoa à ficha antiga dela solta a vazia; ficha em uso, quem decide é gente.
    IF v_ficha IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_ficha AND (u.is_vendedor OR u.is_sdr OR u.participa_rodizio_closer OR u.participa_rodizio_sdr))
       AND NOT EXISTS (SELECT 1 FROM public.customers c WHERE c.vendedor_id = v_ficha OR c.sdr_id = v_ficha)
       AND NOT EXISTS (SELECT 1 FROM public.customer_ownership_history h WHERE h.vendedor_id = v_ficha) THEN
      INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)
      SELECT 'users', u.id::text, jsonb_build_object('email', u.email, 'is_active', u.is_active), 'ficha vazia do login: vale a ficha ' || NEW.equipe_user_id, 'ligacao' FROM public.users u WHERE u.id = v_ficha;
      UPDATE public.users SET email = NULL, is_active = false WHERE id = v_ficha;
      v_ficha := NULL;
    END IF;
  END IF;
  IF v_ficha IS NOT NULL THEN
    RAISE EXCEPTION 'Este login já tem a ficha % na equipe. Use essa ficha, ou solte antes o e-mail dela.', v_ficha USING ERRCODE = 'unique_violation';
  END IF;
  RETURN NEW;
END;
$function$;

-- ---------------------------------------------------------------------------
-- 3. A ficha da equipe é definida pelo administrador (ponte própria)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_profiles_campos_da_administracao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  -- Servidor, cadastro de login novo e rotinas do banco não têm auth.uid(). Administrador, com segundo fator.
  IF auth.uid() IS NULL OR (auth.jwt()->>'aal' = 'aal2' AND public.has_role(auth.uid(), 'admin'::public.app_role)) THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.equipe_user_id IS NOT NULL THEN
      RAISE EXCEPTION 'A ficha da equipe é definida pelo administrador' USING ERRCODE = '42501';
    END IF;
  ELSIF NEW.equipe_user_id IS DISTINCT FROM OLD.equipe_user_id OR NEW.is_active IS DISTINCT FROM OLD.is_active
     OR lower(NEW.email) IS DISTINCT FROM lower(OLD.email) OR NEW.plan IS DISTINCT FROM OLD.plan OR NEW.plan_expires_at IS DISTINCT FROM OLD.plan_expires_at THEN
    RAISE EXCEPTION 'Ficha da equipe, situação, e-mail e plano são definidos pelo administrador' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$function$;

-- ---------------------------------------------------------------------------
-- 4. Identidade do login (e-mail primeiro, ponte própria como fallback)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT COALESCE(
           (SELECT u.id
              FROM public.users u
              JOIN auth.users a ON lower(btrim(a.email)) = lower(btrim(u.email))
             WHERE a.id = auth.uid()
             ORDER BY u.is_active DESC, u.id
             LIMIT 1),
           (SELECT p.equipe_user_id FROM public.profiles p WHERE p.id = auth.uid())
         );
$function$;

-- ---------------------------------------------------------------------------
-- 5. Carteira: contato deixa de consultar profiles
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fn_carteira_teve_contato(p_company_id uuid, p_vendedor_id integer, p_desde date)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.interactions i
    WHERE (i.company_id = p_company_id
           OR i.contact_id IN (SELECT ct.id FROM public.contacts ct WHERE ct.company_id = p_company_id))
      AND COALESCE(i.data_interacao, i.created_at) >= p_desde
      AND i.usuario_responsavel_id = p_vendedor_id
  );
$function$;

-- ---------------------------------------------------------------------------
-- 6. Empresa nova do vendedor entra na carteira pela ponte própria
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_fn_empresa_nova_vendedor()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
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

  v_vendedor := public.fn_usuario_app_id();
  IF v_vendedor IS NULL THEN
    INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)
    VALUES ('empresa_nova_vendedor', 'internal', 'error',
      jsonb_build_object('company_id', NEW.id, 'auth_uid', v_uid),
      'VENDEDOR_SEM_VINCULO: o login nao esta ligado a uma ficha da equipe; a empresa nao entrou na carteira');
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

-- ---------------------------------------------------------------------------
-- 7. Mensagens da carteira falam da ficha da equipe, não do CRM antigo
-- ---------------------------------------------------------------------------
DO $patch$
DECLARE
  v_def text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public' AND p.proname = 'carteira_proteger' AND p.pronargs = 1;
  IF v_def IS NULL THEN
    RAISE EXCEPTION 'carteira_proteger(uuid) nao existe; a migration base nao foi aplicada';
  END IF;
  v_def := replace(v_def,
    'Seu login não está ligado a um vendedor (profiles.bitrix_user_id vazio)',
    'Seu login não está ligado a uma ficha da equipe (fale com o administrador)');
  EXECUTE v_def;
END $patch$;

-- ---------------------------------------------------------------------------
-- 8. Carteira: alertas e carteira por ficha seguem iguais, lidos de users
--     (customers.vendedor_id é users.id e as 35.122 linhas casam; a ponte
--     antiga não acrescentava nenhuma ficha — medido em 2026-12-30).
-- ---------------------------------------------------------------------------
DO $patch$
DECLARE
  v_def text;
  v_antes text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public' AND p.proname = 'carteira_gerar_alertas';
  IF v_def IS NULL THEN
    RAISE EXCEPTION 'carteira_gerar_alertas nao existe; a migration base nao foi aplicada';
  END IF;
  v_antes := v_def;
  v_def := replace(v_def,
                   'JOIN public.profiles pr ON pr.bitrix_user_id = n.vendedor_id',
                   'JOIN public.users pr ON pr.id = n.vendedor_id');
  IF v_def = v_antes THEN
    -- idempotencia: ja foi trocado numa execucao anterior deste arquivo.
    IF v_def LIKE '%JOIN public.users pr ON pr.id = n.vendedor_id%' THEN
      RAISE NOTICE 'carteira_gerar_alertas ja fala pela ponte propria';
    ELSE
      RAISE EXCEPTION 'carteira_gerar_alertas sem o JOIN esperado: revise antes de aplicar';
    END IF;
  END IF;
  EXECUTE v_def;
END $patch$;

DO $patch$
DECLARE
  v_def text;
  v_antes text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public' AND p.proname = 'generate_auto_alerts';
  IF v_def IS NULL THEN
    RAISE EXCEPTION 'generate_auto_alerts nao existe; a migration base nao foi aplicada';
  END IF;
  v_antes := v_def;
  -- O alerta vai para o login do dono da carteira: o vendedor fica em
  -- customers.vendedor_id (= users.id) e a ponte propria guarda esse mesmo id em
  -- profiles.equipe_user_id. Le o alias que a funcao ja usa (`p` ou `profiles`).
  v_def := replace(v_def, 'bitrix_user_id', 'equipe_user_id');
  IF v_def = v_antes THEN
    -- idempotencia: ja foi trocado numa execucao anterior deste arquivo.
    IF v_def LIKE '%equipe_user_id = cu.vendedor_id%' THEN
      RAISE NOTICE 'generate_auto_alerts ja fala pela ponte propria';
    ELSE
      RAISE EXCEPTION 'generate_auto_alerts sem leitura de bitrix_user_id: revise antes de aplicar';
    END IF;
  END IF;
  EXECUTE v_def;
END $patch$;

-- ---------------------------------------------------------------------------
-- 9. Entrada de leads (#1150) também passa a falar pela ponte própria.
--    As quatro funções usam bitrix_user_id só para ir de users.id ao login;
--    equipe_user_id guarda exatamente o mesmo par (medido: 9 de 9 batem).
-- ---------------------------------------------------------------------------
DO $patch$
DECLARE
  v_def text;
  v_antes text;
  v_alvos text[] := ARRAY['fn_lead_vendedor', 'lead_vendedores', 'fn_lead_publicar'];
  f text;
BEGIN
  FOREACH f IN ARRAY v_alvos LOOP
    SELECT pg_get_functiondef(p.oid) INTO v_def
      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'public' AND p.proname = f AND p.prokind = 'f';
    IF v_def IS NULL THEN
      RAISE EXCEPTION 'funcao % nao existe; a migration base nao foi aplicada', f;
    END IF;
    v_antes := v_def;
    v_def := replace(v_def, 'bitrix_user_id', 'equipe_user_id');
    IF v_def = v_antes THEN
      -- idempotencia: ja foi trocado numa execucao anterior deste arquivo.
      IF v_def LIKE '%equipe_user_id%' THEN
        RAISE NOTICE 'funcao % ja fala pela ponte propria', f;
      ELSE
        RAISE EXCEPTION 'funcao % sem leitura de bitrix_user_id: revise antes de aplicar', f;
      END IF;
    END IF;
    EXECUTE v_def;
  END LOOP;
END $patch$;

-- DOWN (rollback)
-- ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_equipe_user_id_fkey;
-- DROP INDEX IF EXISTS public.idx_profiles_equipe_user_id;
-- Recriar as 8 funções a partir de
-- supabase/migrations/20261207261000_recupera_funcoes_somente_producao.sql
-- (elas voltam a ler profiles.bitrix_user_id, que esta migration preserva).
-- ALTER TABLE public.profiles DROP COLUMN IF EXISTS equipe_user_id;
