-- Cadastro pendente que é de alguém que já existe: o gestor junta (coordenador, 27/12/2026).
--
-- Antes nenhum caminho servia: a junção da tela exige que os dois contatos sejam da mesma pessoa e recusa quem tem lead, e a
-- triagem só classifica. O pendente que chega pelo site, WhatsApp ou ligação tem lead e é de outra pessoa.
--
--   * contato_pendente_parecidos: quem já existe com o mesmo e-mail, telefone ou nome, com a empresa e o vendedor.
--   * contato_juntar_pendente: leads, conversas, telefones e o resto passam para o certo; o pendente é arquivado com a ligação.
--     O telefone e o e-mail principais do certo continuam principais. Lead na fila de cliente com vendedor vai para o vendedor.
--   * contato_fusao_desfazer: devolve o que saiu dele, e o lead volta como estava. O que alguém mudou de lugar depois não é
--     arrastado, e vem na resposta.
--   * Pedido de saída: o PARAR do WhatsApp acompanha o telefone sempre, na ida e na volta. O "não quero contato" do formulário
--     passa a valer no certo, a não ser que o gestor diga que não é da mesma pessoa, com o motivo.
--   * fn_contato_nao_contatar segura também o pedido ainda não confirmado, em qualquer cadastro com o mesmo telefone ou e-mail.
--   * O compartilhamento do pendente não passa: quem o recebeu não ganha acesso ao cadastro certo.
-- Só o gestor (ou o administrador com segundo fator). Nada se apaga.

SET lock_timeout TO '5s';

CREATE TABLE IF NOT EXISTS public.contato_fusoes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  -- Sem FK de propósito: uma junção futura não pode reescrever o histórico desta. Contato não se apaga (deleted_at).
  contato_arquivado_id uuid NOT NULL,
  contato_fica_id uuid NOT NULL,
  nome_arquivado text,
  nome_fica text,
  motivo text NOT NULL CONSTRAINT contato_fusoes_motivo CHECK (length(btrim(motivo)) >= 3),
  feita_por uuid,
  feita_em timestamptz NOT NULL DEFAULT now(),
  movidos jsonb NOT NULL DEFAULT '[]'::jsonb,
  nao_movidos jsonb NOT NULL DEFAULT '[]'::jsonb,
  principais_desmarcados jsonb NOT NULL DEFAULT '{}'::jsonb,
  tarefas_fechadas jsonb NOT NULL DEFAULT '[]'::jsonb,
  leads_antes jsonb NOT NULL DEFAULT '[]'::jsonb,
  saida_vale boolean,
  saida_motivo text,
  saida_antes jsonb NOT NULL DEFAULT '[]'::jsonb,
  desfeita_em timestamptz,
  desfeita_por uuid,
  CONSTRAINT contato_fusoes_diferentes CHECK (contato_arquivado_id <> contato_fica_id),
  CONSTRAINT contato_fusoes_saida_negada_com_motivo CHECK (saida_vale IS NOT FALSE OR length(btrim(coalesce(saida_motivo, ''))) >= 3)
);
COMMENT ON TABLE public.contato_fusoes IS
  'Junção de cadastro pendente: quem ficou, quem foi arquivado, o que mudou de lugar (tabela, coluna, chave, ids), o que não pôde mudar, como estavam os leads e o que se decidiu sobre o pedido de saída. Só o banco escreve.';
CREATE UNIQUE INDEX IF NOT EXISTS uq_contato_fusoes_ativa ON public.contato_fusoes (contato_arquivado_id) WHERE desfeita_em IS NULL;
CREATE INDEX IF NOT EXISTS idx_contato_fusoes_recentes ON public.contato_fusoes (feita_em DESC);
ALTER TABLE public.contato_fusoes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.contato_fusoes FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.contato_fusoes TO authenticated, service_role;
DROP POLICY IF EXISTS contato_fusoes_leitura ON public.contato_fusoes;
CREATE POLICY contato_fusoes_leitura ON public.contato_fusoes FOR SELECT TO authenticated
  USING ((SELECT public.fn_leads_cuida_da_fila()));

