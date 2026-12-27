-- Entrada de leads sem o Bitrix (E287): o que o site, o WhatsApp e o telefone captam vira lead no Singu.
--
-- Antes: `lead.captado` chegava pelo barramento e ficava sem tratador. A tabela leads só tinha o que veio do
-- Bitrix, e lead sem dono não aparecia para ninguém.
--
-- O que faz (regras RN-06, RN-16 e RN-20 do manual do ecossistema):
--   1. lead_entradas: por onde o lead entrou, em que passo da distribuição está e o prazo. Uma linha por lead.
--   2. Tratador de `lead.captado`: acha o contato pelo e-mail ou celular; não achou, abre cadastro pendente com
--      o que veio, sem criar empresa. O mesmo lead_captado_id não entra duas vezes. O formulário é público: nada do
--      que a pessoa digitou altera o cadastro, troca o dono de um cliente ou prova quem ela é. O que não bate vira
--      aviso. Telefone fixo diz a empresa, não a pessoa; cadastro pendente é reaproveitado, mas não vale como prova.
--   3. Quem atende: vendedor da carteira (ou vendedor dono do contato). Sem vendedor, ou com vendedor sem acesso
--      ao sistema, o lead vai para a fila do gestor. Nenhuma distribuição automática.
--   4. Gestor distribui à mão ou faz a triagem (fornecedor, cliente, sem qualidade); administrador também, com segundo
--      fator. Prazo de 1 hora útil para distribuir e para o primeiro contato. Lead distribuído e parado 15 dias volta à
--      fila, com alerta no 10º. Quem recebe vê do contato só nome, cargo, empresa e contato comercial.
--   5. Publica `lead.criado` com o lead_captado_id. Só ids e o nome da empresa.
--   6. Quem pede para não receber mensagem fica marcado no contato (contato_nao_contatar), com data e origem. Contato que
--      já existia só vale depois que uma pessoa confirma: o formulário é público. Quem envia pergunta a fn_contato_nao_contatar.
--
-- Hora útil: seg a sex, 8h às 18h de São Paulo. Feriado conta como dia útil até o Singu receber o calendário do DP.
-- Não aplica distribuição a nenhum lead antigo do Bitrix: sem linha em lead_entradas, nada aqui mexe nele.

-- Espera no máximo 5 s por trava: melhor falhar e repetir do que parar a fila do banco. Volta ao padrão no fim.
SET lock_timeout TO '5s';

-- ── 1. entrada do lead ──
CREATE TABLE IF NOT EXISTS public.lead_entradas (
  -- RESTRICT: lead que entrou por aqui não se apaga.
  lead_id uuid PRIMARY KEY REFERENCES public.leads(id) ON DELETE RESTRICT,
  origem_sistema text NOT NULL CONSTRAINT lead_entradas_origem_valida
    CHECK (origem_sistema IN ('zapp', 'hello', 'site', 'site_premium', 'fuxico', 'lux')),
  lead_captado_id text NOT NULL,
  canal text NOT NULL CONSTRAINT lead_entradas_canal_valido
    CHECK (canal IN ('whatsapp', 'telefone', 'email', 'formulario', 'rede_social', 'indicacao')),
  captado_em timestamptz NOT NULL,
  evento_id uuid,
  cidade text,
  uf text,
  aceita_contato boolean,
  achado_por text CONSTRAINT lead_entradas_achado_valido
    CHECK (achado_por IN ('id', 'email_e_telefone', 'email', 'telefone')),
  divergencias text[] NOT NULL DEFAULT '{}',
  criterio text CONSTRAINT lead_entradas_criterio_valido CHECK (criterio IN ('carteira', 'contato', 'gestor')),
  vendedor_nome text,
  na_fila_desde timestamptz,
  motivo_fila text CONSTRAINT lead_entradas_motivo_valido
    CHECK (motivo_fila IN ('sem_vendedor', 'vendedor_sem_acesso', 'cadastro_repetido', 'empresa_reprovada', 'parado_15_dias')),
  distribuido_em timestamptz,
  distribuido_por uuid,
  prazo_em timestamptz,
  prazo_estourado_em timestamptz,
  ultima_acao_em timestamptz,
  alerta_parado_em timestamptz,
  triagem text CONSTRAINT lead_entradas_triagem_valida CHECK (triagem IN ('cliente', 'fornecedor', 'sem_qualidade')),
  triado_em timestamptz,
  triado_por uuid,
  publicado_em timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT lead_entradas_captado_unico UNIQUE (origem_sistema, lead_captado_id),
  CONSTRAINT lead_entradas_fila_tem_motivo CHECK ((na_fila_desde IS NULL) = (motivo_fila IS NULL))
);
COMMENT ON TABLE public.lead_entradas IS
  'Lead que entrou pelo barramento (lead.captado): origem, fila do gestor, vendedor, prazo e triagem. Só o banco escreve.';
CREATE INDEX IF NOT EXISTS idx_lead_entradas_fila ON public.lead_entradas (na_fila_desde) WHERE na_fila_desde IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_lead_entradas_prazo ON public.lead_entradas (prazo_em) WHERE prazo_em IS NOT NULL AND prazo_estourado_em IS NULL;
CREATE INDEX IF NOT EXISTS idx_leads_contact ON public.leads (contact_id) WHERE contact_id IS NOT NULL;

ALTER TABLE public.lead_entradas ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.lead_entradas FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.lead_entradas TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.lead_entradas TO service_role;
-- Quem enxerga o lead enxerga a entrada dele.
DROP POLICY IF EXISTS lead_entradas_leitura ON public.lead_entradas;
CREATE POLICY lead_entradas_leitura ON public.lead_entradas FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.leads l WHERE l.id = lead_entradas.lead_id));
DROP POLICY IF EXISTS lead_entradas_servico ON public.lead_entradas;
CREATE POLICY lead_entradas_servico ON public.lead_entradas FOR ALL TO service_role USING (true) WITH CHECK (true);

-- O gestor lê todos os leads (regras.md §2). Sem gestor nomeado, quem exerce é o administrador (DD-33), com segundo fator.
CREATE OR REPLACE FUNCTION public.fn_leads_cuida_da_fila()
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT coalesce(public.has_role(auth.uid(), 'manager'::public.app_role)
    OR (public.has_role(auth.uid(), 'admin'::public.app_role) AND auth.jwt()->>'aal' = 'aal2'), false)
$fn$;
REVOKE ALL ON FUNCTION public.fn_leads_cuida_da_fila() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_leads_cuida_da_fila() TO authenticated, service_role;
DROP POLICY IF EXISTS leads_gestor_select ON public.leads;
CREATE POLICY leads_gestor_select ON public.leads FOR SELECT TO authenticated
  USING ((SELECT public.fn_leads_cuida_da_fila()));

-- O id do vendedor no Departamento Pessoal, dono do cadastro de pessoas. Vazio até a carga de lá.
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS dp_colaborador_id text;
CREATE UNIQUE INDEX IF NOT EXISTS uq_users_dp_colaborador ON public.users (dp_colaborador_id) WHERE dp_colaborador_id IS NOT NULL;
COMMENT ON COLUMN public.users.dp_colaborador_id IS 'Id da pessoa no Departamento Pessoal V3. Só a carga de lá preenche.';

-- ── não contatar ──
CREATE TABLE IF NOT EXISTS public.contato_nao_contatar (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  contact_id uuid NOT NULL REFERENCES public.contacts(id) ON DELETE RESTRICT,
  origem text NOT NULL,
  referencia text NOT NULL,
  pedido_em timestamptz NOT NULL,
  situacao text NOT NULL CONSTRAINT contato_nao_contatar_situacao_valida
    CHECK (situacao IN ('a_confirmar', 'valendo', 'nao_procede', 'autorizou_de_novo')),
  decidido_por uuid,
  decidido_em timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT contato_nao_contatar_pedido_unico UNIQUE (origem, referencia)
);
COMMENT ON TABLE public.contato_nao_contatar IS
  'Pedidos para não receber contato comercial, com data e origem. Só "valendo" bloqueia. Mensagem de pedido em andamento continua. Nada se apaga.';
