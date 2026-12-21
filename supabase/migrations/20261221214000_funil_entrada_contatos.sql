/*
================================================================================
Funil de entrada de contatos (pedido do dono, 21/12/2026)
================================================================================
Problema: a sincronizacao Zapp -> Singu so gravava mensagem de quem ja era contato.
Numero desconhecido era descartado e o cursor seguia: em 7 dias, 115 dos 416 numeros
que escreveram para a empresa nao existiam no Singu.

O que muda:
  1. cadastro_triagem: uma linha por contato que chegou sozinho, com o papel
     (cliente, fornecedor, prestador, transportadora, parceiro, concorrente, outro),
     a prova e quem decidiu. A tag 'cadastro_pendente' abre a linha (vale para Zapp e Hello).
  2. ingest_zapp_whatsapp_messages: antes de gravar, procura o numero nos contatos (telefone
     principal e secundarios) e nas empresas. So cria contato quando ninguem tem o numero;
     telefone de UMA empresa ja nasce ligado a ela, com o papel dela.
  3. triagem_pendentes / triagem_registrar: servico (edge zapp-messages-sync) le o comeco da
     conversa, a IA sugere o papel, e o banco confere CNPJ, e-mail e dominio escritos pela pessoa.
     So aplica sozinho quando achou UMA empresa cadastrada e o papel nao conflita; o resto
     fica como sugestao para uma pessoa confirmar.
  4. get_triagem_cadastros / triagem_confirmar: tela Cadastro > Pendencias.

Nao apaga nem junta cadastro. Nao muda papel de empresa.
*/

-- 1. Tabela -----------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.cadastro_triagem (
  contact_id           uuid PRIMARY KEY REFERENCES public.contacts(id) ON DELETE CASCADE,
  origem               text NOT NULL DEFAULT 'outro' CHECK (origem IN ('zapp', 'hello', 'outro')),
  status               text NOT NULL DEFAULT 'aguardando'
                       CHECK (status IN ('aguardando', 'sugerido', 'aplicado', 'confirmado')),
  papel                text CHECK (papel IN ('cliente', 'fornecedor', 'prestador', 'transportadora',
                                             'parceiro', 'concorrente', 'outro')),
  confianca            text CHECK (confianca IN ('alta', 'media', 'baixa')),
  categoria_fornecedor text,
  prova                text,
  empresa_citada       text,
  company_id           uuid REFERENCES public.companies(id) ON DELETE SET NULL,
  metodo               text,
  tentativas           int NOT NULL DEFAULT 0,
  proxima_em           timestamptz NOT NULL DEFAULT now(),
  textos_ate           timestamptz,
  decidido_por         uuid,
  decidido_em          timestamptz,
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.cadastro_triagem IS
  'Funil de entrada: papel e empresa de cada contato que chegou sozinho pelo Zapp ou Hello.';

CREATE INDEX IF NOT EXISTS cadastro_triagem_abertos_idx
  ON public.cadastro_triagem (status, proxima_em) WHERE status IN ('aguardando', 'sugerido');
CREATE INDEX IF NOT EXISTS cadastro_triagem_company_idx ON public.cadastro_triagem (company_id);

ALTER TABLE public.cadastro_triagem ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.cadastro_triagem FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.cadastro_triagem TO authenticated;
GRANT ALL ON TABLE public.cadastro_triagem TO service_role;

-- Quem enxerga o contato enxerga a triagem dele: a RLS de contacts decide.
DROP POLICY IF EXISTS cadastro_triagem_select ON public.cadastro_triagem;
CREATE POLICY cadastro_triagem_select ON public.cadastro_triagem FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = cadastro_triagem.contact_id));
DROP POLICY IF EXISTS cadastro_triagem_insert ON public.cadastro_triagem;
CREATE POLICY cadastro_triagem_insert ON public.cadastro_triagem FOR INSERT TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = cadastro_triagem.contact_id AND c.user_id = (SELECT auth.uid())));
DROP POLICY IF EXISTS cadastro_triagem_update ON public.cadastro_triagem;
CREATE POLICY cadastro_triagem_update ON public.cadastro_triagem FOR UPDATE TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = cadastro_triagem.contact_id AND c.user_id = (SELECT auth.uid())))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.id = cadastro_triagem.contact_id AND c.user_id = (SELECT auth.uid())));