-- Telefone, e-mail e endereço de contato só mudam de mãos pelo dono, pelo servidor ou, agora, pela junção em andamento.
CREATE OR REPLACE FUNCTION public.guard_contact_relation_write()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  parent_ids uuid[] := ARRAY[]::uuid[];
  parent_id uuid;
  owner_id uuid;
  archived_at timestamptz;
  actor_id uuid := auth.uid();
  -- Junção pelo gestor: só vale para os dois contatos que a função está juntando, e só dentro dela.
  juntando uuid[] := string_to_array(nullif(current_setting('singu.juntando_contatos', true), ''), ',')::uuid[];
  trusted_service boolean := current_setting('role', true) = 'service_role'
    OR (current_setting('role', true) = 'none'
      AND session_user IN ('postgres', 'supabase_admin'));
  admin_aal2 boolean;
BEGIN
  IF TG_OP <> 'INSERT' THEN parent_ids := array_append(parent_ids, OLD.contact_id); END IF;
  IF TG_OP <> 'DELETE' THEN parent_ids := array_append(parent_ids, NEW.contact_id); END IF;
  IF NOT trusted_service AND actor_id IS NULL THEN
    RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
  END IF;
  admin_aal2 := coalesce(auth.jwt() ->> 'aal' = 'aal2'
    AND public.has_role(actor_id, 'admin'::public.app_role), false);
  FOR parent_id IN SELECT DISTINCT id FROM unnest(parent_ids) AS ids(id) ORDER BY id LOOP
    SELECT c.user_id, c.deleted_at INTO owner_id, archived_at
      FROM public.contacts c WHERE c.id = parent_id FOR UPDATE;
    IF NOT FOUND AND TG_OP = 'DELETE' AND pg_trigger_depth() > 1 THEN CONTINUE; END IF;
    CONTINUE WHEN FOUND AND parent_id = ANY (juntando);
    IF NOT trusted_service AND (NOT FOUND OR parent_id IS NULL
      OR NOT (admin_aal2 OR (owner_id IS NOT DISTINCT FROM actor_id AND archived_at IS NULL))) THEN
      RAISE EXCEPTION 'Contact relation write forbidden' USING ERRCODE = '42501';
    END IF;
  END LOOP;
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$function$;

-- Quem envia mensagem automática pergunta aqui: verdadeiro = não enviar. O pedido segura o telefone e o e-mail, não só o
-- cadastro em que chegou, e já vale enquanto ninguém confirmou (coordenador, 27/12/2026). O "a_confirmar" de outro cadastro
-- (ficha nova do formulário, ainda sem dono) segura só na própria ficha até a conferência.
  -- O pedido "a_confirmar" é do cadastro pendente e não vale para a ficha certa até alguém confirmar: o telefone e o
  -- e-mail dele, sim. Na junção o pedido do pendente fica "valendo" e o lead dele pode ser entregue na hora.
  SELECT EXISTS (
    SELECT 1
      FROM public.contato_nao_contatar n
     WHERE n.contact_id = p_contact_id AND n.situacao IN ('valendo', 'a_confirmar')
    UNION ALL
    SELECT 1
      FROM public.contato_nao_contatar n
      JOIN public.contacts c ON c.id = n.contact_id AND c.deleted_at IS NULL
      JOIN public.contact_phones m ON m.contact_id = p_contact_id
      JOIN public.contact_phones o ON o.contact_id = n.contact_id
        AND public.whatsapp_phone_key(o.numero_normalizado::text) = public.whatsapp_phone_key(m.numero_normalizado::text)
     WHERE n.situacao = 'valendo'
    UNION ALL
    SELECT 1
      FROM public.contato_nao_contatar n
      JOIN public.contacts c ON c.id = n.contact_id AND c.deleted_at IS NULL
      JOIN public.contact_emails m ON m.contact_id = p_contact_id
      JOIN public.contact_emails o ON o.contact_id = n.contact_id AND lower(o.email::text) = lower(m.email::text)
     WHERE n.situacao = 'valendo')
$fn$;
COMMENT ON TABLE public.contato_nao_contatar IS
  'Pedidos para não receber contato comercial, com data e origem. "valendo" e "a_confirmar" seguram o envio automático. Mensagem de pedido em andamento continua. Nada se apaga.';