CREATE INDEX IF NOT EXISTS idx_contato_nao_contatar_valendo ON public.contato_nao_contatar (contact_id) WHERE situacao = 'valendo';
ALTER TABLE public.contato_nao_contatar ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contato_nao_contatar FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.contato_nao_contatar TO authenticated;
GRANT UPDATE (situacao) ON TABLE public.contato_nao_contatar TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.contato_nao_contatar TO service_role;
-- Quem enxerga o contato vê e decide o pedido dele (dono, carteira, gestor).
DROP POLICY IF EXISTS contato_nao_contatar_leitura ON public.contato_nao_contatar;
CREATE POLICY contato_nao_contatar_leitura ON public.contato_nao_contatar FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contato_nao_contatar.contact_id));
DROP POLICY IF EXISTS contato_nao_contatar_decisao ON public.contato_nao_contatar;
CREATE POLICY contato_nao_contatar_decisao ON public.contato_nao_contatar FOR UPDATE TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contato_nao_contatar.contact_id))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contato_nao_contatar.contact_id));
DROP POLICY IF EXISTS contato_nao_contatar_servico ON public.contato_nao_contatar;
CREATE POLICY contato_nao_contatar_servico ON public.contato_nao_contatar FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar_carimbo()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  NEW.decidido_por := auth.uid();
  NEW.decidido_em := now();
  RETURN NEW;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_contato_nao_contatar_carimbo ON public.contato_nao_contatar;
CREATE TRIGGER trg_contato_nao_contatar_carimbo BEFORE UPDATE OF situacao ON public.contato_nao_contatar
  FOR EACH ROW WHEN (NEW.situacao IS DISTINCT FROM OLD.situacao) EXECUTE FUNCTION public.fn_contato_nao_contatar_carimbo();