-- 2. Porta unica: contato novo com a tag 'cadastro_pendente' entra na triagem ---------------------
CREATE OR REPLACE FUNCTION public.trg_contacts_abre_triagem()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
BEGIN
  INSERT INTO public.cadastro_triagem (contact_id, origem, company_id)
  VALUES (
    NEW.id,
    CASE WHEN NEW.notes ILIKE '%hello%' THEN 'hello'
         WHEN NEW.source::text = 'WHATSAPP' THEN 'zapp'
         ELSE 'outro' END,
    NEW.company_id
  )
  ON CONFLICT (contact_id) DO NOTHING;
  RETURN NULL;
END;
$fn$;
REVOKE ALL ON FUNCTION public.trg_contacts_abre_triagem() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS z_contacts_abre_triagem ON public.contacts;
CREATE TRIGGER z_contacts_abre_triagem
  AFTER INSERT ON public.contacts
  FOR EACH ROW WHEN ('cadastro_pendente' = ANY (NEW.tags))
  EXECUTE FUNCTION public.trg_contacts_abre_triagem();

-- Os que ja estavam pendentes entram na mesma fila.
INSERT INTO public.cadastro_triagem (contact_id, origem, company_id, created_at)
SELECT c.id,
       CASE WHEN c.notes ILIKE '%hello%' THEN 'hello'
            WHEN c.source::text = 'WHATSAPP' THEN 'zapp' ELSE 'outro' END,
       c.company_id, coalesce(c.created_at, now())
  FROM public.contacts c
 WHERE 'cadastro_pendente' = ANY (c.tags) AND c.deleted_at IS NULL
ON CONFLICT (contact_id) DO NOTHING;

-- 3. Papel de uma empresa ja cadastrada (NULL quando tem mais de um papel ou nenhum) --------------
CREATE OR REPLACE FUNCTION public.cadastro_papel_empresa(p_company_id uuid)
RETURNS text
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $fn$
  SELECT CASE
    WHEN (c.is_customer IS TRUE)::int + (c.is_supplier IS TRUE)::int + (c.is_carrier IS TRUE)::int <> 1 THEN NULL
    WHEN c.is_customer THEN 'cliente'
    WHEN c.is_carrier THEN 'transportadora'
    WHEN EXISTS (SELECT 1 FROM public.suppliers s
                  WHERE s.company_id = c.id AND s.tipo_fornecedor = 'prestador de serviço') THEN 'prestador'
    ELSE 'fornecedor'
  END
  FROM public.companies c
  WHERE c.id = p_company_id AND c.deleted_at IS NULL
$fn$;

-- 4. Quem escreveu e ninguem conhece vira contato (ligado a empresa ou pendente) ------------------
CREATE OR REPLACE FUNCTION public.zapp_criar_contatos_novos(p_messages jsonb)
RETURNS int
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
DECLARE
  v_responsavel uuid;
  v_novo        record;
  v_empresas    uuid[];
  v_empresa     uuid;
  v_papel       text;
  v_contato     uuid;
  v_criados     int := 0;
