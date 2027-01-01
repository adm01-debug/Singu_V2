-- Cliente baixado, inapto, suspenso ou nulo na Receita: aviso, CNPJ novo e saída por decisão de uma pessoa (E244, 27/12/2026).
--
-- Medido em 27/12: 2.297 empresas ativas aqui não estão ativas na Receita, 1.367 delas com vendedor. Nada sai em lote.
--   * carteira_minha_listar: filtros RECEITA e SEM_CNPJ (7.392 empresas não têm CNPJ; o vendedor preenche na ficha).
--   * carteira_receita_listar: o vendedor vê os seus, o gestor vê todos, com a última decisão.
--   * carteira_receita_cnpj_novo: a primeira ação é procurar se a empresa já está aqui com outro CNPJ.
--   * carteira_receita_decidir: manter, apontar o CNPJ novo, tirar da carteira (só gestor) ou devolver. Sempre com motivo e autor.
--   * carteira_avisar_receita: um aviso por vendedor e um por gestor, todo dia. Só começa quando a chave
--     CARTEIRA_AVISO_RECEITA_DESDE tiver uma data (dia do início). Vazia = desligado, que é como nasce.

SET lock_timeout TO '5s';

INSERT INTO public.config_regras_negocio (chave, valor) VALUES ('CARTEIRA_AVISO_RECEITA_DESDE', '') ON CONFLICT (chave) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.carteira_receita_decisoes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid NOT NULL REFERENCES public.customers(id) ON DELETE RESTRICT,
  company_id uuid NOT NULL REFERENCES public.companies(id) ON DELETE RESTRICT,
  acao text NOT NULL CONSTRAINT carteira_receita_decisoes_acao CHECK (acao IN ('manter', 'novo_cnpj', 'sair', 'devolver')),
  situacao_rf text,
  vendedor_id integer REFERENCES public.users(id),
  nova_empresa_id uuid REFERENCES public.companies(id) ON DELETE RESTRICT,
  motivo text NOT NULL CONSTRAINT carteira_receita_decisoes_motivo CHECK (length(btrim(motivo)) BETWEEN 3 AND 1000),
  decidido_por uuid,
  decidido_em timestamptz NOT NULL DEFAULT clock_timestamp(),
  CONSTRAINT carteira_receita_decisoes_cnpj_novo CHECK ((acao = 'novo_cnpj') = (nova_empresa_id IS NOT NULL))
);
COMMENT ON TABLE public.carteira_receita_decisoes IS
  'O que uma pessoa decidiu sobre o cliente que não está ativo na Receita: manter, CNPJ novo, tirar da carteira ou devolver. vendedor_id = quem tinha o cliente na hora. Só o banco escreve.';
CREATE INDEX IF NOT EXISTS idx_carteira_receita_decisoes_cliente ON public.carteira_receita_decisoes (customer_id, decidido_em DESC);
ALTER TABLE public.carteira_receita_decisoes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.carteira_receita_decisoes FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.carteira_receita_decisoes TO authenticated, service_role;
DROP POLICY IF EXISTS carteira_receita_decisoes_leitura ON public.carteira_receita_decisoes;
CREATE POLICY carteira_receita_decisoes_leitura ON public.carteira_receita_decisoes FOR SELECT TO authenticated
  USING ((SELECT public.fn_eh_gestor_ou_admin()) OR vendedor_id = (SELECT public.fn_usuario_app_id()));

ALTER TABLE public.carteira_alertas DROP CONSTRAINT IF EXISTS carteira_alertas_tipo_check;
ALTER TABLE public.carteira_alertas ADD CONSTRAINT carteira_alertas_tipo_check CHECK (tipo IN ('SAIDA', 'PRIMEIRO_CONTATO', 'RECEITA'));

CREATE OR REPLACE FUNCTION public.fn_receita_com_problema(p_situacao text)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$ SELECT upper(btrim(coalesce(p_situacao, ''))) IN ('BAIXADA', 'INAPTA', 'SUSPENSA', 'NULA') $fn$;