-- Para quem envia mensagem comercial (Multiplix, campanhas): verdadeiro = não enviar.
CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar(p_contact_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$ SELECT EXISTS (SELECT 1 FROM public.contato_nao_contatar n WHERE n.contact_id = p_contact_id AND n.situacao = 'valendo') $fn$;

-- ── 2. apoio ──
CREATE OR REPLACE FUNCTION public.fn_prazo_horas_uteis(p_inicio timestamptz, p_horas numeric)
RETURNS timestamptz
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'pg_catalog'
AS $fn$
DECLARE
  c_fuso constant text := 'America/Sao_Paulo';
  v timestamp := p_inicio AT TIME ZONE c_fuso;
  v_resta interval := p_horas * interval '1 hour';
  v_fecha timestamp;
BEGIN
  IF p_inicio IS NULL OR p_horas IS NULL OR p_horas < 0 OR p_horas > 1000 THEN
    RETURN NULL;
  END IF;
  LOOP
    v_fecha := v::date + time '18:00';
    IF extract(isodow FROM v) > 5 OR v >= v_fecha THEN
      v := (v::date + 1) + time '08:00';
      CONTINUE;
    END IF;
    v := greatest(v, v::date + time '08:00');
    IF v + v_resta <= v_fecha THEN
      RETURN (v + v_resta) AT TIME ZONE c_fuso;
    END IF;
    v_resta := v_resta - (v_fecha - v);
    v := (v::date + 1) + time '08:00';
  END LOOP;
END;
$fn$;
COMMENT ON FUNCTION public.fn_prazo_horas_uteis(timestamptz, numeric) IS
  'Soma horas úteis: seg a sex, 8h às 18h de São Paulo (mesma régua do kit de tarefas). Não conhece feriado: o calendário é do DP.';

-- Quem cuida da fila: gestores ativos; sem nenhum, os administradores ativos.
CREATE OR REPLACE FUNCTION public.fn_leads_gestores()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  WITH g AS (
    SELECT DISTINCT p.id, ur.role FROM public.profiles p JOIN public.user_roles ur ON ur.user_id = p.id
     WHERE p.is_active IS TRUE AND ur.role IN ('manager', 'admin')
  )
  SELECT id FROM g WHERE role = 'manager'
  UNION
  SELECT id FROM g WHERE role = 'admin' AND NOT EXISTS (SELECT 1 FROM g WHERE role = 'manager')
$fn$;

CREATE OR REPLACE FUNCTION public.fn_lead_avisar(p_lead_id uuid, p_para uuid[], p_titulo text, p_texto text)
RETURNS void
LANGUAGE sql
SET search_path TO 'public', 'pg_temp'
AS $fn$
  INSERT INTO public.notifications (user_id, title, message, type, entity_type, entity_id, action_url)
  SELECT DISTINCT u, p_titulo, p_texto, 'action_required', 'lead', p_lead_id,
         '/leads' || CASE WHEN e.na_fila_desde IS NOT NULL THEN '?fila=1' ELSE '' END
    FROM unnest(p_para) u, public.lead_entradas e WHERE u IS NOT NULL AND e.lead_id = p_lead_id
$fn$;

-- De quem é o cliente. A carteira da empresa vence; sem ela, o vendedor que é dono do contato.
CREATE OR REPLACE FUNCTION public.fn_lead_vendedor(p_contato uuid, p_empresa uuid,
  OUT vendedor uuid, OUT nome text, OUT criterio text, OUT motivo text)
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_app integer;
BEGIN
  IF public.fn_empresa_reprovada_ic(p_empresa) THEN
    motivo := 'empresa_reprovada';
    RETURN;
  END IF;
  SELECT coalesce(
    (SELECT c.vendedor_id FROM public.customers c WHERE c.company_id = p_empresa AND c.deleted_at IS NULL),
    (SELECT max(p.vendedor_id) FROM public.carteira_protecoes p WHERE p.company_id = p_empresa AND p.encerrada_em IS NULL))
    INTO v_app;
  IF v_app IS NOT NULL THEN
    SELECT u.name INTO nome FROM public.users u WHERE u.id = v_app;
    SELECT p.id INTO vendedor FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id AND u.is_active IS TRUE
     WHERE p.bitrix_user_id = v_app AND p.is_active IS TRUE ORDER BY p.created_at LIMIT 1;
    IF vendedor IS NULL THEN
      motivo := 'vendedor_sem_acesso';
    ELSE
      criterio := 'carteira';
    END IF;
    RETURN;
  END IF;
  SELECT p.id, coalesce(nullif(btrim(p.full_name), ''), p.email) INTO vendedor, nome
    FROM public.contacts c JOIN public.profiles p ON p.id = c.user_id AND p.is_active IS TRUE
   WHERE c.id = p_contato
     AND EXISTS (SELECT 1 FROM public.users u WHERE u.id = p.bitrix_user_id AND u.is_active IS TRUE AND u.is_vendedor IS TRUE);
  IF vendedor IS NOT NULL THEN
    criterio := 'contato';
  ELSE
    motivo := 'sem_vendedor';
  END IF;
END;
$fn$;

-- `lead.criado`. Cliente com vendedor só sai com o id dele no DP: sem o id, quem recebe entende "sem dono" e manda
-- distribuir um cliente que já tem vendedor. Até lá publicado_em fica vazio e a verificação de prazos tenta de novo.
CREATE OR REPLACE FUNCTION public.fn_lead_publicar(p_lead_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  l public.leads;
  e public.lead_entradas;
  v_dp text;
  v_comprou boolean;
BEGIN
  SELECT * INTO e FROM public.lead_entradas WHERE lead_id = p_lead_id AND publicado_em IS NULL FOR UPDATE;
  IF NOT FOUND THEN
    RETURN false;
  END IF;
  SELECT * INTO l FROM public.leads WHERE id = p_lead_id;
  IF e.criterio IN ('carteira', 'contato') THEN
    SELECT u.dp_colaborador_id INTO v_dp FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id WHERE p.id = l.owner_id;
    IF v_dp IS NULL THEN
      RETURN false;
    END IF;
  END IF;
  SELECT c.ja_comprou IS TRUE OR c.total_pedidos > 0 INTO v_comprou
    FROM public.customers c WHERE c.company_id = l.company_id AND c.deleted_at IS NULL;
  PERFORM public.eventos_publicar('lead.criado', 'singu',
    jsonb_strip_nulls(jsonb_build_object(
      'criado_em', to_char(l.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
      'origem_sistema', e.origem_sistema, 'canal', e.canal, 'cliente_novo', NOT coalesce(v_comprou, false),
      'empresa_nome', nullif(btrim(coalesce((SELECT c.nome_crm FROM public.companies c WHERE c.id = l.company_id), l.empresa_nome)), ''),
      'campanha', nullif(l.campanha, ''))),
    jsonb_strip_nulls(jsonb_build_object(
      'singu_lead_id', l.id::text, 'singu_contato_id', l.contact_id::text, 'singu_empresa_id', l.company_id::text,
      'lead_captado_id', e.lead_captado_id, 'dp_colaborador_id', v_dp)),
    'lead:' || l.id::text || ':criado', 1);
  UPDATE public.lead_entradas SET publicado_em = now() WHERE lead_id = p_lead_id;
  RETURN true;
END;
$fn$;
INSERT INTO public.contratos_produzidos (tipo, versao, dono, chave_negocio)
VALUES ('lead.criado', 1, 'Singu_V2', 'lead:{singu_lead_id}:criado') ON CONFLICT (tipo) DO NOTHING;

-- ── 3. tratador de lead.captado ──
ALTER TABLE public.cadastro_triagem DROP CONSTRAINT IF EXISTS cadastro_triagem_origem_check;
ALTER TABLE public.cadastro_triagem ADD CONSTRAINT cadastro_triagem_origem_check
  CHECK (origem IN ('zapp', 'hello', 'site', 'outro'));

-- Contatos com o e-mail ou o celular informado. Cadastro juntado vale pelo que ficou. Pendentes vêm em separado: nasceram
-- do que alguém digitou, então não provam quem a pessoa é.
CREATE OR REPLACE FUNCTION public.fn_lead_candidatos(p_email text, p_tel text, p_pendentes boolean)
RETURNS TABLE (contato uuid, por_email boolean, por_tel boolean)
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  WITH achados AS (
    SELECT m.contact_id, true AS e, false AS t, false AS exato FROM public.contact_emails m WHERE lower(m.email::text) = p_email
    UNION ALL
    SELECT t.contact_id, false, true, t.numero_normalizado IN (p_tel, '55' || p_tel) FROM public.contact_phones t
     WHERE t.numero_normalizado IN (p_tel, '55' || p_tel)
        OR public.whatsapp_phone_key(t.numero_normalizado::text) = public.whatsapp_phone_key(p_tel)
  ), vivos AS (
    SELECT v.id, a.e, a.t, a.exato FROM achados a JOIN public.contacts c ON c.id = a.contact_id
      LEFT JOIN public.contacts f ON c.deleted_at IS NOT NULL AND f.id = c.duplicate_of AND f.deleted_at IS NULL
      JOIN public.contacts v ON v.id = CASE WHEN c.deleted_at IS NULL THEN c.id ELSE f.id END
     WHERE ('cadastro_pendente' = ANY (coalesce(v.tags, '{}'))) = p_pendentes
  )
  -- número igual vence; sem ele, vale o mesmo número com ou sem o nono dígito
  SELECT v.id, bool_or(v.e), bool_or(v.t) FROM vivos v
   WHERE v.e OR v.exato OR NOT EXISTS (SELECT 1 FROM vivos x WHERE x.exato)
   GROUP BY v.id
$fn$;

CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_lead(p_evento public.evento_inbox)
RETURNS text
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  d jsonb := p_evento.dados;
  v_captado text := nullif(btrim(p_evento.ids->>'lead_captado_id'), '');
  v_sistema text := d->>'origem_sistema';
  v_canal text := d->>'canal';
  v_nome text := nullif(btrim(regexp_replace(d->>'nome', '\s+', ' ', 'g')), '');
  v_empresa_dita text := nullif(btrim(regexp_replace(d->>'empresa', '\s+', ' ', 'g')), '');
  v_email text := lower(btrim(d->>'email'));
  v_tel text := regexp_replace(coalesce(d->>'telefone', ''), '\D', '', 'g');
  v_cnpj text := public.fn_cnpj_chave(d->>'cnpj');
  v_fixo boolean;
  v_celular text;
  v_por_email uuid[];
  v_por_tel uuid[];
  v_dois uuid[];
  v_todos uuid[];
  v_empresas uuid[];
  v_contato uuid;
  v_empresa uuid;
  v_achado text;
  v_repetido boolean := false;
  v_novo boolean := false;
  v_confirmado boolean := false;
  v_diverge text[] := '{}';
  v_responsavel uuid;
  v_funil uuid;
  v_etapa uuid;
  v_dono record;
  v_lead uuid;
  v_quem text;
BEGIN
  IF v_captado IS NULL THEN
    RETURN 'SEM_LEAD_CAPTADO';
  END IF;
  IF v_sistema IS NULL OR v_sistema NOT IN ('zapp', 'hello', 'site', 'site_premium', 'fuxico', 'lux') THEN
    RETURN 'ORIGEM_INVALIDA';
  END IF;
  IF v_canal IS NULL OR v_canal NOT IN ('whatsapp', 'telefone', 'email', 'formulario', 'rede_social', 'indicacao') THEN
    RETURN 'CANAL_INVALIDO';
  END IF;
  -- mesma limpeza das ligações: 55 do país e 0 antes do DDD
  IF length(v_tel) >= 12 AND v_tel LIKE '55%' THEN
    v_tel := substr(v_tel, 3);
  ELSIF length(v_tel) IN (11, 12) AND v_tel LIKE '0%' AND v_tel NOT LIKE '0800%' THEN
    v_tel := substr(v_tel, 2);
  END IF;
  IF length(v_tel) NOT BETWEEN 10 AND 13 THEN v_tel := NULL; END IF;
  v_fixo := coalesce(v_tel ~ '^([0-9]{2}[2-5][0-9]{7}|0?[38]00[0-9]{6,7})$', false);  -- fixo de verdade, 0800 ou 0300
  v_celular := CASE WHEN NOT v_fixo THEN v_tel END;
  IF v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' OR length(v_email) > 255 THEN v_email := NULL; END IF;
  IF length(coalesce(v_cnpj, '')) <> 14 THEN v_cnpj := NULL; END IF;
  IF v_tel IS NULL AND v_email IS NULL AND v_cnpj IS NULL THEN
    RETURN 'SEM_TELEFONE_EMAIL_OU_CNPJ';  -- fica pendente na caixa de entrada, com este motivo
  END IF;

  -- A mesma trava de quem cria contato pelo WhatsApp: a pessoa que chega pelos dois ao mesmo tempo vira um cadastro só.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  IF EXISTS (SELECT 1 FROM public.lead_entradas WHERE origem_sistema = v_sistema AND lead_captado_id = v_captado) THEN
    RETURN 'OK';  -- reentrega ou republicação
  END IF;

  -- 1. Quem é: o id que a porta de entrada já sabe, o e-mail e o celular, só entre os cadastros já conferidos.
  IF coalesce(p_evento.ids->>'singu_contato_id', '') ~ c_uuid THEN
    SELECT id INTO v_contato FROM public.contacts WHERE id = (p_evento.ids->>'singu_contato_id')::uuid AND deleted_at IS NULL;
    v_achado := CASE WHEN v_contato IS NOT NULL THEN 'id' END;
  END IF;
  IF v_contato IS NULL THEN
    SELECT coalesce(array_agg(c.contato) FILTER (WHERE c.por_email), '{}'), coalesce(array_agg(c.contato) FILTER (WHERE c.por_tel), '{}'),
           coalesce(array_agg(c.contato) FILTER (WHERE c.por_email AND c.por_tel), '{}'), coalesce(array_agg(c.contato), '{}')
      INTO v_por_email, v_por_tel, v_dois, v_todos FROM public.fn_lead_candidatos(v_email, v_celular, false) c;
    IF cardinality(v_dois) = 1 THEN
      v_contato := v_dois[1]; v_achado := 'email_e_telefone';
    ELSIF cardinality(v_por_email) = 1 AND cardinality(v_por_tel) = 0 THEN
      v_contato := v_por_email[1]; v_achado := 'email';
    ELSIF cardinality(v_por_email) = 0 AND cardinality(v_por_tel) = 1 THEN
      v_contato := v_por_tel[1]; v_achado := 'telefone';
    ELSE
      -- e-mail de um e celular de outro, ou o mesmo dado em vários cadastros: quem decide é uma pessoa
      v_repetido := cardinality(v_todos) > 0;
    END IF;
  END IF;
  v_confirmado := v_contato IS NOT NULL;

  -- 2. Pedido novo de quem já tem cadastro pendente: usa o mesmo, em vez de abrir outro a cada envio.
  IF NOT v_confirmado THEN
    SELECT p.contato, CASE WHEN p.por_email AND p.por_tel THEN 'email_e_telefone' WHEN p.por_email THEN 'email' ELSE 'telefone' END
      INTO v_contato, v_achado
      FROM public.fn_lead_candidatos(v_email, v_celular, true) p JOIN public.contacts c ON c.id = p.contato
     WHERE CASE WHEN v_repetido THEN p.por_email IS NOT DISTINCT FROM (v_email IS NOT NULL) AND p.por_tel IS NOT DISTINCT FROM (v_celular IS NOT NULL)
                ELSE p.por_email OR v_email IS NULL OR NOT EXISTS (SELECT 1 FROM public.contact_emails m WHERE m.contact_id = p.contato) END
     ORDER BY p.por_email DESC, p.por_tel DESC, c.created_at LIMIT 1;
    IF v_contato IS NULL AND v_fixo AND v_email IS NULL AND NOT v_repetido THEN
      SELECT c.id, 'telefone' INTO v_contato, v_achado FROM public.contact_phones t JOIN public.contacts c ON c.id = t.contact_id AND c.deleted_at IS NULL
       WHERE t.numero_normalizado IN (v_tel, '55' || v_tel) AND 'cadastro_pendente' = ANY (c.tags)
         AND public.fn_nome_chave(concat_ws(' ', c.first_name, c.last_name)) = public.fn_nome_chave(v_nome) ORDER BY c.created_at LIMIT 1;
    END IF;
  END IF;

  -- 3. Empresa: a do contato conferido vence sempre. Para os demais, só uma que já existe: nome digitado não cria nem liga.
  IF v_confirmado THEN
    SELECT c.company_id INTO v_empresa FROM public.contacts c WHERE c.id = v_contato;
  ELSE
    IF v_cnpj IS NOT NULL THEN
      SELECT array_agg(c.id) INTO v_empresas FROM public.companies c WHERE c.deleted_at IS NULL AND public.fn_cnpj_chave(c.cnpj) = v_cnpj;
    END IF;
    IF v_empresas IS NULL AND v_repetido THEN
      SELECT array_agg(DISTINCT c.company_id) INTO v_empresas FROM public.contacts c WHERE c.id = ANY (v_todos)
      HAVING bool_and(c.company_id IS NOT NULL);
    ELSIF v_empresas IS NULL THEN
      -- o fixo e o e-mail da empresa, e o fixo que os contatos dela usam
      SELECT array_agg(DISTINCT c.id) INTO v_empresas FROM public.companies c
       WHERE c.deleted_at IS NULL
         AND (c.id IN (SELECT t.company_id FROM public.company_phones t WHERE t.numero_normalizado IN (v_tel, '55' || v_tel))
              OR c.id IN (SELECT m.company_id FROM public.company_emails m WHERE lower(m.email::text) = v_email)
              OR (v_fixo AND c.id IN (SELECT ct.company_id FROM public.contact_phones t JOIN public.contacts ct ON ct.id = t.contact_id AND ct.deleted_at IS NULL
                    WHERE t.numero_normalizado IN (v_tel, '55' || v_tel) AND NOT 'cadastro_pendente' = ANY (coalesce(ct.tags, '{}')))));
    END IF;
    IF cardinality(v_empresas) = 1 THEN v_empresa := v_empresas[1]; END IF;
    IF v_empresa IS NULL AND v_contato IS NOT NULL THEN SELECT c.company_id INTO v_empresa FROM public.contacts c WHERE c.id = v_contato; END IF;
  END IF;

  -- Ninguém com esses dados: cadastro pendente, na mesma triagem de quem chega pelo WhatsApp e por ligação.
  IF v_contato IS NULL THEN
    SELECT p.id INTO v_responsavel FROM public.profiles p
     WHERE p.is_active IS TRUE
       AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
     ORDER BY p.created_at ASC NULLS LAST LIMIT 1;
    IF v_responsavel IS NULL THEN
      RETURN 'SEM_RESPONSAVEL_ATIVO';
    END IF;
    INSERT INTO public.contacts (user_id, company_id, first_name, last_name, tags, notes, relationship_score)
    VALUES (v_responsavel, v_empresa,
      -- o cadastro aceita até 100 letras no nome inteiro (nome_tratamento); o lead guarda o que veio
      coalesce(split_part(left(v_nome, 100), ' ', 1), 'Contato sem nome'),
      coalesce(btrim(substr(left(v_nome, 100), length(split_part(left(v_nome, 100), ' ', 1)) + 2)), ''),
      ARRAY['cadastro_pendente'],
      'Cadastro pendente criado pela entrada de leads (' || v_sistema || ').'
        || coalesce(' Empresa informada: ' || left(v_empresa_dita, 200) || '.', '')
        || coalesce(' Cidade informada: ' || left(btrim(d->>'cidade'), 120) || '.', '')
        || CASE WHEN v_repetido THEN ' O e-mail ou o telefone já aparece em mais de um cadastro: decidir com qual juntar.' ELSE '' END,
      0)
    RETURNING id INTO v_contato;
    v_novo := true;
    IF v_tel IS NOT NULL THEN
      INSERT INTO public.contact_phones (contact_id, numero, numero_normalizado, is_primary, is_verified, fonte, observacao)
      VALUES (v_contato, v_tel, v_tel, true, false, v_sistema, 'Informado na entrada do lead') ON CONFLICT DO NOTHING;
    END IF;
    IF v_email IS NOT NULL THEN
      INSERT INTO public.contact_emails (contact_id, email, is_primary, is_verified, fonte)
      VALUES (v_contato, v_email, true, false, v_sistema) ON CONFLICT DO NOTHING;
    END IF;
    UPDATE public.cadastro_triagem
       SET origem = CASE WHEN v_sistema IN ('site', 'site_premium') THEN 'site' WHEN v_sistema IN ('zapp', 'hello') THEN v_sistema ELSE 'outro' END,
           empresa_citada = left(v_empresa_dita, 160), updated_at = now()
     WHERE contact_id = v_contato;
  ELSE
    -- O formulário é público: quem atende precisa saber o que não bate com o cadastro antes de tratar como o cliente.
    IF v_nome IS NOT NULL AND (SELECT lower(extensions.unaccent(split_part(v_nome, ' ', 1)))
          IS DISTINCT FROM lower(extensions.unaccent(split_part(btrim(coalesce(c.first_name, c.full_name, '')), ' ', 1)))
         FROM public.contacts c WHERE c.id = v_contato) THEN
      v_diverge := array_append(v_diverge, 'nome');
    END IF;
    IF v_tel IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.contact_phones t WHERE t.contact_id = v_contato
          AND (t.numero_normalizado IN (v_tel, '55' || v_tel) OR public.whatsapp_phone_key(t.numero_normalizado::text) = public.whatsapp_phone_key(v_tel)))
       AND NOT (v_fixo AND EXISTS (SELECT 1 FROM public.company_phones t WHERE t.company_id = v_empresa AND t.numero_normalizado IN (v_tel, '55' || v_tel))) THEN
      v_diverge := array_append(v_diverge, 'telefone');
    END IF;
    IF v_email IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.contact_emails m WHERE m.contact_id = v_contato AND lower(m.email::text) = v_email) THEN
      v_diverge := array_append(v_diverge, 'email');
    END IF;
    -- CNPJ digitado não troca a empresa nem o vendedor de um contato conferido: o gestor é avisado e decide.
    IF v_confirmado AND v_cnpj IS NOT NULL AND public.fn_cnpj_chave((SELECT c.cnpj FROM public.companies c WHERE c.id = v_empresa)) IS DISTINCT FROM v_cnpj THEN
      v_diverge := array_append(v_diverge, 'cnpj');
    END IF;
  END IF;

  SELECT * INTO v_dono FROM public.fn_lead_vendedor(CASE WHEN NOT v_novo THEN v_contato END, v_empresa);
  IF v_repetido AND v_dono.motivo = 'sem_vendedor' THEN
    -- Mesmo sem saber qual cadastro é, se todos são do mesmo vendedor, o cliente é dele. Um sem vendedor já leva ao gestor:
    -- senão bastaria digitar o celular de um cliente do vendedor junto com o e-mail de outra pessoa.
    SELECT CASE WHEN bool_and(v.vendedor IS NOT NULL) THEN array_agg(DISTINCT v.vendedor) END INTO v_dois
      FROM public.contacts c, public.fn_lead_vendedor(c.id, c.company_id) v WHERE c.id = ANY (v_todos);
    IF cardinality(v_dois) = 1 THEN
      SELECT v.* INTO v_dono FROM public.contacts c, public.fn_lead_vendedor(c.id, c.company_id) v
       WHERE c.id = ANY (v_todos) ORDER BY v.criterio LIMIT 1;
    ELSE
      v_dono.motivo := 'cadastro_repetido';
    END IF;
  END IF;
  -- O cadastro que nasceu agora já nasce do vendedor, para ele poder completar.
  IF v_novo AND v_dono.vendedor IS NOT NULL THEN
    UPDATE public.contacts SET user_id = v_dono.vendedor WHERE id = v_contato;
  END IF;

  SELECT p.id, s.id INTO v_funil, v_etapa
    FROM public.pipelines p JOIN public.pipeline_stages s ON s.pipeline_id = p.id AND s.is_initial
   WHERE p.is_default AND p.is_active ORDER BY p.ordem, s.ordem LIMIT 1;
  IF v_etapa IS NULL THEN
    RAISE EXCEPTION 'SEM_FUNIL_PADRAO';  -- desfaz o contato criado; o evento fica pendente com este motivo
  END IF;

  INSERT INTO public.leads (pipeline_id, stage_id, status, owner_id, contact_id, company_id, contato_nome, contato_email,
    contato_telefone, empresa_nome, empresa_cnpj, campanha, source_id)
  VALUES (v_funil, v_etapa, 'novo', v_dono.vendedor, v_contato, v_empresa, left(v_nome, 255), left(btrim(d->>'email'), 255),
    left(btrim(d->>'telefone'), 50), left(v_empresa_dita, 255), v_cnpj, left(nullif(btrim(d->>'campanha'), ''), 255),
    (SELECT s.id FROM public.lead_sources s WHERE s.nome = CASE
        WHEN v_canal = 'indicacao' THEN 'Indicação' WHEN v_canal = 'whatsapp' THEN 'WhatsApp'
        WHEN v_sistema IN ('site', 'site_premium') THEN 'Site' END LIMIT 1))
  RETURNING id INTO v_lead;
  INSERT INTO public.lead_entradas (lead_id, origem_sistema, lead_captado_id, canal, captado_em, evento_id, cidade, uf, aceita_contato,
    achado_por, divergencias, criterio, vendedor_nome, na_fila_desde, motivo_fila, distribuido_em, prazo_em)
  VALUES (v_lead, v_sistema, v_captado, v_canal,
    coalesce(nullif(d->>'captado_em', '')::timestamptz, p_evento.ocorrido_em, now()), p_evento.evento_id,
    left(nullif(btrim(d->>'cidade'), ''), 120), CASE WHEN d->>'uf' ~ '^[A-Za-z]{2}$' THEN upper(d->>'uf') END, (d->>'aceita_contato')::boolean,
    v_achado, v_diverge, v_dono.criterio, v_dono.nome,
    CASE WHEN v_dono.vendedor IS NULL THEN now() END, v_dono.motivo,
    CASE WHEN v_dono.vendedor IS NOT NULL THEN now() END, public.fn_prazo_horas_uteis(now(), 1));

  IF (d->>'aceita_contato')::boolean IS FALSE THEN
    INSERT INTO public.contato_nao_contatar (contact_id, origem, referencia, pedido_em, situacao)
    VALUES (v_contato, v_sistema, v_captado, coalesce(nullif(d->>'captado_em', '')::timestamptz, p_evento.ocorrido_em, now()),
      CASE WHEN v_confirmado THEN 'a_confirmar' ELSE 'valendo' END)
    ON CONFLICT (origem, referencia) DO NOTHING;
  END IF;

  v_quem := coalesce(v_nome, v_empresa_dita, 'contato sem nome');
  IF v_dono.vendedor IS NOT NULL THEN
    PERFORM public.fn_lead_avisar(v_lead, ARRAY[v_dono.vendedor], 'Lead novo de um cliente seu',
      v_quem || ' entrou em contato. O primeiro retorno é em até 1 hora útil.');
  ELSE
    PERFORM public.fn_lead_avisar(v_lead, ARRAY(SELECT public.fn_leads_gestores()), 'Lead novo para distribuir',
      v_quem || ' está na fila sem vendedor. Distribua em até 1 hora útil.');
  END IF;
  IF 'cnpj' = ANY (v_diverge) THEN
    PERFORM public.fn_lead_avisar(v_lead, ARRAY(SELECT public.fn_leads_gestores()), 'CNPJ diferente do cadastro',
      v_quem || ' digitou um CNPJ que não é o da empresa do cadastro. O lead ' || coalesce('ficou com ' || v_dono.nome, 'está na fila') || '.');
  END IF;
  PERFORM public.fn_lead_publicar(v_lead);
  RETURN 'OK';
END;
$fn$;
COMMENT ON FUNCTION public.fn_evento_inbox_aplicar_lead(public.evento_inbox) IS
  'Tratador de lead.captado: acha ou abre o contato, cria o lead, define o vendedor ou a fila do gestor e publica lead.criado.';

-- Mesmo corpo de 20261226190000 + o desvio de lead.captado.
CREATE OR REPLACE FUNCTION public.eventos_tratador_do_sistema(p_evento_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_evento public.evento_inbox;
  v_resultado text;
BEGIN
  SELECT * INTO v_evento FROM public.evento_inbox e WHERE e.evento_id = p_evento_id;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;
  IF v_evento.tipo = 'lead.captado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_lead(v_evento);
  ELSE
    v_resultado := public.fn_evento_inbox_aplicar(v_evento);
  END IF;
  IF v_resultado IS DISTINCT FROM 'OK' AND v_resultado IS DISTINCT FROM 'IGNORADO' THEN
    RAISE EXCEPTION '%', coalesce(v_resultado, 'SEM_RESULTADO');
  END IF;
  -- IGNORADO em tipo que o Singu conhece e decisao da regra (ligacao de ramal); em tipo que ele nao
  -- conhece, e aviso sem quem trate: fica visivel ate alguem tratar (kit 0.23.0).
  IF v_resultado = 'IGNORADO' AND v_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida',
       'pagamento.efetuado', 'ocorrencia.aberta', 'ligacao.registrada', 'kit.rota.teste') THEN
    RETURN jsonb_build_object('resultado', v_resultado, 'sem_tratador', true);
  END IF;
  RETURN jsonb_build_object('resultado', v_resultado);
END;
$fn$;

-- Mesmo corpo de 20261226190000 + lead.captado na lista.
CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
RETURNS TABLE (evento_id uuid, tipo text, resultado text)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $fn$
DECLARE
  r record;
  v_ret jsonb;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT e.evento_id AS id, e.tipo AS t FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta',
                      'ligacao.registrada', 'lead.captado')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    v_ret := public.evento_inbox_processar(r.id, NULL);
    evento_id := r.id; tipo := r.t;
    resultado := coalesce(v_ret->>'resultado',
                          (SELECT x.erro FROM public.evento_inbox_erros x WHERE x.evento_id = r.id AND x.resolvido_em IS NULL),
                          'OK');
    RETURN NEXT;
  END LOOP;