-- Onde existe referência a um contato: FK, coluna contact_id, entity_id com entity_type de contato e as pontas de
-- entity_relationships. Ficam de fora, pelo nome: a trilha de alterações do próprio cadastro, a triagem dele e o
-- compartilhamento (dar acesso ao cadastro certo é escolha do dono dele). Consentimento e pedido de saída vão junto.
CREATE OR REPLACE FUNCTION public.fn_contato_referencias()
RETURNS TABLE (tabela text, coluna text, tipo text, filtro text, chave text)
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $fn$
  SELECT c.relname::text, a.attname::text, a.atttypid::regtype::text,
         CASE WHEN a.attname = 'entity_id' THEN 'entity_type::text IN (''contact'', ''contacts'')'
              WHEN c.relname = 'entity_relationships' AND a.attname = 'from_id' THEN 'from_type = ''contact'''
              WHEN c.relname = 'entity_relationships' AND a.attname = 'to_id' THEN 'to_type = ''contact'''
              ELSE 'true' END,
         CASE WHEN EXISTS (SELECT 1 FROM pg_attribute i WHERE i.attrelid = c.oid AND i.attname = 'id' AND NOT i.attisdropped) THEN 'id'
              ELSE (SELECT pk.attname::text FROM pg_index x JOIN pg_attribute pk ON pk.attrelid = c.oid AND pk.attnum = x.indkey[0]
                     WHERE x.indrelid = c.oid AND x.indisprimary AND x.indnkeyatts = 1) END
    FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
   WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('r', 'p') AND NOT c.relispartition
     AND c.relname <> ALL (ARRAY['contacts', 'sync_log', 'contato_fusoes', 'fila_revisao', 'cadastro_triagem', 'user_contacts_link',
       'audit_log', 'ai_recommendation_audit_logs', 'ai_recommendation_audit_logs_v2', 'contact_cadence_audit', 'contact_preferences_audit',
       'contact_relatives_audit', 'contact_time_analysis_audit', 'crm_relationship_audit_logs', 'disc_analysis_history_audit',
       'interactions_audit', 'psychographic_audit_log', 'reframing_analysis_audit'])
     AND (   (a.attname = 'contact_id' AND a.atttypid = 'uuid'::regtype)
          OR EXISTS (SELECT 1 FROM pg_constraint k WHERE k.contype = 'f' AND k.conrelid = c.oid
                      AND k.confrelid = 'public.contacts'::regclass AND cardinality(k.conkey) = 1 AND k.conkey[1] = a.attnum)
          OR (c.relname = 'entity_relationships' AND a.attname IN ('from_id', 'to_id'))
          OR (a.attname = 'entity_id' AND a.atttypid IN ('uuid'::regtype, 'text'::regtype)
              AND EXISTS (SELECT 1 FROM pg_attribute t WHERE t.attrelid = c.oid AND t.attname = 'entity_type' AND NOT t.attisdropped)))
   ORDER BY 1, 2
$fn$;