-- A lista da carteira ganha dois filtros; o resto é igual.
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
     OR (p_filtro = 'RECEITA' AND public.fn_receita_com_problema(co.situacao_rf))
     OR (p_filtro = 'SEM_CNPJ' AND nullif(regexp_replace(coalesce(co.cnpj, ''), '\D', '', 'g'), '') IS NULL)
  ORDER BY s.protegida DESC, s.dias_para_sair ASC NULLS LAST, coalesce(co.nome_fantasia, co.nome_crm)
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 200) OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;

CREATE OR REPLACE FUNCTION public.carteira_receita_listar(p_pendentes boolean DEFAULT true, p_limite integer DEFAULT 50, p_offset integer DEFAULT 0)
RETURNS TABLE (customer_id uuid, company_id uuid, nome text, cnpj text, situacao text, situacao_data date, vendedor text,
  acao text, acao_motivo text, acao_em timestamptz, nova_empresa_id uuid, nova_empresa text, total integer)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_gestor boolean := public.fn_eh_gestor_ou_admin();
  v_vendedor integer := public.fn_usuario_app_id();
BEGIN
  IF auth.uid() IS NULL OR (NOT v_gestor AND v_vendedor IS NULL) THEN RETURN; END IF;
  RETURN QUERY
  SELECT c.id, co.id, coalesce(co.nome_fantasia, co.nome_crm)::text, co.cnpj::text, co.situacao_rf::text, co.situacao_rf_data::date, u.name::text,
         d.acao, d.motivo, d.decidido_em, d.nova_empresa_id, coalesce(n.nome_fantasia, n.nome_crm)::text, (count(*) OVER ())::integer
    FROM public.customers c
    JOIN public.companies co ON co.id = c.company_id AND co.deleted_at IS NULL AND public.fn_receita_com_problema(co.situacao_rf)
    LEFT JOIN public.users u ON u.id = c.vendedor_id
    -- decisão tomada quando a situação era outra não vale mais
    LEFT JOIN LATERAL (SELECT x.* FROM public.carteira_receita_decisoes x WHERE x.customer_id = c.id
                         AND upper(x.situacao_rf) = upper(co.situacao_rf::text) ORDER BY x.decidido_em DESC LIMIT 1) d ON true
    LEFT JOIN public.companies n ON n.id = d.nova_empresa_id
   WHERE c.deleted_at IS NULL AND (v_gestor OR c.vendedor_id = v_vendedor)
     AND (c.vendedor_id IS NOT NULL OR (d.acao = 'sair' AND NOT coalesce(p_pendentes, true)))
     AND (NOT coalesce(p_pendentes, true) OR d.acao IS NULL OR d.acao = 'devolver' OR (v_gestor AND d.acao = 'novo_cnpj'))
   ORDER BY (d.acao = 'novo_cnpj') DESC NULLS LAST, co.situacao_rf_data DESC NULLS LAST, 3, 1
   LIMIT least(greatest(coalesce(p_limite, 50), 1), 200) OFFSET greatest(coalesce(p_offset, 0), 0);
END;
$fn$;

-- Quem pode ver e decidir este cliente: o vendedor dele e o gestor. Devolve o cliente já travado.
CREATE OR REPLACE FUNCTION public.fn_carteira_receita_cliente(p_customer_id uuid)
RETURNS public.customers
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  c public.customers;
BEGIN
  SELECT * INTO c FROM public.customers WHERE id = p_customer_id AND deleted_at IS NULL FOR UPDATE;
  IF auth.uid() IS NULL OR c.id IS NULL OR NOT (public.fn_eh_gestor_ou_admin() OR coalesce(c.vendedor_id = public.fn_usuario_app_id(), false)) THEN
    RAISE EXCEPTION 'Este cliente não está na sua carteira' USING ERRCODE = '42501';
  END IF;
  RETURN c;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.carteira_receita_cnpj_novo(p_customer_id uuid)
RETURNS TABLE (company_id uuid, nome text, cnpj text, cidade text, vendedor text, por text[])
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $fn$
#variable_conflict use_column
DECLARE
  v_empresa uuid;
  v_nome text;
  v_raiz text;
  v_dominios text[];