END;
$fn$;

-- ── 4. distribuição e triagem ──
-- Quem recebeu o lead vê do contato o mesmo que o vendedor da segunda empresa (empresa_contatos_vinculados,
-- 20261226200000): nome, cargo, empresa, telefone e e-mail comerciais. CPF, família, anotações e perfil não saem por aqui,
-- e o lead não abre a linha do contato nem o que depende dela. Celular só depois de confirmado como da empresa.
CREATE OR REPLACE FUNCTION public.lead_contato(p_lead_id uuid)
RETURNS TABLE (nome text, cargo text, empresa text, telefone text, email text)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT btrim(concat_ws(' ', ct.first_name, ct.last_name)), ct.role_title, emp.nome_crm,
         (SELECT p.numero FROM public.contact_phones p
           WHERE p.contact_id = ct.id AND coalesce(p.phone_type::text, '') NOT IN ('celular_pessoal', 'invalido')
             AND (p.numero_da_empresa OR (p.phone_type::text = 'fixo_comercial' AND p.numero_normalizado ~ '^([0-9]{2}[2-5][0-9]{7}|0?[38]00[0-9]{6,7})$'))
           ORDER BY p.is_primary DESC NULLS LAST, p.created_at, p.id LIMIT 1)::text,
         (SELECT m.email FROM public.contact_emails m
           WHERE m.contact_id = ct.id AND m.email_type::text IN ('corporativo', 'comercial', 'compras', 'financeiro', 'marketing', 'nfe')
           ORDER BY m.is_primary DESC NULLS LAST, m.created_at, m.id LIMIT 1)::text
    FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id
    JOIN public.contacts ct ON ct.id = l.contact_id AND ct.deleted_at IS NULL
    LEFT JOIN public.companies emp ON emp.id = ct.company_id AND emp.deleted_at IS NULL
   WHERE l.id = p_lead_id AND l.deleted_at IS NULL AND l.status IS DISTINCT FROM 'desqualificado'
     AND l.owner_id = auth.uid() AND NOT public.fn_empresa_reprovada_ic(ct.company_id)