BEGIN
  SELECT p.id INTO v_responsavel
    FROM public.profiles p
   WHERE p.is_active IS TRUE
     AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
   ORDER BY p.created_at ASC NULLS LAST
   LIMIT 1;
  IF v_responsavel IS NULL THEN
    RETURN 0;
  END IF;

  -- Duas execucoes ao mesmo tempo nao podem criar o mesmo numero duas vezes.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));

  FOR v_novo IN
    SELECT DISTINCT ON (s.chave)
           s.chave, substr(s.digitos, 3) AS numero, s.sent_at,
           nullif(btrim(left(s.sender_name, 200)), '') AS nome
      FROM (
        SELECT x.*, regexp_replace(coalesce(x.phone, ''), '\D', '', 'g') AS digitos,
               public.whatsapp_phone_key(x.phone) AS chave
          FROM jsonb_to_recordset(p_messages) AS x(
            zapp_message_id text, phone text, from_me boolean, message_type text,
            content text, sender_name text, sent_at timestamptz)
         WHERE x.zapp_message_id IS NOT NULL AND x.sent_at IS NOT NULL
      ) s
     WHERE NOT coalesce(s.from_me, false)
       -- So numero brasileiro completo: codigo interno do WhatsApp e estrangeiro ficam de fora.
       AND s.digitos ~ '^55[1-9][1-9][0-9]{8,9}$'
       AND coalesce(s.sender_name, '') NOT ILIKE '%[E2E]%'
       AND NOT EXISTS (SELECT 1 FROM public.contact_phones cp
                        WHERE public.whatsapp_phone_key(cp.numero_normalizado::text) = s.chave)
     ORDER BY s.chave, s.sent_at DESC
  LOOP
    SELECT array_agg(DISTINCT c.id) INTO v_empresas
      FROM public.company_phones ph
      JOIN public.companies c ON c.id = ph.company_id AND c.deleted_at IS NULL
     WHERE ph.numero_normalizado IN (v_novo.chave, left(v_novo.chave, 2) || '9' || right(v_novo.chave, 8));

    v_empresa := CASE WHEN cardinality(v_empresas) = 1 THEN v_empresas[1] END;
    v_papel := public.cadastro_papel_empresa(v_empresa);

    INSERT INTO public.contacts (
      user_id, company_id, first_name, last_name, full_name, source, tags, notes,
      relationship_score, last_interaction_at
    ) VALUES (
      v_responsavel, v_empresa, coalesce(v_novo.nome, 'Contato Zapp'), '', v_novo.nome, 'WHATSAPP',
      CASE WHEN v_papel IS NULL THEN ARRAY['cadastro_pendente'] ELSE '{}'::text[] END,
      'Criado automaticamente: escreveu no WhatsApp (Zapp) e o numero nao existia no Singu.',
      0, v_novo.sent_at
    ) RETURNING id INTO v_contato;

    INSERT INTO public.contact_phones (
      contact_id, numero, numero_normalizado, is_primary, is_whatsapp, is_verified, fonte, observacao
    ) VALUES (
      v_contato, v_novo.numero, v_novo.numero, true, true, false, 'zapp', 'Criado pelo funil de entrada'
    );

    IF v_papel IS NOT NULL THEN
      INSERT INTO public.cadastro_triagem (
        contact_id, origem, status, papel, confianca, company_id, metodo, prova, decidido_em
      ) VALUES (
        v_contato, 'zapp', 'aplicado', v_papel, 'alta', v_empresa, 'telefone da empresa',
        'O numero esta no cadastro da empresa', now()
      ) ON CONFLICT (contact_id) DO NOTHING;
    END IF;
    v_criados := v_criados + 1;
  END LOOP;

  RETURN v_criados;
END;
$fn$;

