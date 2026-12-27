-- Cadastro pendente que é de alguém que já existe: o gestor junta (coordenador, 27/12/2026).
--
-- Antes nenhum caminho servia: a junção da tela exige que os dois contatos sejam da mesma pessoa e recusa quem tem lead, e a
-- triagem só classifica. O pendente que chega pelo site, WhatsApp ou ligação tem lead e é de outra pessoa.
--
--   * contato_pendente_parecidos: quem já existe com o mesmo e-mail, telefone ou nome, com a empresa e o vendedor.
--   * contato_juntar_pendente: leads, conversas, telefones e o resto passam para o certo; o pendente é arquivado com a ligação.
--     O telefone e o e-mail principais do certo continuam principais. Lead na fila de cliente com vendedor vai para o vendedor.
--   * contato_fusao_desfazer: devolve o que saiu dele. O que alguém mudou de lugar depois não é arrastado, e vem na resposta.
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
  desfeita_em timestamptz,
  desfeita_por uuid,
  CONSTRAINT contato_fusoes_diferentes CHECK (contato_arquivado_id <> contato_fica_id)
);
COMMENT ON TABLE public.contato_fusoes IS
  'Junção de cadastro pendente: quem ficou, quem foi arquivado, o que mudou de lugar (tabela, coluna, chave, ids) e o que não pôde mudar. Só o banco escreve.';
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

-- Onde existe referência a um contato: FK, coluna contact_id, entity_id com entity_type de contato e as pontas de
-- entity_relationships. Trilha de auditoria fica com quem a gerou; cadastro_triagem é a história do próprio pendente.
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
     AND c.relname NOT IN ('contacts', 'sync_log', 'contato_fusoes', 'fila_revisao', 'cadastro_triagem') AND c.relname !~ 'audit'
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

CREATE OR REPLACE FUNCTION public.contato_juntar_pendente(p_pendente uuid, p_certo uuid, p_motivo text DEFAULT 'mesma pessoa')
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
  r record;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  IF p_pendente IS NULL OR p_certo IS NULL OR p_pendente = p_certo OR length(btrim(coalesce(p_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Escolha o cadastro certo e diga o motivo' USING ERRCODE = '22023';
  END IF;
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
  PERFORM set_config('singu.juntando_contatos', p_pendente || ',' || p_certo, true);

  -- a) o principal do certo continua principal: o do pendente é desmarcado antes de mudar de lugar
  WITH t AS (UPDATE public.contact_phones x SET is_primary = false WHERE x.contact_id = p_pendente AND x.is_primary
               AND EXISTS (SELECT 1 FROM public.contact_phones y WHERE y.contact_id = p_certo AND y.is_primary) RETURNING x.id),
       m AS (UPDATE public.contact_emails x SET is_primary = false WHERE x.contact_id = p_pendente AND x.is_primary
               AND EXISTS (SELECT 1 FROM public.contact_emails y WHERE y.contact_id = p_certo AND y.is_primary) RETURNING x.id)
  SELECT jsonb_build_object('contact_phones', (SELECT coalesce(jsonb_agg(t.id), '[]') FROM t), 'contact_emails', (SELECT coalesce(jsonb_agg(m.id), '[]') FROM m)) INTO v_desmarcados;

  -- b) o que está ligado ao pendente passa para o certo. O que uma regra única não deixa mudar fica no pendente e é anotado.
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
    EXCEPTION WHEN OTHERS THEN
      FOREACH v_id IN ARRAY v_ids LOOP
        BEGIN
          EXECUTE v_set USING p_certo, ARRAY[v_id], p_pendente;
          v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', jsonb_build_array(v_id));
        EXCEPTION WHEN OTHERS THEN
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
  INSERT INTO public.contato_fusoes (id, contato_arquivado_id, contato_fica_id, nome_arquivado, nome_fica, motivo, feita_por, movidos, nao_movidos, principais_desmarcados, tarefas_fechadas)
  VALUES (v_fusao, p_pendente, p_certo, btrim(concat_ws(' ', v_pend.first_name, v_pend.last_name)), btrim(concat_ws(' ', v_certo.first_name, v_certo.last_name)),
    btrim(p_motivo), auth.uid(), v_movidos, v_parados, v_desmarcados, v_tarefas);

  -- e) agora se sabe quem é: cliente que já tem vendedor fica com ele. Sem vendedor, o lead continua na fila.
  SELECT * INTO v_dono FROM public.fn_lead_vendedor(p_certo, v_certo.company_id);
  IF v_dono.vendedor IS NOT NULL THEN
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
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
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
  UPDATE public.contact_phones SET is_primary = true
   WHERE contact_id = f.contato_arquivado_id AND id IN (SELECT jsonb_array_elements_text(f.principais_desmarcados->'contact_phones')::uuid);
  UPDATE public.contact_emails SET is_primary = true
   WHERE contact_id = f.contato_arquivado_id AND id IN (SELECT jsonb_array_elements_text(f.principais_desmarcados->'contact_emails')::uuid);
  UPDATE public.tasks SET status = 'pending', completed_at = NULL
   WHERE status = 'completed' AND id IN (SELECT jsonb_array_elements_text(f.tarefas_fechadas)::uuid);
  PERFORM set_config('singu.juntando_contatos', '', true);
  UPDATE public.contato_fusoes SET desfeita_em = now(), desfeita_por = auth.uid() WHERE id = f.id;
  -- Lead entregue ao vendedor na junção continua com ele: a entrega se troca na fila de leads.
  RETURN jsonb_build_object('status', 'success', 'fusao_id', f.id, 'nao_devolvidos', v_faltam);
END;
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_contato_referencias()', 'contato_pendente_parecidos(uuid)', 'contato_juntar_pendente(uuid, uuid, text)', 'contato_fusao_desfazer(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO service_role', f);
  END LOOP;
  FOREACH f IN ARRAY ARRAY['contato_pendente_parecidos(uuid)', 'contato_juntar_pendente(uuid, uuid, text)', 'contato_fusao_desfazer(uuid)'] LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; não desfaz junções já feitas: para isso, contato_fusao_desfazer; contato_fusoes fica):
-- DROP FUNCTION IF EXISTS public.contato_juntar_pendente(uuid, uuid, text), public.contato_fusao_desfazer(uuid),
--   public.contato_pendente_parecidos(uuid), public.fn_contato_referencias();
-- (guard_contact_relation_write: recriar sem as linhas de "juntando", a partir da última migration que a define.)