BEGIN
  v_empresa := (public.fn_carteira_receita_cliente(p_customer_id)).company_id;
  SELECT immutable_unaccent(lower(e.nome_crm::text)), nullif(left(regexp_replace(e.cnpj, '\D', '', 'g'), 8), '') INTO v_nome, v_raiz FROM public.companies e WHERE e.id = v_empresa;
  v_dominios := ARRAY(SELECT DISTINCT split_part(lower(m.email::text), '@', 2) FROM public.company_emails m WHERE m.company_id = v_empresa
    AND split_part(lower(m.email::text), '@', 2) !~ '^(gmail|googlemail|hotmail|outlook|live|msn|yahoo|ymail|rocketmail|uol|bol|terra|ig|icloud|me|globo|globomail|r7|zipmail|oi|proton|protonmail)\.(com|net|me)(\.br)?$');
  RETURN QUERY
  WITH achados AS (
    SELECT e.id AS quem, 'mesma raiz do CNPJ'::text AS motivo, 3 AS peso FROM public.companies e WHERE v_raiz IS NOT NULL AND left(regexp_replace(e.cnpj, '\D', '', 'g'), 8) = v_raiz
    UNION SELECT o.company_id, 'telefone', 2 FROM public.company_phones m JOIN public.company_phones o ON o.numero_normalizado = m.numero_normalizado WHERE m.company_id = v_empresa
    UNION SELECT o.company_id, 'e-mail', 3 FROM public.company_emails m JOIN public.company_emails o ON lower(o.email::text) = lower(m.email::text) WHERE m.company_id = v_empresa
    UNION SELECT o.company_id, 'mesmo domínio', 1 FROM public.company_emails o WHERE split_part(lower(o.email::text), '@', 2) = ANY (v_dominios)
    UNION SELECT e.id, 'nome parecido', 2 FROM public.companies e
     WHERE immutable_unaccent(lower(e.nome_crm::text)) % v_nome AND similarity(immutable_unaccent(lower(e.nome_crm::text)), v_nome) >= 0.6
  )
  SELECT e.id, coalesce(e.nome_fantasia, e.nome_crm)::text, e.cnpj::text,
         (SELECT concat_ws('/', a2.cidade, a2.estado) FROM public.company_addresses a2 WHERE a2.company_id = e.id ORDER BY a2.is_primary DESC NULLS LAST LIMIT 1),
         (SELECT u.name::text FROM public.customers k JOIN public.users u ON u.id = k.vendedor_id WHERE k.company_id = e.id AND k.deleted_at IS NULL),
         array_agg(DISTINCT a.motivo ORDER BY a.motivo)
    FROM achados a JOIN public.companies e ON e.id = a.quem
   WHERE e.id <> v_empresa AND e.deleted_at IS NULL AND upper(e.situacao_rf::text) = 'ATIVA'
   GROUP BY e.id ORDER BY sum(a.peso) DESC, 2 LIMIT 10;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.carteira_receita_decidir(p_customer_id uuid, p_acao text, p_motivo text, p_nova_empresa_id uuid DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  c public.customers := public.fn_carteira_receita_cliente(p_customer_id);
  v_situacao text := (SELECT e.situacao_rf::text FROM public.companies e WHERE e.id = c.company_id AND e.deleted_at IS NULL);
  v_motivo text := btrim(coalesce(p_motivo, ''));
  v_eu integer := public.fn_usuario_app_id();
  v_meu_nome text := (SELECT u.name FROM public.users u WHERE u.id = v_eu);
  v_antes public.carteira_receita_decisoes;
  v_nome text;
BEGIN
  IF p_acao IS NULL OR p_acao NOT IN ('manter', 'novo_cnpj', 'sair', 'devolver') OR length(v_motivo) NOT BETWEEN 3 AND 1000 THEN
    RAISE EXCEPTION 'Diga o que fazer e por quê' USING ERRCODE = '22023';
  END IF;
  -- Mexer na carteira é do gestor, ou do administrador com segundo fator.
  IF p_acao IN ('sair', 'devolver') AND NOT (public.has_role(auth.uid(), 'manager'::public.app_role)
       OR (public.has_role(auth.uid(), 'admin'::public.app_role) AND coalesce(auth.jwt()->>'aal', '') = 'aal2')) THEN
    RAISE EXCEPTION 'Só o gestor, ou o administrador com segundo fator, tira ou devolve cliente da carteira' USING ERRCODE = '42501';
  END IF;

  IF p_acao = 'devolver' THEN
    SELECT * INTO v_antes FROM public.carteira_receita_decisoes d WHERE d.customer_id = c.id ORDER BY d.decidido_em DESC LIMIT 1;
    IF v_antes.acao IS DISTINCT FROM 'sair' OR c.vendedor_id IS NOT NULL THEN
      RAISE EXCEPTION 'Este cliente já está com um vendedor, ou não saiu por aqui' USING ERRCODE = '55000';
    END IF;
    SELECT u.name INTO v_nome FROM public.users u WHERE u.id = v_antes.vendedor_id AND u.is_active;
    IF v_nome IS NULL THEN
      RAISE EXCEPTION 'O vendedor que tinha este cliente não está mais ativo: transfira para outro' USING ERRCODE = '55000';
    END IF;
    UPDATE public.customers SET vendedor_id = v_antes.vendedor_id, vendedor_nome = v_nome, data_entrada_carteira = CURRENT_DATE, updated_at = now() WHERE id = c.id;
    INSERT INTO public.customer_ownership_history (customer_id, company_id, vendedor_id, vendedor_nome, data_inicio, registrado_por_id, registrado_por_nome, motivo_entrada, observacoes)
    VALUES (c.id, c.company_id, v_antes.vendedor_id, v_nome, CURRENT_DATE, v_eu, v_meu_nome, 'DEVOLVIDO_RECEITA', v_motivo);
  ELSE
    IF c.vendedor_id IS NULL OR NOT public.fn_receita_com_problema(v_situacao) THEN
      RAISE EXCEPTION 'Este cliente não está na carteira de ninguém, ou já está ativo na Receita' USING ERRCODE = '55000';
    END IF;
    IF p_acao = 'novo_cnpj' AND NOT EXISTS (SELECT 1 FROM public.companies e WHERE e.id = p_nova_empresa_id AND e.id <> c.company_id AND e.deleted_at IS NULL) THEN
      RAISE EXCEPTION 'Escolha a empresa com o CNPJ novo' USING ERRCODE = '22023';
    END IF;
    v_nome := (SELECT u.name FROM public.users u WHERE u.id = c.vendedor_id);
    IF p_acao = 'sair' THEN
      UPDATE public.customer_ownership_history SET data_fim = CURRENT_DATE, motivo_saida = 'SITUACAO_RECEITA', updated_at = now()
       WHERE customer_id = c.id AND data_fim IS NULL;
      UPDATE public.customers SET vendedor_id = NULL, vendedor_nome = NULL, updated_at = now() WHERE id = c.id;
    END IF;
  END IF;

  INSERT INTO public.carteira_receita_decisoes (customer_id, company_id, acao, situacao_rf, vendedor_id, nova_empresa_id, motivo, decidido_por)
  VALUES (c.id, c.company_id, p_acao, v_situacao, coalesce(c.vendedor_id, v_antes.vendedor_id), CASE WHEN p_acao = 'novo_cnpj' THEN p_nova_empresa_id END, v_motivo, auth.uid());
  IF p_acao IN ('sair', 'devolver') THEN
    INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, vendedor_nome, executado_por_id, executado_por_nome, motivo, observacoes, dados_extras)
    VALUES (c.id, c.company_id, CASE p_acao WHEN 'sair' THEN 'SAIU_DA_CARTEIRA' ELSE 'VOLTOU_A_CARTEIRA' END, CURRENT_DATE, coalesce(c.vendedor_id, v_antes.vendedor_id), v_nome,
      v_eu, v_meu_nome, 'SITUACAO_RECEITA', v_motivo, jsonb_build_object('situacao_rf', v_situacao));
  END IF;
  RETURN jsonb_build_object('status', 'success', 'acao', p_acao);