$fn$;
COMMENT ON FUNCTION public.lead_contato(uuid) IS
  'Contato do lead para quem o recebeu: só nome, cargo, empresa e contato comercial. Única porta que o lead abre.';

-- Devolve ao responsável padrão o cadastro pendente que tinha ido com o lead.
CREATE OR REPLACE FUNCTION public.fn_lead_voltar_para_fila(p_lead_id uuid, p_motivo text)
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_vendedor uuid;
  v_contato uuid;
BEGIN
  SELECT owner_id, contact_id INTO v_vendedor, v_contato FROM public.leads WHERE id = p_lead_id;
  UPDATE public.lead_entradas SET na_fila_desde = now(), motivo_fila = p_motivo, criterio = NULL, vendedor_nome = NULL,
         distribuido_em = NULL, distribuido_por = NULL, ultima_acao_em = NULL, alerta_parado_em = NULL,
         prazo_em = public.fn_prazo_horas_uteis(now(), 1), prazo_estourado_em = NULL
   WHERE lead_id = p_lead_id;
  UPDATE public.leads SET owner_id = NULL, status = 'novo', motivo_desqualificacao = NULL, updated_at = now() WHERE id = p_lead_id;
  UPDATE public.contacts c SET user_id = (SELECT p.id FROM public.profiles p WHERE p.is_active IS TRUE
           AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
         ORDER BY p.created_at ASC NULLS LAST LIMIT 1)
   WHERE c.id = v_contato AND c.user_id = v_vendedor AND 'cadastro_pendente' = ANY (c.tags);