CREATE OR REPLACE FUNCTION public.contato_pendente_parecidos(p_contact_id uuid)
RETURNS TABLE (contact_id uuid, nome text, empresa text, vendedor text, por text[])
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  RETURN QUERY
  WITH p AS (
    SELECT c.id, public.fn_nome_chave(concat_ws(' ', c.first_name, c.last_name)) AS chave, c.last_name FROM public.contacts c
     WHERE c.id = p_contact_id AND c.deleted_at IS NULL AND 'cadastro_pendente' = ANY (coalesce(c.tags, '{}'))
  ), achados AS (
    SELECT x.contato AS id, 'e-mail'::text AS motivo
      FROM p JOIN public.contact_emails m ON m.contact_id = p.id CROSS JOIN LATERAL public.fn_lead_candidatos(lower(m.email::text), NULL, false) x
    UNION
    SELECT x.contato, 'telefone'
      FROM p JOIN public.contact_phones t ON t.contact_id = p.id CROSS JOIN LATERAL public.fn_lead_candidatos(NULL, regexp_replace(t.numero_normalizado, '^55(\d{10,11})$', '\1'), false) x
    UNION
    -- só o primeiro nome não diz quem é
    SELECT c.id, 'nome' FROM p JOIN public.contacts c ON public.fn_nome_chave(concat_ws(' ', c.first_name, c.last_name)) = p.chave
     WHERE nullif(btrim(p.last_name), '') IS NOT NULL AND c.deleted_at IS NULL AND NOT 'cadastro_pendente' = ANY (coalesce(c.tags, '{}'))
  )
  SELECT c.id, coalesce(nullif(btrim(concat_ws(' ', c.first_name, c.last_name)), ''), 'Contato sem nome'), coalesce(e.nome_crm, e.nome_fantasia)::text,
         (SELECT u.name FROM public.customers cu JOIN public.users u ON u.id = cu.vendedor_id WHERE cu.company_id = c.company_id AND cu.deleted_at IS NULL),
         array_agg(DISTINCT a.motivo ORDER BY a.motivo)
    FROM achados a JOIN public.contacts c ON c.id = a.id LEFT JOIN public.companies e ON e.id = c.company_id
   GROUP BY c.id, e.id ORDER BY count(DISTINCT a.motivo) DESC, bool_or(a.motivo <> 'nome') DESC, 2 LIMIT 10;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.contato_juntar_pendente(p_pendente uuid, p_certo uuid, p_motivo text DEFAULT 'mesma pessoa',
  p_saida_vale boolean DEFAULT true, p_saida_motivo text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_pend public.contacts;
  v_certo public.contacts;
  v_movidos jsonb := '[]'::jsonb;
  v_parados jsonb := '[]'::jsonb;
  v_desmarcados jsonb;
  v_tarefas jsonb;
  v_ids text[];
  v_id text;
  v_set text;
  v_tem boolean;
  v_fusao uuid := gen_random_uuid();
  v_entregues integer := 0;
  v_dono record;
  v_leads jsonb;
  v_saida jsonb;
  r record;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  IF p_pendente IS NULL OR p_certo IS NULL OR p_pendente = p_certo OR length(btrim(coalesce(p_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Escolha o cadastro certo e diga o motivo' USING ERRCODE = '22023';
  END IF;
  -- A mesma trava de quem recebe lead e conversa: o que chega durante a junção espera e já encontra o certo.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  PERFORM 1 FROM public.contacts WHERE id IN (p_pendente, p_certo) ORDER BY id FOR UPDATE;
  SELECT * INTO v_pend FROM public.contacts WHERE id = p_pendente AND deleted_at IS NULL;
  SELECT * INTO v_certo FROM public.contacts WHERE id = p_certo AND deleted_at IS NULL;
  IF v_pend.id IS NULL OR v_certo.id IS NULL THEN
    RAISE EXCEPTION 'Os dois cadastros precisam existir e estar ativos' USING ERRCODE = '55000';
  END IF;
  IF NOT 'cadastro_pendente' = ANY (coalesce(v_pend.tags, '{}')) THEN
    RAISE EXCEPTION 'Este cadastro já foi conferido: só cadastro pendente se junta por aqui' USING ERRCODE = '22023';
  END IF;
  IF 'cadastro_pendente' = ANY (coalesce(v_certo.tags, '{}')) THEN
    RAISE EXCEPTION 'O cadastro escolhido também está pendente: confira um deles antes' USING ERRCODE = '22023';
  END IF;
  -- Pedido de saída do formulário. Quem junta é a pessoa que confirma.
  SELECT jsonb_agg(jsonb_build_object('id', n.id, 'situacao', n.situacao)) INTO v_saida
    FROM public.contato_nao_contatar n WHERE n.contact_id = p_pendente AND n.situacao IN ('valendo', 'a_confirmar');
  IF v_saida IS NOT NULL AND p_saida_vale IS FALSE AND length(btrim(coalesce(p_saida_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Diga por que o pedido de não receber contato não é desta pessoa' USING ERRCODE = '22023';
  END IF;
  UPDATE public.contato_nao_contatar n SET situacao = CASE WHEN p_saida_vale IS FALSE THEN 'nao_procede' ELSE 'valendo' END
   WHERE n.contact_id = p_pendente AND n.situacao IN ('valendo', 'a_confirmar')
     AND n.situacao <> CASE WHEN p_saida_vale IS FALSE THEN 'nao_procede' ELSE 'valendo' END;
  -- Como cada lead estava, para a volta.
  SELECT coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'company_id', l.company_id, 'owner_id', l.owner_id, 'entrada', to_jsonb(e))), '[]') INTO v_leads
    FROM public.leads l LEFT JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.contact_id = p_pendente;
  PERFORM set_config('singu.juntando_contatos', p_pendente || ',' || p_certo, true);

  -- a) o principal do certo continua principal: o do pendente é desmarcado antes de mudar de lugar
  WITH t AS (UPDATE public.contact_phones x SET is_primary = false WHERE x.contact_id = p_pendente AND x.is_primary
               AND EXISTS (SELECT 1 FROM public.contact_phones y WHERE y.contact_id = p_certo AND y.is_primary) RETURNING x.id),
       m AS (UPDATE public.contact_emails x SET is_primary = false WHERE x.contact_id = p_pendente AND x.is_primary
               AND EXISTS (SELECT 1 FROM public.contact_emails y WHERE y.contact_id = p_certo AND y.is_primary) RETURNING x.id)
  SELECT jsonb_build_object('contact_phones', (SELECT coalesce(jsonb_agg(t.id), '[]') FROM t), 'contact_emails', (SELECT coalesce(jsonb_agg(m.id), '[]') FROM m)) INTO v_desmarcados;

  -- b) o que está ligado ao pendente passa para o certo. O que já existe igual no certo fica no pendente e é anotado.
  --    Qualquer outra recusa desfaz a junção inteira.
  FOR r IN SELECT * FROM public.fn_contato_referencias() LOOP
    IF r.chave IS NULL THEN
      EXECUTE format('SELECT EXISTS (SELECT 1 FROM public.%1$I WHERE %2$I = $1::text::%3$s AND %4$s)', r.tabela, r.coluna, r.tipo, r.filtro) INTO v_tem USING p_pendente;
      IF v_tem THEN v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'motivo', 'SEM_CHAVE'); END IF;
      CONTINUE;
    END IF;
    EXECUTE format('SELECT array_agg(%1$I::text ORDER BY %1$I::text) FROM public.%2$I WHERE %3$I = $1::text::%4$s AND %5$s AND %1$I::text NOT IN ($2::text, $1::text)',
      r.chave, r.tabela, r.coluna, r.tipo, r.filtro) INTO v_ids USING p_pendente, p_certo;
    CONTINUE WHEN v_ids IS NULL;
    v_set := format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s', r.tabela, r.chave, r.coluna, r.tipo);
    BEGIN
      EXECUTE v_set USING p_certo, v_ids, p_pendente;
      v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', to_jsonb(v_ids));
    EXCEPTION WHEN unique_violation THEN
      FOREACH v_id IN ARRAY v_ids LOOP
        BEGIN
          EXECUTE v_set USING p_certo, ARRAY[v_id], p_pendente;
          v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', jsonb_build_array(v_id));
        EXCEPTION WHEN unique_violation THEN
          v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'ids', jsonb_build_array(v_id), 'motivo', SQLSTATE);
        END;
      END LOOP;
    END;
  END LOOP;

  -- c) a tarefa de completar o cadastro não faz mais sentido
  WITH t AS (UPDATE public.tasks x SET status = 'completed', completed_at = now()
              WHERE x.contact_id = p_certo AND x.title LIKE 'Cadastro pendente:%' AND x.status IN ('pending', 'in_progress')
                AND x.id::text IN (SELECT jsonb_array_elements_text(m->'ids') FROM jsonb_array_elements(v_movidos) m WHERE m->>'tabela' = 'tasks') RETURNING x.id)
  SELECT coalesce(jsonb_agg(t.id), '[]') INTO v_tarefas FROM t;

  -- d) arquiva o pendente, com a ligação
  UPDATE public.contacts SET deleted_at = now(), is_duplicate = true, duplicate_of = p_certo WHERE id = p_pendente;
  PERFORM set_config('singu.juntando_contatos', '', true);
  INSERT INTO public.contato_fusoes (id, contato_arquivado_id, contato_fica_id, nome_arquivado, nome_fica, motivo, feita_por, movidos, nao_movidos, principais_desmarcados, tarefas_fechadas,
    leads_antes, saida_vale, saida_motivo, saida_antes)
  VALUES (v_fusao, p_pendente, p_certo, btrim(concat_ws(' ', v_pend.first_name, v_pend.last_name)), btrim(concat_ws(' ', v_certo.first_name, v_certo.last_name)),
    btrim(p_motivo), auth.uid(), v_movidos, v_parados, v_desmarcados, v_tarefas,
    v_leads, CASE WHEN v_saida IS NOT NULL THEN p_saida_vale IS NOT FALSE END, CASE WHEN v_saida IS NOT NULL THEN nullif(btrim(p_saida_motivo), '') END, coalesce(v_saida, '[]'));

  -- e) agora se sabe quem é: cliente que já tem vendedor fica com ele. Sem vendedor, ou com uma ficha que não recebe lead,
  --    o lead continua na fila.
  SELECT * INTO v_dono FROM public.fn_lead_vendedor(p_certo, v_certo.company_id);
  IF EXISTS (SELECT 1 FROM public.lead_vendedores() v WHERE v.id = v_dono.vendedor) THEN
    FOR r IN SELECT l.id FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id
              WHERE l.contact_id = p_certo AND l.deleted_at IS NULL AND e.na_fila_desde IS NOT NULL AND l.status NOT IN ('desqualificado', 'convertido') LOOP
      PERFORM public.lead_distribuir(r.id, v_dono.vendedor);
      v_entregues := v_entregues + 1;
    END LOOP;
  END IF;
  RETURN jsonb_build_object('status', 'success', 'fusao_id', v_fusao, 'nao_movidos', jsonb_array_length(v_parados),
    'leads_entregues', v_entregues, 'vendedor', CASE WHEN v_entregues > 0 THEN v_dono.nome END);