END;
$fn$;

CREATE OR REPLACE FUNCTION public.carteira_avisar_receita()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $fn$
DECLARE
  v_desde date;
  v_novos integer := 0;
  v_avisos integer := 0;
  v_n integer;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role' USING ERRCODE = 'insufficient_privilege';
  END IF;
  SELECT nullif(btrim(g.valor), '')::date INTO v_desde FROM public.config_regras_negocio g WHERE g.chave = 'CARTEIRA_AVISO_RECEITA_DESDE';
  IF v_desde IS NULL OR v_desde > (now() AT TIME ZONE 'America/Sao_Paulo')::date THEN
    RETURN jsonb_build_object('status', 'desligado', 'comeca_em', v_desde);
  END IF;

  DROP TABLE IF EXISTS pg_temp._receita_novos;
  CREATE TEMP TABLE _receita_novos ON COMMIT DROP AS SELECT null::integer AS vendedor_id WHERE false;

  WITH novos AS (
    INSERT INTO public.carteira_alertas (customer_id, company_id, vendedor_id, tipo, marco, referencia)
    SELECT c.id, c.company_id, c.vendedor_id, 'RECEITA', 0, coalesce(co.situacao_rf_data::date, DATE '1900-01-01')
      FROM public.customers c JOIN public.companies co ON co.id = c.company_id
     WHERE c.deleted_at IS NULL AND co.deleted_at IS NULL AND c.vendedor_id IS NOT NULL AND public.fn_receita_com_problema(co.situacao_rf)
       AND NOT EXISTS (SELECT 1 FROM public.carteira_receita_decisoes d WHERE d.customer_id = c.id AND upper(d.situacao_rf) = upper(co.situacao_rf::text))
    ON CONFLICT ON CONSTRAINT carteira_alertas_unico DO NOTHING
    RETURNING vendedor_id
  )
  INSERT INTO _receita_novos SELECT n.vendedor_id FROM novos n;
  GET DIAGNOSTICS v_novos = ROW_COUNT;

  IF v_novos > 0 THEN
    INSERT INTO public.notifications (user_id, title, message, type, entity_type, action_url)
    SELECT p.id, 'Carteira: clientes com problema na Receita',
           count(*) || ' cliente(s) da sua carteira n?o est?o ativos na Receita. Veja se a empresa trocou de CNPJ antes de vender.', 'action_required', 'carteira', '/minha-carteira#receita'
      FROM _receita_novos n JOIN public.profiles p ON p.bitrix_user_id = n.vendedor_id AND p.is_active
     GROUP BY p.id;
    GET DIAGNOSTICS v_avisos = ROW_COUNT;
  END IF;
  -- Um resumo por gestor. Sem ningu?m com o papel de gestor, vai para o administrador.
  INSERT INTO public.notifications (user_id, title, message, type, entity_type, action_url)
  SELECT g.user_id, 'Carteiras: clientes com problema na Receita',
         v_novos || ' cliente(s) das carteiras n?o est?o ativos na Receita. Tirar da carteira ? decis?o sua.', 'action_required', 'carteira', '/minha-carteira#receita'
    FROM (SELECT DISTINCT r.user_id FROM public.user_roles r WHERE r.role::text = CASE WHEN EXISTS (SELECT 1 FROM public.user_roles m WHERE m.role::text = 'manager') THEN 'manager' ELSE 'admin' END) g
   WHERE v_novos > 0;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN jsonb_build_object('status', 'success', 'clientes_novos', v_novos, 'avisos', v_avisos + v_n);