END;
$fn$;

CREATE OR REPLACE FUNCTION public.fn_lead_exigir_gestor()
RETURNS void
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF NOT public.fn_leads_cuida_da_fila() THEN
    RAISE EXCEPTION 'Só o gestor comercial, ou o administrador com segundo fator, distribui lead' USING ERRCODE = '42501';
  END IF;
END;
$fn$;

-- Só quem tem ficha da equipe ligada ao login, ativa e de vendedor: papel no sistema sem ficha não recebe lead.
CREATE OR REPLACE FUNCTION public.lead_vendedores()
RETURNS TABLE (id uuid, nome text)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  RETURN QUERY
    SELECT p.id, coalesce(nullif(btrim(p.full_name), ''), u.name, p.email)
      FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id
     WHERE p.is_active IS TRUE AND u.is_active IS TRUE AND u.is_vendedor IS TRUE
     ORDER BY 2;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.lead_distribuir(p_lead_id uuid, p_vendedor uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  e public.lead_entradas;
  l public.leads;
  v_nome text;
  v_empresa uuid;
  v_dono record;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  SELECT * INTO e FROM public.lead_entradas WHERE lead_id = p_lead_id FOR UPDATE;
  SELECT * INTO l FROM public.leads WHERE id = p_lead_id AND deleted_at IS NULL;
  IF e.lead_id IS NULL OR l.id IS NULL THEN
    RAISE EXCEPTION 'Lead não encontrado' USING ERRCODE = 'P0002';
  END IF;
  IF e.criterio IN ('carteira', 'contato') THEN
    RAISE EXCEPTION 'Este cliente já é de %. Troca de vendedor é feita na carteira.', coalesce(e.vendedor_nome, 'um vendedor') USING ERRCODE = '22023';
  END IF;
  IF l.status IN ('desqualificado', 'convertido') THEN
    RAISE EXCEPTION 'Este lead já foi encerrado' USING ERRCODE = '22023';
  END IF;
  -- Entre a entrada e a entrega o cadastro pode ter sido completado: vale a carteira de agora, não a de quando chegou.
  v_empresa := coalesce((SELECT c.company_id FROM public.contacts c WHERE c.id = l.contact_id AND c.deleted_at IS NULL), l.company_id);
  SELECT * INTO v_dono FROM public.fn_lead_vendedor(l.contact_id, v_empresa);
  IF v_dono.criterio = 'carteira' AND v_dono.vendedor IS DISTINCT FROM p_vendedor THEN
    RAISE EXCEPTION 'Este cliente está na carteira de %: entregue a ele, ou troque o vendedor na carteira.', coalesce(v_dono.nome, 'outro vendedor') USING ERRCODE = '22023';
  END IF;
  IF public.fn_empresa_reprovada_ic(v_empresa) THEN
    RAISE EXCEPTION 'A empresa está reprovada pela inteligência comercial: revise lá antes de distribuir' USING ERRCODE = '22023';
  END IF;
  SELECT v.nome INTO v_nome FROM public.lead_vendedores() v WHERE v.id = p_vendedor;
  IF v_nome IS NULL THEN
    RAISE EXCEPTION 'Escolha um vendedor ativo' USING ERRCODE = '22023';
  END IF;

  UPDATE public.lead_entradas SET criterio = 'gestor', vendedor_nome = v_nome, na_fila_desde = NULL, motivo_fila = NULL,
         distribuido_em = now(), distribuido_por = auth.uid(), ultima_acao_em = NULL, alerta_parado_em = NULL,
         prazo_em = public.fn_prazo_horas_uteis(now(), 1), prazo_estourado_em = NULL,
         triagem = coalesce(triagem, 'cliente'), triado_em = coalesce(triado_em, now()), triado_por = coalesce(triado_por, auth.uid())
   WHERE lead_id = p_lead_id;
  UPDATE public.leads SET owner_id = p_vendedor, company_id = v_empresa, status = 'novo', updated_at = now() WHERE id = p_lead_id;
  -- Cadastro ainda pendente vai junto, para o vendedor poder completar. Contato que já era de alguém não troca de dono.
  UPDATE public.contacts c SET user_id = p_vendedor
   WHERE c.id = l.contact_id AND c.deleted_at IS NULL AND 'cadastro_pendente' = ANY (c.tags)
     AND (c.user_id IS NOT DISTINCT FROM l.owner_id
          OR EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = c.user_id AND ur.role = 'admin'));
  PERFORM public.fn_lead_avisar(p_lead_id, ARRAY[p_vendedor], 'Você recebeu um lead',
    coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') || ' é seu. O primeiro retorno é em até 1 hora útil.');
END;
$fn$;

CREATE OR REPLACE FUNCTION public.lead_triar(p_lead_id uuid, p_destino text, p_motivo text DEFAULT NULL)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  l public.leads;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  IF p_destino IS NULL OR p_destino NOT IN ('cliente', 'fornecedor', 'sem_qualidade') THEN
    RAISE EXCEPTION 'Destino inválido' USING ERRCODE = '22023';
  END IF;
  IF p_destino = 'sem_qualidade' AND nullif(btrim(p_motivo), '') IS NULL THEN
    RAISE EXCEPTION 'Diga o motivo de descartar o lead' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM public.lead_entradas WHERE lead_id = p_lead_id FOR UPDATE;
  SELECT * INTO l FROM public.leads WHERE id = p_lead_id AND deleted_at IS NULL;
  IF l.id IS NULL OR NOT EXISTS (SELECT 1 FROM public.lead_entradas WHERE lead_id = p_lead_id) THEN
    RAISE EXCEPTION 'Lead não encontrado' USING ERRCODE = 'P0002';
  END IF;
  IF l.owner_id IS NOT NULL THEN
    RAISE EXCEPTION 'Este lead já está com um vendedor' USING ERRCODE = '22023';
  END IF;

  IF p_destino = 'cliente' THEN
    -- Também desfaz uma triagem errada: o lead encerrado volta para a fila.
    IF l.status = 'desqualificado' THEN PERFORM public.fn_lead_voltar_para_fila(p_lead_id, 'sem_vendedor'); END IF;
  ELSE
    UPDATE public.lead_entradas SET na_fila_desde = NULL, motivo_fila = NULL, prazo_em = NULL, prazo_estourado_em = NULL WHERE lead_id = p_lead_id;
    UPDATE public.leads SET status = 'desqualificado', updated_at = now(),
           motivo_desqualificacao = CASE p_destino WHEN 'fornecedor' THEN 'Fornecedor: segue em Cadastro, Pendências' ELSE 'Cliente potencial sem qualidade' END
             || coalesce(': ' || left(nullif(btrim(p_motivo), ''), 300), '')
     WHERE id = p_lead_id;
  END IF;
  UPDATE public.lead_entradas SET triagem = p_destino, triado_em = now(), triado_por = auth.uid() WHERE lead_id = p_lead_id;
  UPDATE public.cadastro_triagem SET status = 'sugerido', papel = p_destino, confianca = 'alta', metodo = 'gestor na fila de leads', updated_at = now()
   WHERE contact_id = l.contact_id AND status IN ('aguardando', 'sugerido') AND p_destino IN ('cliente', 'fornecedor');
END;
$fn$;

-- O vendedor agiu (mudou o status): cumpre o prazo do primeiro contato e recomeça a contagem dos 15 dias.
CREATE OR REPLACE FUNCTION public.fn_lead_acao_do_vendedor()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  UPDATE public.lead_entradas SET ultima_acao_em = now(), prazo_em = NULL, alerta_parado_em = NULL WHERE lead_id = NEW.id;
  IF FOUND AND NEW.data_primeiro_contato IS NULL AND NEW.status IS DISTINCT FROM 'desqualificado' THEN
    UPDATE public.leads SET data_primeiro_contato = now() WHERE id = NEW.id;
  END IF;
  RETURN NULL;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_leads_acao_do_vendedor ON public.leads;
CREATE TRIGGER trg_leads_acao_do_vendedor AFTER UPDATE OF status ON public.leads
  FOR EACH ROW WHEN (NEW.owner_id IS NOT NULL AND NEW.status IS DISTINCT FROM OLD.status AND NEW.status IS DISTINCT FROM 'novo')
  EXECUTE FUNCTION public.fn_lead_acao_do_vendedor();

-- Pela tela, quem atende não passa adiante nem arquiva o lead que entrou por aqui, e só o liga a contato que já enxerga
-- (lead_contato mostra o contato do lead: sem esta conferência, mostraria o de qualquer um).
CREATE OR REPLACE FUNCTION public.fn_leads_guarda_entrada()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF current_user <> 'authenticated' OR NOT EXISTS (SELECT 1 FROM public.lead_entradas e WHERE e.lead_id = OLD.id) THEN
    RETURN NEW;
  END IF;
  IF NEW.owner_id IS DISTINCT FROM OLD.owner_id OR NEW.created_by_id IS DISTINCT FROM OLD.created_by_id THEN
    RAISE EXCEPTION 'A troca de vendedor deste lead é feita pelo gestor, na fila de leads' USING ERRCODE = '42501';
  END IF;
  IF NEW.deleted_at IS DISTINCT FROM OLD.deleted_at THEN
    RAISE EXCEPTION 'Lead não se apaga: marque como desqualificado, com o motivo' USING ERRCODE = '42501';
  END IF;
  IF NEW.contact_id IS DISTINCT FROM OLD.contact_id AND NOT EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = NEW.contact_id) THEN
    RAISE EXCEPTION 'Contato não encontrado' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$fn$;