-- 5. Ingestao: cria quem falta e casa tambem pelos telefones secundarios do contato ---------------
CREATE OR REPLACE FUNCTION public.ingest_zapp_whatsapp_messages(p_messages jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
DECLARE
  v_recebidas int;
  v_casadas   int;
  v_inseridas int;
  v_criados   int;
BEGIN
  IF p_messages IS NULL OR jsonb_typeof(p_messages) <> 'array' THEN
    RAISE EXCEPTION 'p_messages deve ser um array JSON';
  END IF;
  IF jsonb_array_length(p_messages) > 2000 THEN
    RAISE EXCEPTION 'lote acima de 2000 mensagens';
  END IF;

  v_criados := public.zapp_criar_contatos_novos(p_messages);

  WITH src AS (
    SELECT x.*, public.whatsapp_phone_key(x.phone) AS chave
    FROM jsonb_to_recordset(p_messages) AS x(
      zapp_message_id text, phone text, from_me boolean, message_type text,
      content text, sender_name text, sent_at timestamptz
    )
    WHERE x.zapp_message_id IS NOT NULL AND x.sent_at IS NOT NULL
  ),
  contato AS (
    SELECT c.id, c.user_id, c.company_id, c.updated_at, k.chave, 0 AS prioridade
    FROM public.contacts c
    CROSS JOIN LATERAL (
      SELECT DISTINCT unnest(ARRAY[public.whatsapp_phone_key(c.whatsapp), public.whatsapp_phone_key(c.phone)]) AS chave
    ) k
    WHERE k.chave IN (SELECT chave FROM src WHERE chave IS NOT NULL)
      AND c.user_id IS NOT NULL
    UNION ALL
    SELECT c.id, c.user_id, c.company_id, c.updated_at, public.whatsapp_phone_key(cp.numero_normalizado::text), 1
    FROM public.contact_phones cp
    JOIN public.contacts c ON c.id = cp.contact_id AND c.user_id IS NOT NULL
    WHERE public.whatsapp_phone_key(cp.numero_normalizado::text) IN (SELECT chave FROM src WHERE chave IS NOT NULL)
  ),
  alvo AS (
    SELECT DISTINCT ON (ct.user_id, s.zapp_message_id)
      s.*, ct.id AS contact_id, ct.user_id, ct.company_id
    FROM src s
    JOIN contato ct ON ct.chave = s.chave
    ORDER BY ct.user_id, s.zapp_message_id, ct.prioridade, ct.updated_at DESC NULLS LAST, ct.id
  ),
  ins AS (
    INSERT INTO public.whatsapp_messages (
      user_id, contact_id, company_id, instance_name, remote_jid, message_id, from_me, direction,
      message_type, content, status, sender_name, "timestamp", sent_at, metadata
    )
    SELECT
      a.user_id, a.contact_id, a.company_id, 'zapp-web',
      regexp_replace(coalesce(a.phone, ''), '\D', '', 'g') || '@s.whatsapp.net',
      a.zapp_message_id, coalesce(a.from_me, false),
      CASE WHEN coalesce(a.from_me, false) THEN 'outbound' ELSE 'inbound' END,
      CASE WHEN a.message_type IN ('text','image','audio','video','document','location','contact','sticker')
           THEN a.message_type ELSE 'text' END,
      left(a.content, 10000),
      CASE WHEN coalesce(a.from_me, false) THEN 'sent' ELSE 'delivered' END,
      left(a.sender_name, 200), a.sent_at, a.sent_at,
      jsonb_strip_nulls(jsonb_build_object(
        'source', 'zapp-web',
        'disc', CASE WHEN NOT coalesce(a.from_me, false) AND a.message_type = 'text'
                          AND length(coalesce(a.content, '')) >= 100 THEN 'pending' END
      ))
    FROM alvo a
    ON CONFLICT (user_id, instance_name, message_id) WHERE message_id IS NOT NULL DO NOTHING
    RETURNING 1
  )
  SELECT (SELECT count(*) FROM src),
         (SELECT count(DISTINCT zapp_message_id) FROM alvo),
         (SELECT count(*) FROM ins)
  INTO v_recebidas, v_casadas, v_inseridas;

  RETURN jsonb_build_object('recebidas', v_recebidas, 'casadas', v_casadas,
                            'inseridas', v_inseridas, 'contatos_criados', v_criados);
END;
$fn$;

-- 6. Fila da IA: pendentes com texto novo da pessoa -----------------------------------------------
CREATE OR REPLACE FUNCTION public.triagem_pendentes(p_limit int DEFAULT 3)
RETURNS TABLE (contact_id uuid, nome text, trecho text, ate timestamptz)
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $fn$
  SELECT t.contact_id, coalesce(c.full_name, c.first_name), x.trecho, r.ultima
  FROM public.cadastro_triagem t
  JOIN public.contacts c ON c.id = t.contact_id AND c.deleted_at IS NULL
                        AND 'cadastro_pendente' = ANY (c.tags)
  CROSS JOIN LATERAL (
    SELECT max(m."timestamp") AS ultima, count(*) AS n, coalesce(sum(length(m.content)), 0) AS letras
      FROM public.whatsapp_messages m
     WHERE m.contact_id = t.contact_id AND NOT m.from_me AND m.message_type = 'text'
  ) r
  CROSS JOIN LATERAL (
    SELECT left(string_agg(CASE WHEN y.from_me THEN 'A: ' ELSE 'C: ' END || left(y.content, 500),
                           E'\n' ORDER BY y."timestamp", y.id), 4000) AS trecho
      FROM (SELECT m.id, m.from_me, m.content, m."timestamp"
              FROM public.whatsapp_messages m
             WHERE m.contact_id = t.contact_id AND m.message_type = 'text'
             ORDER BY m."timestamp", m.id LIMIT 40) y
  ) x
  WHERE t.status = 'aguardando' AND t.tentativas < 5 AND t.proxima_em <= now()
    AND r.letras >= 15
    AND r.ultima > coalesce(t.textos_ate, '-infinity'::timestamptz)
    -- Espera a pessoa terminar de se apresentar antes de gastar uma tentativa.
    AND (r.n >= 5 OR r.ultima < now() - interval '10 minutes')
  ORDER BY t.created_at DESC
  LIMIT least(greatest(coalesce(p_limit, 3), 1), 20)
$fn$;

-- 7. Empresa citada pela propria pessoa: CNPJ, e-mail ou dominio, so quando aponta para UMA --------
CREATE OR REPLACE FUNCTION public.triagem_achar_empresa(p_contact_id uuid, OUT company_id uuid, OUT metodo text)
LANGUAGE plpgsql
STABLE
SET search_path = public, pg_temp
AS $fn$
DECLARE
  c_nossas   constant text := '(promo ?brindes|brasil marcas|brindes ?web|promo gifts)';
  v_texto    text;
  v_cnpjs    text[];
  v_emails   text[];
  v_dominios text[];
  v_ids      uuid[];
BEGIN
  SELECT string_agg(y.content, E'\n') INTO v_texto
    FROM (SELECT m.content FROM public.whatsapp_messages m
           WHERE m.contact_id = p_contact_id AND NOT m.from_me AND m.message_type = 'text'
           ORDER BY m."timestamp" DESC LIMIT 200) y;
  IF v_texto IS NULL THEN RETURN; END IF;

  SELECT array_agg(DISTINCT regexp_replace(r[1], '\D', '', 'g')) INTO v_cnpjs
    FROM regexp_matches(v_texto, '(?<![0-9])([0-9]{2}\.?[0-9]{3}\.?[0-9]{3}/?[0-9]{4}-?[0-9]{2})(?![0-9])', 'g') r;
  IF v_cnpjs IS NOT NULL THEN
    SELECT array_agg(DISTINCT c.id) INTO v_ids FROM public.companies c
     WHERE c.cnpj IS NOT NULL AND c.deleted_at IS NULL
       AND regexp_replace(c.cnpj, '\D', '', 'g') = ANY (v_cnpjs)
       AND concat_ws(' ', c.nome_crm, c.razao_social) !~* c_nossas;
    IF cardinality(v_ids) = 1 THEN company_id := v_ids[1]; metodo := 'CNPJ escrito na conversa'; RETURN; END IF;
  END IF;

  SELECT array_agg(DISTINCT lower(r[1])) INTO v_emails
    FROM regexp_matches(v_texto, '([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,})', 'g') r
   WHERE lower(r[1]) !~ '@(promobrindes|brindesweb)\.com\.br$';
  IF v_emails IS NULL THEN RETURN; END IF;

  SELECT array_agg(DISTINCT c.id) INTO v_ids
    FROM public.company_emails e JOIN public.companies c ON c.id = e.company_id AND c.deleted_at IS NULL
   WHERE lower(e.email::text) = ANY (v_emails) AND concat_ws(' ', c.nome_crm, c.razao_social) !~* c_nossas;
  IF cardinality(v_ids) = 1 THEN company_id := v_ids[1]; metodo := 'e-mail escrito na conversa'; RETURN; END IF;

  -- Mesma lista de provedores gratuitos usada na carga de 09/12 (scripts/conversas/conversas_empresas.py).
  SELECT array_agg(DISTINCT split_part(e, '@', 2)) INTO v_dominios FROM unnest(v_emails) e
   WHERE split_part(e, '@', 2) <> ALL (ARRAY[
     'gmail.com','googlemail.com','hotmail.com','hotmail.com.br','outlook.com','outlook.com.br','live.com',
     'live.com.br','msn.com','yahoo.com','yahoo.com.br','ymail.com','bol.com.br','uol.com.br','terra.com.br',
     'ig.com.br','globo.com','globomail.com','icloud.com','me.com','mac.com','aol.com','protonmail.com',
     'proton.me','zipmail.com.br','r7.com','oi.com.br','superig.com.br','pop.com.br','gmx.com','mail.com',
     'yandex.com','zoho.com','tutanota.com','brturbo.com.br','click21.com.br','estadao.com.br','veloxmail.com.br']);
  IF v_dominios IS NOT NULL THEN
    SELECT array_agg(DISTINCT c.id) INTO v_ids
      FROM public.company_emails e JOIN public.companies c ON c.id = e.company_id AND c.deleted_at IS NULL
     WHERE split_part(lower(e.email::text), '@', 2) = ANY (v_dominios)
       AND concat_ws(' ', c.nome_crm, c.razao_social) !~* c_nossas;
    IF cardinality(v_ids) = 1 THEN company_id := v_ids[1]; metodo := 'dominio do e-mail'; RETURN; END IF;
  END IF;
END;
$fn$;

-- Tira da fila: remove a tag, liga a empresa se faltava e conclui a tarefa de triagem.
-- SECURITY INVOKER: quem confirma pela tela precisa poder editar o contato (RLS). FALSE = nao pode.
CREATE OR REPLACE FUNCTION public.triagem_fechar_contato(p_contact_id uuid, p_company_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
BEGIN
  UPDATE public.contacts c
     SET tags = array_remove(c.tags, 'cadastro_pendente'),
         company_id = coalesce(c.company_id, p_company_id)
   WHERE c.id = p_contact_id AND c.deleted_at IS NULL;
  IF NOT FOUND THEN RETURN false; END IF;
  UPDATE public.tasks t SET status = 'completed', completed_at = now()
   WHERE t.contact_id = p_contact_id AND t.title LIKE 'Cadastro pendente:%'
     AND t.status IN ('pending', 'in_progress');
  RETURN true;
END;
$fn$;

-- 8. Guarda a resposta da IA e decide: aplica ou deixa como sugestao --------------------------------
-- p_ia NULL = a IA falhou: conta a tentativa e espera mais, sem gastar o texto.
CREATE OR REPLACE FUNCTION public.triagem_registrar(p_contact_id uuid, p_ia jsonb, p_ate timestamptz)
RETURNS text
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
DECLARE
  v_t             public.cadastro_triagem;
  v_company       uuid;
  v_metodo        text;
  v_papeis        text[];
  v_papel_ia      text;
  v_confianca     text;
  v_papel_empresa text;
  v_status        text := 'aguardando';
  v_papel         text;
BEGIN
  SELECT * INTO v_t FROM public.cadastro_triagem WHERE contact_id = p_contact_id FOR UPDATE;
  IF NOT FOUND OR v_t.status <> 'aguardando' THEN RETURN NULL; END IF;

  IF p_ia IS NULL OR jsonb_typeof(p_ia) <> 'object' THEN
    UPDATE public.cadastro_triagem
       SET tentativas = tentativas + 1, proxima_em = now() + (tentativas + 1) * interval '1 hour', updated_at = now()
     WHERE contact_id = p_contact_id;
    RETURN 'aguardando';
  END IF;

  SELECT c.company_id INTO v_company FROM public.contacts c WHERE c.id = p_contact_id;
  IF v_company IS NOT NULL THEN
    v_metodo := 'empresa do contato';
  ELSE
    SELECT a.company_id, a.metodo INTO v_company, v_metodo FROM public.triagem_achar_empresa(p_contact_id) a;
  END IF;
  v_papel_empresa := public.cadastro_papel_empresa(v_company);

  SELECT array_agg(DISTINCT p) INTO v_papeis
    FROM jsonb_array_elements_text(CASE WHEN jsonb_typeof(p_ia->'papeis') = 'array' THEN p_ia->'papeis' ELSE '[]' END) p
   WHERE p IN ('cliente', 'fornecedor', 'transportadora', 'concorrente', 'parceiro');
  v_confianca := CASE WHEN p_ia->>'confianca' IN ('alta', 'media', 'baixa') THEN p_ia->>'confianca' ELSE 'baixa' END;
  IF 'concorrente' = ANY (v_papeis) THEN
    v_papel_ia := 'concorrente';
  ELSE
    v_papel_ia := v_papeis[1];
    IF cardinality(v_papeis) > 1 THEN v_confianca := 'baixa'; END IF;
  END IF;
  IF v_papel_ia = 'fornecedor' AND p_ia->>'tipo_atuacao' = 'prestador de serviço' THEN v_papel_ia := 'prestador'; END IF;

  IF v_company IS NOT NULL AND v_papel_empresa IS NOT NULL
     AND (v_papel_ia IS NULL OR v_papel_ia = v_papel_empresa
          OR (v_papel_ia IN ('fornecedor', 'prestador') AND v_papel_empresa IN ('fornecedor', 'prestador'))) THEN
    v_status := 'aplicado'; v_papel := v_papel_empresa; v_confianca := 'alta';
  ELSIF v_company IS NOT NULL AND v_papel_empresa IS NULL
        AND v_papel_ia IS NOT NULL AND v_papel_ia <> 'concorrente' AND v_confianca IN ('alta', 'media') THEN
    v_status := 'aplicado'; v_papel := v_papel_ia;
  ELSIF v_papel_ia IS NOT NULL OR v_company IS NOT NULL THEN
    v_status := 'sugerido'; v_papel := coalesce(v_papel_ia, v_papel_empresa);
  END IF;

  IF v_status = 'aplicado' AND NOT public.triagem_fechar_contato(p_contact_id, v_company) THEN
    v_status := 'sugerido';
  END IF;

  UPDATE public.cadastro_triagem SET
    status = v_status, papel = v_papel, confianca = CASE WHEN v_papel IS NOT NULL THEN v_confianca END,
    categoria_fornecedor = CASE WHEN v_papel IN ('fornecedor', 'prestador')
                                THEN nullif(left(p_ia->>'categoria_fornecedor', 60), '') END,
    prova = nullif(left(p_ia->>'prova', 160), ''),
    empresa_citada = nullif(left(p_ia->>'empresa', 160), ''),
    company_id = v_company, metodo = concat_ws(' + ', v_metodo, CASE WHEN v_papel_ia IS NOT NULL THEN 'IA' END),
    tentativas = tentativas + 1, textos_ate = p_ate,
    decidido_em = CASE WHEN v_status = 'aplicado' THEN now() END, updated_at = now()
  WHERE contact_id = p_contact_id;
  RETURN v_status;
END;
$fn$;

-- 9. Tela: fila aberta e confirmacao por uma pessoa -------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_triagem_cadastros(p_limit int DEFAULT 20)
RETURNS TABLE (contact_id uuid, nome text, telefone text, origem text, status text, papel text, confianca text,
               prova text, empresa_citada text, company_id uuid, empresa_nome text, created_at timestamptz)
LANGUAGE sql
STABLE
SET search_path = public, pg_temp
AS $fn$
  SELECT t.contact_id, coalesce(nullif(btrim(c.full_name), ''), c.first_name), coalesce(c.whatsapp, c.phone),
         t.origem, t.status, t.papel, t.confianca, t.prova, t.empresa_citada,
         t.company_id, coalesce(e.nome_crm, e.nome_fantasia, e.razao_social), t.created_at
  FROM public.cadastro_triagem t
  JOIN public.contacts c ON c.id = t.contact_id AND c.deleted_at IS NULL AND 'cadastro_pendente' = ANY (c.tags)
  LEFT JOIN public.companies e ON e.id = t.company_id
  WHERE t.status IN ('aguardando', 'sugerido')
  ORDER BY (t.status = 'sugerido') DESC, t.created_at DESC
  LIMIT least(greatest(coalesce(p_limit, 20), 1), 200)
$fn$;

CREATE OR REPLACE FUNCTION public.triagem_confirmar(p_contact_id uuid, p_papel text, p_company_id uuid DEFAULT NULL)
RETURNS void
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $fn$
BEGIN
  IF p_papel IS NULL OR p_papel NOT IN
     ('cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro', 'concorrente', 'outro') THEN
    RAISE EXCEPTION 'Papel inválido' USING ERRCODE = '22023';
  END IF;
  UPDATE public.cadastro_triagem t
     SET status = 'confirmado', papel = p_papel, company_id = p_company_id,
         decidido_por = auth.uid(), decidido_em = now(), updated_at = now()
   WHERE t.contact_id = p_contact_id AND t.status IN ('aguardando', 'sugerido');
  IF NOT FOUND OR NOT public.triagem_fechar_contato(p_contact_id, p_company_id) THEN
    RAISE EXCEPTION 'Cadastro já triado ou sem permissão para editar' USING ERRCODE = '42501';
  END IF;
END;
$fn$;

-- 10. Permissoes --------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.cadastro_papel_empresa(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.zapp_criar_contatos_novos(jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.ingest_zapp_whatsapp_messages(jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.triagem_pendentes(int) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.triagem_achar_empresa(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.triagem_registrar(uuid, jsonb, timestamptz) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.triagem_fechar_contato(uuid, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_triagem_cadastros(int) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.triagem_confirmar(uuid, text, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cadastro_papel_empresa(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.zapp_criar_contatos_novos(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.ingest_zapp_whatsapp_messages(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.triagem_pendentes(int) TO service_role;
GRANT EXECUTE ON FUNCTION public.triagem_achar_empresa(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.triagem_registrar(uuid, jsonb, timestamptz) TO service_role;
GRANT EXECUTE ON FUNCTION public.triagem_fechar_contato(uuid, uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_triagem_cadastros(int) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.triagem_confirmar(uuid, text, uuid) TO authenticated, service_role;

-- DOWN MIGRATION
-- DROP TRIGGER IF EXISTS z_contacts_abre_triagem ON public.contacts;
-- DROP FUNCTION IF EXISTS public.trg_contacts_abre_triagem();
-- DROP FUNCTION IF EXISTS public.triagem_confirmar(uuid, text, uuid);
-- DROP FUNCTION IF EXISTS public.get_triagem_cadastros(int);
-- DROP FUNCTION IF EXISTS public.triagem_registrar(uuid, jsonb, timestamptz);
-- DROP FUNCTION IF EXISTS public.triagem_fechar_contato(uuid, uuid);
-- DROP FUNCTION IF EXISTS public.triagem_achar_empresa(uuid);
-- DROP FUNCTION IF EXISTS public.triagem_pendentes(int);
-- (recriar ingest_zapp_whatsapp_messages como em 20261207090000_historico_whatsapp_zapp_web.sql)
-- DROP FUNCTION IF EXISTS public.zapp_criar_contatos_novos(jsonb);
-- DROP FUNCTION IF EXISTS public.cadastro_papel_empresa(uuid);
-- DROP TABLE IF EXISTS public.cadastro_triagem;
-- (contatos criados pelo funil ficam; apagar so com aprovacao do dono)