END;
$fn$;

CREATE OR REPLACE FUNCTION public.contato_fusao_desfazer(p_fusao_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  f public.contato_fusoes;
  m jsonb;
  v_n integer;
  v_faltam jsonb := '[]'::jsonb;
  v_empresa uuid;
  v_fila integer := 0;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  SELECT * INTO f FROM public.contato_fusoes WHERE id = p_fusao_id AND desfeita_em IS NULL FOR UPDATE;
  IF f.id IS NULL THEN
    RAISE EXCEPTION 'Junção não encontrada ou já desfeita' USING ERRCODE = '55000';
  END IF;
  PERFORM 1 FROM public.contacts WHERE id IN (f.contato_arquivado_id, f.contato_fica_id) ORDER BY id FOR UPDATE;
  IF EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = f.contato_fica_id AND c.deleted_at IS NOT NULL) THEN
    RAISE EXCEPTION 'O contato que ficou foi arquivado ou juntado a outro depois. Restaure-o antes de desfazer' USING ERRCODE = '55000';
  END IF;
  PERFORM set_config('singu.juntando_contatos', f.contato_arquivado_id || ',' || f.contato_fica_id, true);
  UPDATE public.contacts SET deleted_at = NULL, is_duplicate = false, duplicate_of = NULL WHERE id = f.contato_arquivado_id;
  FOR m IN SELECT * FROM jsonb_array_elements(f.movidos) LOOP
    EXECUTE format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s',
        m->>'tabela', m->>'chave', m->>'coluna', (m->>'tipo')::regtype)
      USING f.contato_arquivado_id, ARRAY(SELECT jsonb_array_elements_text(m->'ids')), f.contato_fica_id;
    GET DIAGNOSTICS v_n = ROW_COUNT;
    IF v_n < jsonb_array_length(m->'ids') THEN
      v_faltam := v_faltam || jsonb_build_object('tabela', m->>'tabela', 'quantos', jsonb_array_length(m->'ids') - v_n);
    END IF;
  END LOOP;
  -- O lead volta como estava: a empresa de antes e, se foi a junção que o entregou e o vendedor ainda não agiu, a fila.
  SELECT c.company_id INTO v_empresa FROM public.contacts c WHERE c.id = f.contato_fica_id;
  FOR m IN SELECT * FROM jsonb_array_elements(f.leads_antes) LOOP
    UPDATE public.leads l SET company_id = (m->>'company_id')::uuid
     WHERE l.id = (m->>'id')::uuid AND l.contact_id = f.contato_arquivado_id AND l.company_id IS NOT DISTINCT FROM v_empresa
       AND l.company_id IS DISTINCT FROM (m->>'company_id')::uuid;
    UPDATE public.lead_entradas e
       SET criterio = a.criterio, vendedor_nome = a.vendedor_nome, na_fila_desde = a.na_fila_desde, motivo_fila = a.motivo_fila, distribuido_em = a.distribuido_em,
           distribuido_por = a.distribuido_por, prazo_em = a.prazo_em, prazo_estourado_em = a.prazo_estourado_em, triagem = a.triagem, triado_em = a.triado_em, triado_por = a.triado_por
      FROM jsonb_populate_record(NULL::public.lead_entradas, m->'entrada') a, public.leads l
     WHERE e.lead_id = (m->>'id')::uuid AND l.id = e.lead_id AND l.contact_id = f.contato_arquivado_id AND a.na_fila_desde IS NOT NULL
       AND e.distribuido_em = f.feita_em AND e.ultima_acao_em IS NULL AND l.status = 'novo';
    IF FOUND THEN
      UPDATE public.leads SET owner_id = (m->>'owner_id')::uuid WHERE id = (m->>'id')::uuid;
      v_fila := v_fila + 1;
    END IF;
  END LOOP;
  -- Pedido de saída: volta ao que era, se ninguém decidiu outra coisa depois.
  FOR m IN SELECT * FROM jsonb_array_elements(f.saida_antes) LOOP
    UPDATE public.contato_nao_contatar SET situacao = m->>'situacao'
     WHERE id = (m->>'id')::uuid AND situacao = CASE WHEN f.saida_vale THEN 'valendo' ELSE 'nao_procede' END AND situacao <> m->>'situacao';
  END LOOP;
  -- Pedido que chegou enquanto os dois eram um só vale para os dois: não dá para saber de qual telefone veio.
  INSERT INTO public.crm_consent_audit_logs (user_id, contact_id, consent_type, status, source, ip_address, platform, metadata, created_at)
  SELECT x.user_id, f.contato_arquivado_id, x.consent_type, x.status, x.source, x.ip_address, x.platform, coalesce(x.metadata, '{}') || jsonb_build_object('copiado_de', x.id), x.created_at
    FROM public.crm_consent_audit_logs x WHERE x.contact_id = f.contato_fica_id AND x.status = 'revoked' AND x.created_at >= f.feita_em;
  INSERT INTO public.contato_nao_contatar (contact_id, origem, referencia, pedido_em, situacao)
  SELECT f.contato_arquivado_id, n.origem, n.referencia || ':volta:' || f.id, n.pedido_em, n.situacao
    FROM public.contato_nao_contatar n WHERE n.contact_id = f.contato_fica_id AND n.situacao IN ('valendo', 'a_confirmar') AND n.created_at >= f.feita_em
  ON CONFLICT (origem, referencia) DO NOTHING;
  UPDATE public.contact_phones SET is_primary = true
   WHERE contact_id = f.contato_arquivado_id AND id IN (SELECT jsonb_array_elements_text(f.principais_desmarcados->'contact_phones')::uuid);
  UPDATE public.contact_emails SET is_primary = true
   WHERE contact_id = f.contato_arquivado_id AND id IN (SELECT jsonb_array_elements_text(f.principais_desmarcados->'contact_emails')::uuid);
  UPDATE public.tasks SET status = 'pending', completed_at = NULL
   WHERE status = 'completed' AND id IN (SELECT jsonb_array_elements_text(f.tarefas_fechadas)::uuid);
  PERFORM set_config('singu.juntando_contatos', '', true);
  UPDATE public.contato_fusoes SET desfeita_em = now(), desfeita_por = auth.uid() WHERE id = f.id;
  -- Lead em que o vendedor já agiu continua com ele; com a empresa devolvida, o gestor consegue trocar.
  RETURN jsonb_build_object('status', 'success', 'fusao_id', f.id, 'nao_devolvidos', v_faltam, 'leads_na_fila', v_fila);
END;
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_contato_referencias()', 'contato_pendente_parecidos(uuid)', 'contato_juntar_pendente(uuid, uuid, text, boolean, text)', 'contato_fusao_desfazer(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
  FOREACH f IN ARRAY ARRAY['contato_pendente_parecidos(uuid)', 'contato_juntar_pendente(uuid, uuid, text, boolean, text)', 'contato_fusao_desfazer(uuid)'] LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; não desfaz junções já feitas: para isso, contato_fusao_desfazer; contato_fusoes fica):
-- DROP FUNCTION IF EXISTS public.contato_juntar_pendente(uuid, uuid, text, boolean, text), public.contato_fusao_desfazer(uuid),
--   public.contato_pendente_parecidos(uuid), public.fn_contato_referencias();
-- (guard_contact_relation_write e fn_contato_nao_contatar: recriar a partir da última migration anterior a esta que as define.)