DROP TRIGGER IF EXISTS trg_leads_guarda_entrada ON public.leads;
CREATE TRIGGER trg_leads_guarda_entrada BEFORE UPDATE OF owner_id, created_by_id, deleted_at, contact_id ON public.leads
  FOR EACH ROW EXECUTE FUNCTION public.fn_leads_guarda_entrada();

-- ── 5. prazos ──
-- A última vez que o lado de cá agiu: mudou o status, falou com o contato ou registrou uma ligação ou reunião com ele.
-- Mensagem do cliente não conta, nem ligação perdida, nem registro que o sistema cria sozinho.
CREATE OR REPLACE FUNCTION public.fn_lead_ultima_acao(p_lead_id uuid)
RETURNS timestamptz
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT greatest(e.distribuido_em, e.ultima_acao_em, (
    SELECT max(i.data_interacao) FROM public.interactions i
     WHERE i.contact_id = l.contact_id AND i.data_interacao BETWEEN e.distribuido_em AND now()
       AND i.type <> 'system' AND coalesce(i.source_system, '') !~ '(_derived$|^crm_events$|^email_system$)'
       AND (i.direction = 'outbound' OR (i.type IN ('call', 'meeting') AND coalesce(i.metadata->>'desfecho', 'completed') = 'completed'))))
    FROM public.lead_entradas e JOIN public.leads l ON l.id = e.lead_id WHERE e.lead_id = p_lead_id
$fn$;