END;
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_receita_com_problema(text)', 'fn_carteira_receita_cliente(uuid)', 'carteira_avisar_receita()', 'carteira_receita_listar(boolean, integer, integer)',
    'carteira_receita_cnpj_novo(uuid)', 'carteira_receita_decidir(uuid, text, text, uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
  FOREACH f IN ARRAY ARRAY['carteira_receita_listar(boolean, integer, integer)', 'carteira_receita_cnpj_novo(uuid)', 'carteira_receita_decidir(uuid, text, text, uuid)'] LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated', f);
  END LOOP;
END $acl$;

DO $cron$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.schedule('singu-carteira-receita', '50 7 * * *', 'SELECT public.carteira_avisar_receita()');
  END IF;
END $cron$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; as decisões ficam):
-- SELECT cron.unschedule('singu-carteira-receita');
-- DROP FUNCTION IF EXISTS public.carteira_avisar_receita(), public.carteira_receita_decidir(uuid, text, text, uuid),
--   public.carteira_receita_cnpj_novo(uuid), public.carteira_receita_listar(boolean, integer, integer), public.fn_carteira_receita_cliente(uuid);
-- (carteira_minha_listar: recriar sem os filtros RECEITA e SEM_CNPJ, a partir da 20261207181000, e só então apagar fn_receita_com_problema.)