CREATE OR REPLACE FUNCTION public.leads_verificar_prazos()
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  r record;
  v_gestores uuid[] := ARRAY(SELECT public.fn_leads_gestores());
  v_atrasados integer := 0;
  v_alertas integer := 0;
  v_devolvidos integer := 0;
  v_publicados integer := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Quem já falou com o cliente cumpriu o primeiro contato, mesmo sem mexer no status do lead.
  FOR r IN
    SELECT e.lead_id, a.em FROM public.lead_entradas e CROSS JOIN LATERAL (SELECT public.fn_lead_ultima_acao(e.lead_id) AS em) a
     WHERE e.prazo_em IS NOT NULL AND e.na_fila_desde IS NULL AND a.em > e.distribuido_em FOR UPDATE OF e SKIP LOCKED
  LOOP
    UPDATE public.lead_entradas SET prazo_em = NULL, ultima_acao_em = r.em WHERE lead_id = r.lead_id;
    UPDATE public.leads SET data_primeiro_contato = coalesce(data_primeiro_contato, r.em) WHERE id = r.lead_id;
  END LOOP;

  FOR r IN
    SELECT e.lead_id, e.na_fila_desde, e.vendedor_nome, coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') AS quem
      FROM public.lead_entradas e JOIN public.leads l ON l.id = e.lead_id AND l.deleted_at IS NULL
     WHERE e.prazo_em < now() AND e.prazo_estourado_em IS NULL FOR UPDATE OF e SKIP LOCKED
  LOOP
    UPDATE public.lead_entradas SET prazo_estourado_em = now() WHERE lead_id = r.lead_id;
    PERFORM public.fn_lead_avisar(r.lead_id, v_gestores,
      CASE WHEN r.na_fila_desde IS NULL THEN 'Lead sem primeiro contato' ELSE 'Lead esperando distribuição' END,
      r.quem || CASE WHEN r.na_fila_desde IS NULL THEN ': passou de 1 hora útil sem retorno de ' || coalesce(r.vendedor_nome, 'vendedor') || '.'
                     ELSE ': passou de 1 hora útil na fila.' END);
    v_atrasados := v_atrasados + 1;
  END LOOP;

  -- Parado = o lado de cá não agiu desde então. Agiu e parou de novo: o alerta do 10º dia sai outra vez.
  FOR r IN
    SELECT e.lead_id, e.criterio, e.vendedor_nome, e.alerta_parado_em, l.owner_id, p.parado_desde,
           coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') AS quem
      FROM public.lead_entradas e JOIN public.leads l ON l.id = e.lead_id AND l.deleted_at IS NULL
      CROSS JOIN LATERAL (SELECT public.fn_lead_ultima_acao(e.lead_id) AS parado_desde) p
     WHERE e.distribuido_em < now() - interval '10 days' AND l.status NOT IN ('desqualificado', 'convertido')
       AND p.parado_desde < now() - interval '10 days' FOR UPDATE OF e SKIP LOCKED
  LOOP
    IF r.criterio = 'gestor' AND r.parado_desde < now() - interval '15 days' THEN
      PERFORM public.fn_lead_voltar_para_fila(r.lead_id, 'parado_15_dias');
      PERFORM public.fn_lead_avisar(r.lead_id, v_gestores || r.owner_id, 'Lead voltou para a fila',
        r.quem || ': 15 dias sem ação de ' || coalesce(r.vendedor_nome, 'vendedor') || '.');
      v_devolvidos := v_devolvidos + 1;
    ELSIF r.alerta_parado_em IS NULL OR r.alerta_parado_em < r.parado_desde THEN
      -- Cliente da carteira não troca de vendedor por prazo: fica o alerta para ele e para o gestor.
      UPDATE public.lead_entradas SET alerta_parado_em = now() WHERE lead_id = r.lead_id;
      PERFORM public.fn_lead_avisar(r.lead_id, v_gestores || r.owner_id, 'Lead parado há 10 dias',
        r.quem || CASE WHEN r.criterio = 'gestor' THEN ': sem ação até o 15º dia, volta para a fila do gestor.' ELSE ': cliente da carteira de ' || coalesce(r.vendedor_nome, 'vendedor') || '.' END);
      v_alertas := v_alertas + 1;
    END IF;
  END LOOP;

  FOR r IN SELECT e.lead_id FROM public.lead_entradas e WHERE e.publicado_em IS NULL LOOP
    v_publicados := v_publicados + public.fn_lead_publicar(r.lead_id)::int;
  END LOOP;
  RETURN jsonb_build_object('atrasados', v_atrasados, 'alertas', v_alertas, 'devolvidos', v_devolvidos, 'publicados', v_publicados);
END;
$fn$;

-- A cada 15 minutos no expediente (11h às 21h UTC = 8h às 18h de São Paulo).
DO $cron$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.schedule('singu-leads-prazos', '*/15 11-21 * * 1-5', 'SELECT public.leads_verificar_prazos();');
  END IF;
END $cron$;

-- ── 6. leitura para a tela ──
-- Mesmas colunas de antes, na mesma ordem; as novas entram no fim.
CREATE OR REPLACE VIEW public.vw_leads_full WITH (security_invoker = true) AS
SELECT l.id, l.codigo, l.pipeline_id, l.stage_id, l.status, l.company_id, l.contact_id, l.empresa_nome, l.empresa_cnpj,
       l.contato_nome, l.contato_email, l.contato_telefone, l.contato_cargo, l.source_id, l.campanha, l.utm_source,
       l.utm_medium, l.utm_campaign, l.temperatura, l.score, l.prioridade, l.valor_estimado, l.owner_id, l.created_by_id,
       l.data_primeiro_contato, l.data_ultimo_contato, l.data_qualificacao, l.data_conversao, l.sla_expira_em, l.sla_status,
       l.interesse, l.observacoes, l.tags_array, l.dados_extras, l.convertido_para_deal_id, l.motivo_desqualificacao,
       l.created_at, l.updated_at, l.deleted_at,
       p.nome AS pipeline_nome, ps.nome AS stage_nome, ps.cor AS stage_cor, ls.nome AS source_nome,
       c.nome_crm AS company_nome, ct.full_name AS contact_nome_vinculado,
       e.origem_sistema, e.lead_captado_id, e.canal, e.captado_em, e.criterio, e.vendedor_nome, e.na_fila_desde, e.motivo_fila,
       e.distribuido_em, e.prazo_em, e.prazo_estourado_em, e.triagem, e.divergencias, e.cidade, e.aceita_contato,
       CASE WHEN e.lead_id IS NOT NULL THEN array_remove(ARRAY[
         CASE WHEN nullif(btrim(l.contato_nome), '') IS NULL THEN 'nome' END,
         CASE WHEN nullif(btrim(l.contato_telefone), '') IS NULL THEN 'telefone' END,
         CASE WHEN nullif(btrim(l.contato_email), '') IS NULL THEN 'email' END,
         CASE WHEN l.company_id IS NULL THEN 'empresa' END,
         CASE WHEN 'cadastro_pendente' = ANY (ct.tags) THEN 'cadastro' END], NULL) END AS pendencias,
       nc.id AS nao_contatar_id, nc.situacao AS nao_contatar_situacao
  FROM public.leads l
  LEFT JOIN public.pipelines p ON l.pipeline_id = p.id
  LEFT JOIN public.pipeline_stages ps ON l.stage_id = ps.id
  LEFT JOIN public.lead_sources ls ON l.source_id = ls.id
  LEFT JOIN public.companies c ON l.company_id = c.id
  LEFT JOIN public.contacts ct ON l.contact_id = ct.id
  LEFT JOIN public.lead_entradas e ON e.lead_id = l.id
  LEFT JOIN public.contato_nao_contatar nc ON nc.origem = e.origem_sistema AND nc.referencia = e.lead_captado_id
 WHERE l.deleted_at IS NULL;

-- ── 7. permissões ──
DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_prazo_horas_uteis(timestamptz, numeric)', 'fn_contato_nao_contatar(uuid)', 'fn_contato_nao_contatar_carimbo()', 'fn_leads_gestores()', 'fn_lead_avisar(uuid, uuid[], text, text)',
    'fn_lead_vendedor(uuid, uuid)', 'fn_lead_publicar(uuid)', 'fn_evento_inbox_aplicar_lead(public.evento_inbox)',
    'eventos_tratador_do_sistema(uuid)', 'fn_lead_voltar_para_fila(uuid, text)', 'fn_lead_exigir_gestor()',
    'fn_lead_acao_do_vendedor()', 'fn_leads_guarda_entrada()', 'leads_verificar_prazos()',
    'lead_contato(uuid)', 'fn_lead_candidatos(text, text, boolean)', 'fn_lead_ultima_acao(uuid)', 'lead_vendedores()', 'lead_distribuir(uuid, uuid)', 'lead_triar(uuid, text, text)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
  FOREACH f IN ARRAY ARRAY['lead_contato(uuid)', 'lead_vendedores()', 'lead_distribuir(uuid, uuid)', 'lead_triar(uuid, text, text)'] LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; os leads, contatos e entradas já gravados ficam):
-- SELECT cron.unschedule('singu-leads-prazos');
-- DROP TRIGGER IF EXISTS trg_leads_acao_do_vendedor ON public.leads;
-- DROP TRIGGER IF EXISTS trg_leads_guarda_entrada ON public.leads;
-- DROP POLICY IF EXISTS leads_gestor_select ON public.leads;
-- (recriar eventos_tratador_do_sistema e fn_evento_inbox_reprocessar a partir de 20261226190000: lead.captado volta a
--  ficar guardado como sem tratador. A view aceita ficar como está; para tirar as colunas novas é DROP e recriar.)
-- DROP FUNCTION IF EXISTS public.lead_triar(uuid, text, text), public.lead_distribuir(uuid, uuid), public.lead_vendedores(),
--   public.leads_verificar_prazos(), public.fn_evento_inbox_aplicar_lead(public.evento_inbox), public.lead_contato(uuid);
