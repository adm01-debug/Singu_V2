-- Público do Multiplix (Zapp): busca, contagem e destinatários voltam a responder, com uma linha por empresa e sem
-- quem não pode receber mensagem.
--
-- 1. multiplix_search_audience e multiplix_resolve_recipients liam companies.name, coluna retirada pela
--    20261216240000. Desde então toda chamada terminava em "column does not exist". Passam a usar nome_crm.
-- 2. Uma linha por empresa: endereço principal repetido multiplicava a empresa na busca e na contagem. O filtro de UF
--    aceita qualquer endereço principal, como já faz multiplix_list_ufs. Nome igual desempata pelo id, para a página
--    seguinte não pular nem repetir empresa.
-- 3. Quem não pode receber sai como 'suprimido': pediu para sair ou tem restrição escrita nas preferências, que um
--    envio em massa não tem como respeitar. Celular pessoal e telefone marcado como inválido nunca são destino. O Zapp
--    ainda não conhece 'suprimido' e, por contrato, trata valor desconhecido como fora do escopo: não envia.
--    Pedido de saída, regra de 27/12/2026 (este público é só de WhatsApp comercial; pedido em andamento não passa aqui):
--    a) bloqueiam: pedido no site (fn_contato_nao_contatar, da 20261231220000, que por isso entra antes desta), "PARAR" ou
--       revogação do WhatsApp, saída por SMS e revogação de "Tratamento de dados pessoais". Sair do e-mail não bloqueia;
--    b) o pedido vale para a pessoa e para o número: bloqueia também o mesmo número em outro cadastro, em telefone de
--       fornecedor ou no principal da empresa, com ou sem DDI e nono dígito;
--    c) só autorização do WhatsApp mais nova que o pedido, com origem, reabre. No empate de horário o pedido vence: o id é
--       sorteado e não diz qual veio depois. Dados pessoais só reabrem com nova autorização de dados pessoais.
-- 4. Ficam fora do público: empresa reprovada pela Inteligência Comercial e carteira arquivada.
-- 5. Fora do escopo ou inativa sai só com company_id e elegibilidade. Empresa de fora não diz se está inativa e, se foi
--    pedida pelo contato, nem o company_id volta. Marcador nulo conta como falso, nunca como apto.
--
-- Parâmetros, colunas devolvidas, dono e permissões das três funções não mudam: só o service_role executa. O destino
-- fica numa função interna, igual para a busca e para os destinatários, e sai no formato +55 com nono dígito.
-- O espelho do Zapp (_foreign/singu) precisa receber os corpos novos.

-- Pedido de saída procurado pelo número: sem estes índices, resolver 1.000 destinatários passa do limite de 8 s.
SET LOCAL lock_timeout = '5s';
CREATE INDEX IF NOT EXISTS idx_sms_opt_outs_contact_id ON public.sms_opt_outs (contact_id);
CREATE INDEX IF NOT EXISTS idx_sms_opt_outs_chave_phone_number ON public.sms_opt_outs (public.whatsapp_phone_key(phone_number));
CREATE INDEX IF NOT EXISTS idx_sms_opt_outs_chave_phone ON public.sms_opt_outs (public.whatsapp_phone_key(phone));
CREATE INDEX IF NOT EXISTS idx_crm_consent_revogado_telefone ON public.crm_consent_audit_logs (public.whatsapp_phone_key(metadata->>'telefone'))
  WHERE status = 'revoked';

CREATE OR REPLACE FUNCTION public.multiplix_destino(p_contact_id uuid, p_company_id uuid, p_usa_telefone_da_empresa boolean)
 RETURNS TABLE(destino_e164 text, destino_origem text, suprimido boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH telefone AS (
    SELECT cp.numero_e164::text AS numero, 'contato_pessoa' AS origem, 1 AS ordem, cp.is_primary, cp.id
      FROM public.contact_phones cp
     WHERE cp.contact_id = p_contact_id AND cp.is_whatsapp
    UNION ALL
    SELECT ct.whatsapp, 'contato_pessoa', 2, true, ct.id FROM public.contacts ct WHERE ct.id = p_contact_id
    UNION ALL
    SELECT cph.numero_e164::text, 'telefone_empresa', 3, cph.is_primary, cph.id
      FROM public.company_phones cph
     WHERE p_usa_telefone_da_empresa AND cph.company_id = p_company_id AND cph.is_whatsapp
       AND cph.phone_type::text IS DISTINCT FROM 'celular_pessoal' AND cph.phone_type::text IS DISTINCT FROM 'invalido'
  ),
  escolhido AS (
    SELECT t.origem, k.chave, regexp_replace(regexp_replace(t.numero, '\D', '', 'g'), '^55(\d{10,11})$', '\1') AS nacional
      FROM telefone t
     CROSS JOIN LATERAL (SELECT public.whatsapp_phone_key(t.numero) AS chave) k
     WHERE k.chave IS NOT NULL
       AND NOT EXISTS (
             SELECT 1 FROM public.contact_phones x
              WHERE x.contact_id = p_contact_id AND x.phone_type::text IN ('celular_pessoal', 'invalido')
                AND public.whatsapp_phone_key(x.numero_normalizado::text) = k.chave)
     ORDER BY t.ordem, t.is_primary DESC NULLS LAST, t.id
     LIMIT 1
  ),
  -- O contato e quem mais tem o mesmo número: todo número de contato fica em contact_phones.
  envolvido AS (
    SELECT p_contact_id AS contact_id WHERE p_contact_id IS NOT NULL
    UNION
    SELECT cp.contact_id FROM escolhido e JOIN public.contact_phones cp ON public.whatsapp_phone_key(cp.numero_normalizado::text) = e.chave
  ),
  -- Cada pedido de saída: de quem, quando e qual autorização o desfaz. Sem data conhecida, nada o desfaz.
  saida AS (
    SELECT v.contact_id, 'marketing_whatsapp' AS reabre,
           (SELECT max(greatest(n.pedido_em, n.decidido_em)) FROM public.contato_nao_contatar n
             WHERE n.contact_id = v.contact_id AND n.situacao = 'valendo') AS em
      FROM envolvido v WHERE coalesce(public.fn_contato_nao_contatar(v.contact_id), false)
    UNION ALL
    SELECT l.contact_id, CASE WHEN l.consent_type = 'dados_pessoais' THEN 'dados_pessoais' ELSE 'marketing_whatsapp' END, l.created_at
      FROM envolvido v JOIN public.crm_consent_audit_logs l ON l.contact_id = v.contact_id
     WHERE l.status = 'revoked' AND (l.consent_type = 'dados_pessoais' OR (l.consent_type LIKE 'marketing%' AND l.consent_type <> 'marketing_email'))
    UNION ALL   -- "PARAR" enviado deste número por quem já não o tem no cadastro
    SELECT l.contact_id, 'marketing_whatsapp', l.created_at
      FROM escolhido e JOIN public.crm_consent_audit_logs l ON public.whatsapp_phone_key(l.metadata->>'telefone') = e.chave
     WHERE l.status = 'revoked' AND l.consent_type = 'marketing_whatsapp'
    UNION ALL
    SELECT o.contact_id, 'marketing_whatsapp', o.opted_out_at FROM envolvido v JOIN public.sms_opt_outs o ON o.contact_id = v.contact_id
    UNION ALL
    SELECT o.contact_id, 'marketing_whatsapp', o.opted_out_at FROM escolhido e JOIN public.sms_opt_outs o ON public.whatsapp_phone_key(o.phone_number) = e.chave
    UNION ALL
    SELECT o.contact_id, 'marketing_whatsapp', o.opted_out_at FROM escolhido e JOIN public.sms_opt_outs o ON public.whatsapp_phone_key(o.phone) = e.chave
  ),
  bloqueio AS (
    -- Desfaz o pedido a autorização de quem pediu ou, se o número é da própria pessoa, a do contato que vai receber.
    SELECT EXISTS (
             SELECT 1 FROM saida s LEFT JOIN escolhido e ON true
              WHERE NOT EXISTS (
                      SELECT 1 FROM public.crm_consent_audit_logs g
                       WHERE (g.contact_id = s.contact_id OR (g.contact_id = p_contact_id AND e.origem = 'contato_pessoa'))
                         AND g.consent_type = s.reabre AND g.status = 'granted' AND g.created_at > s.em
                         AND btrim(coalesce(g.source, '')) <> ''))
        OR EXISTS (SELECT 1 FROM public.contact_preferences pr
                    WHERE pr.contact_id = p_contact_id AND btrim(coalesce(pr.restrictions, '')) <> '') AS suprimido
  )
  SELECT CASE WHEN b.suprimido THEN NULL
              WHEN e.nacional ~ '^\d{2}[6-9]\d{7}$' THEN '+55' || left(e.nacional, 2) || '9' || substr(e.nacional, 3)
              ELSE '+55' || e.nacional END,
         CASE WHEN b.suprimido OR e.origem IS NULL THEN 'sem_destino' ELSE e.origem END,
         b.suprimido
    FROM bloqueio b LEFT JOIN escolhido e ON true
$function$;
REVOKE ALL ON FUNCTION public.multiplix_destino(uuid, uuid, boolean) FROM PUBLIC, anon, authenticated, service_role;
COMMENT ON FUNCTION public.multiplix_destino(uuid, uuid, boolean) IS
  'Interna do Multiplix: destino de WhatsApp de um contato ou empresa, sem número pessoal, inválido ou de quem pediu para sair.';

CREATE OR REPLACE FUNCTION public.multiplix_resolve_recipients(p_company_ids uuid[] DEFAULT ARRAY[]::uuid[], p_contact_ids uuid[] DEFAULT ARRAY[]::uuid[], p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text)
 RETURNS TABLE(company_id uuid, contact_id uuid, company_name text, destino_e164 text, destino_origem text, elegibilidade text, empresa_papeis text[], last_interaction_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
  v_vendedor_user_id integer;
BEGIN
  PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
  IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
    SELECT u.id INTO v_vendedor_user_id
    FROM public.users u
    WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
  END IF;

  RETURN QUERY
  WITH alvo AS (
    SELECT DISTINCT c.id AS company_id
    FROM public.companies c
    WHERE c.id = ANY(p_company_ids)
    UNION
    SELECT DISTINCT ct.company_id
    FROM public.contacts ct
    WHERE ct.id = ANY(p_contact_ids) AND ct.company_id IS NOT NULL
  ),
  avaliado AS (
    SELECT
      c.id AS company_id,
      c.nome_crm::text AS company_name,
      c.is_supplier,
      c.is_carrier,
      c.is_customer,
      coalesce(c.id = ANY(p_company_ids), false) AS pedida_pela_empresa,
      coalesce(c.deleted_at IS NULL AND c.status = 'ativo' AND c.ic_reprovada_em IS NULL, false) AS ativa,
      coalesce(
        v_is_admin
        OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
        OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
        OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
        OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
              SELECT 1 FROM public.customers cu
              WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id AND cu.deleted_at IS NULL
            ))
      , false) AS no_escopo
    FROM public.companies c
    JOIN alvo a ON a.company_id = c.id
  ),
  contato_escolhido AS (
    SELECT
      av.company_id,
      COALESCE(
        (SELECT ct.id FROM public.contacts ct WHERE ct.id = ANY(p_contact_ids) AND ct.company_id = av.company_id AND ct.deleted_at IS NULL AND ct.is_duplicate IS NOT TRUE ORDER BY ct.created_at, ct.id LIMIT 1),
        (SELECT ct.id FROM public.contacts ct WHERE ct.company_id = av.company_id AND ct.deleted_at IS NULL AND ct.is_duplicate IS NOT TRUE ORDER BY ct.created_at, ct.id LIMIT 1)
      ) AS contact_id
    FROM avaliado av
    WHERE av.no_escopo AND av.ativa
  )
  -- Fora do escopo ou inativa: não há contato escolhido nem destino, e os dados da empresa saem nulos.
  SELECT
    CASE WHEN av.no_escopo OR av.pedida_pela_empresa THEN av.company_id END,
    ce.contact_id,
    CASE WHEN ce.company_id IS NOT NULL THEN av.company_name END,
    d.destino_e164,
    d.destino_origem,
    CASE
      WHEN NOT av.no_escopo THEN 'fora_do_escopo'
      WHEN NOT av.ativa THEN 'destino_invalido'
      WHEN d.suprimido THEN 'suprimido'
      WHEN d.destino_e164 IS NOT NULL THEN 'apto'
      ELSE 'destino_invalido'
    END,
    CASE WHEN ce.company_id IS NOT NULL THEN ARRAY(
      SELECT v.papel FROM (VALUES
        ('supplier', av.is_supplier),
        ('carrier',  av.is_carrier),
        ('customer', av.is_customer)
      ) AS v(papel, ativo) WHERE v.ativo
    ) END AS empresa_papeis,
    COALESCE(
      ct.last_interaction_at,
      (SELECT max(i.data_interacao) FROM public.interactions i WHERE i.contact_id = ct.id)
    )
  FROM avaliado av
  LEFT JOIN contato_escolhido ce ON ce.company_id = av.company_id
  LEFT JOIN public.contacts ct ON ct.id = ce.contact_id
  LEFT JOIN LATERAL public.multiplix_destino(
    ce.contact_id, ce.company_id, coalesce(av.is_supplier, false) OR coalesce(av.is_carrier, false)   -- E014: telefone da empresa só vale para B2B
  ) d ON ce.company_id IS NOT NULL;
END;
$function$;

CREATE OR REPLACE FUNCTION public.multiplix_search_audience(p_roles text[] DEFAULT NULL::text[], p_ramo text DEFAULT NULL::text, p_uf text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text, p_page integer DEFAULT 0, p_page_size integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, company_name text, ramo_atividade text, uf text, is_customer boolean, is_supplier boolean, is_carrier boolean, destino_e164 text, destino_origem text, motivo_inclusao text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
  v_vendedor_user_id integer;
BEGIN
  PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
  IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
    SELECT u.id INTO v_vendedor_user_id
    FROM public.users u
    WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
  END IF;

  -- A página é escolhida antes de buscar endereço, contato e telefone.
  RETURN QUERY
  WITH pagina AS (
    SELECT c.id, c.nome_crm, c.ramo_atividade, c.is_customer, c.is_supplier, c.is_carrier
    FROM public.companies c
    WHERE c.deleted_at IS NULL AND c.status = 'ativo' AND c.ic_reprovada_em IS NULL
      AND (
        v_is_admin
        OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
        OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
        OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
        OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
              SELECT 1 FROM public.customers cu
              WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id AND cu.deleted_at IS NULL
            ))
      )
      AND (p_roles IS NULL OR cardinality(p_roles) = 0
        OR ('cliente' = ANY(p_roles) AND c.is_customer)
        OR ('fornecedor' = ANY(p_roles) AND c.is_supplier)
        OR ('transportadora' = ANY(p_roles) AND c.is_carrier))
      AND (p_ramo IS NULL
        OR c.ramo_atividade = p_ramo
        OR (p_ramo = 'Não informado' AND (c.ramo_atividade IS NULL OR trim(c.ramo_atividade) = '')))
      AND (p_search IS NULL OR trim(p_search) = '' OR c.search_vector @@ plainto_tsquery('portuguese', p_search))
      AND (p_uf IS NULL OR EXISTS (
            SELECT 1 FROM public.company_addresses ca WHERE ca.company_id = c.id AND ca.is_primary AND ca.estado = p_uf))
    ORDER BY c.nome_crm, c.id
    OFFSET p_page * p_page_size LIMIT p_page_size
  )
  SELECT
    p.id,
    p.nome_crm::text,
    COALESCE(NULLIF(trim(p.ramo_atividade), ''), 'Não informado'),
    e.estado,
    p.is_customer, p.is_supplier, p.is_carrier,
    d.destino_e164,
    d.destino_origem,
    CASE
      WHEN v_is_admin THEN 'escopo: admin'
      WHEN p.is_supplier AND 'suppliers' = ANY(p_scope_permissions) THEN 'escopo: fornecedor'
      WHEN p.is_carrier AND 'carriers' = ANY(p_scope_permissions) THEN 'escopo: transportadora'
      WHEN p.is_customer AND 'customers_all' = ANY(p_scope_permissions) THEN 'escopo: cliente (todos)'
      ELSE 'escopo: carteira do vendedor'
    END
  FROM pagina p
  LEFT JOIN LATERAL (
    SELECT ca.estado::text AS estado FROM public.company_addresses ca
    WHERE ca.company_id = p.id AND ca.is_primary AND (p_uf IS NULL OR ca.estado = p_uf)
    ORDER BY ca.estado IS NULL, ca.updated_at DESC NULLS LAST, ca.id LIMIT 1
  ) e ON true
  LEFT JOIN LATERAL (
    SELECT ct.id FROM public.contacts ct
    WHERE ct.company_id = p.id AND ct.deleted_at IS NULL AND ct.is_duplicate IS NOT TRUE
    ORDER BY ct.created_at, ct.id LIMIT 1
  ) cpr ON true
  CROSS JOIN LATERAL public.multiplix_destino(cpr.id, p.id, coalesce(p.is_supplier, false) OR coalesce(p.is_carrier, false)) d
  ORDER BY p.nome_crm, p.id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.multiplix_count_audience(p_roles text[] DEFAULT NULL::text[], p_ramo text DEFAULT NULL::text, p_uf text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text)
 RETURNS bigint
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
  v_vendedor_user_id integer;
  v_total bigint;
BEGIN
  PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
  IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
    SELECT u.id INTO v_vendedor_user_id
    FROM public.users u
    WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
  END IF;

  -- Mesmo filtro de multiplix_search_audience: o total é o número de empresas que as páginas mostram.
  SELECT count(*) INTO v_total
  FROM public.companies c
  WHERE c.deleted_at IS NULL AND c.status = 'ativo' AND c.ic_reprovada_em IS NULL
    AND (
      v_is_admin
      OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
      OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
      OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
      OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
            SELECT 1 FROM public.customers cu
            WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id AND cu.deleted_at IS NULL
          ))
    )
    AND (p_roles IS NULL OR cardinality(p_roles) = 0
      OR ('cliente' = ANY(p_roles) AND c.is_customer)
      OR ('fornecedor' = ANY(p_roles) AND c.is_supplier)
      OR ('transportadora' = ANY(p_roles) AND c.is_carrier))
    AND (p_ramo IS NULL
      OR c.ramo_atividade = p_ramo
      OR (p_ramo = 'Não informado' AND (c.ramo_atividade IS NULL OR trim(c.ramo_atividade) = '')))
    AND (p_search IS NULL OR trim(p_search) = '' OR c.search_vector @@ plainto_tsquery('portuguese', p_search))
    AND (p_uf IS NULL OR EXISTS (
          SELECT 1 FROM public.company_addresses ca WHERE ca.company_id = c.id AND ca.is_primary AND ca.estado = p_uf));

  RETURN v_total;
END;
$function$;

-- DOWN MIGRATION: corpos de produção em 27/12/2026 (busca e destinatários falham por causa de companies.name).
-- CREATE OR REPLACE FUNCTION public.multiplix_resolve_recipients(p_company_ids uuid[] DEFAULT ARRAY[]::uuid[], p_contact_ids uuid[] DEFAULT ARRAY[]::uuid[], p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text)
--  RETURNS TABLE(company_id uuid, contact_id uuid, company_name text, destino_e164 text, destino_origem text, elegibilidade text, empresa_papeis text[], last_interaction_at timestamp with time zone)
--  LANGUAGE plpgsql
--  STABLE SECURITY DEFINER
--  SET search_path TO 'public', 'pg_temp'
-- AS $function$
-- DECLARE
--   v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
--   v_vendedor_user_id integer;
-- BEGIN
--   PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
--   IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
--     SELECT u.id INTO v_vendedor_user_id
--     FROM public.users u
--     WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
--   END IF;
--
--   RETURN QUERY
--   WITH alvo AS (
--     SELECT DISTINCT c.id AS company_id
--     FROM public.companies c
--     WHERE c.id = ANY(p_company_ids)
--     UNION
--     SELECT DISTINCT ct.company_id
--     FROM public.contacts ct
--     WHERE ct.id = ANY(p_contact_ids) AND ct.company_id IS NOT NULL
--   ),
--   avaliado AS (
--     SELECT
--       c.id AS company_id,
--       COALESCE(NULLIF(trim(c.name), ''), c.nome_crm) AS company_name,
--       c.is_supplier,
--       c.is_carrier,
--       c.is_customer,
--       (c.deleted_at IS NULL AND c.status = 'ativo') AS ativa,
--       (
--         v_is_admin
--         OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
--         OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
--         OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
--         OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
--               SELECT 1 FROM public.customers cu
--               WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id
--             ))
--       ) AS no_escopo
--     FROM public.companies c
--     JOIN alvo a ON a.company_id = c.id
--   ),
--   contato_escolhido AS (
--     SELECT
--       av.company_id,
--       COALESCE(
--         (SELECT ct.id FROM public.contacts ct WHERE ct.id = ANY(p_contact_ids) AND ct.company_id = av.company_id AND ct.deleted_at IS NULL AND ct.is_duplicate = false LIMIT 1),
--         (SELECT ct.id FROM public.contacts ct WHERE ct.company_id = av.company_id AND ct.deleted_at IS NULL AND ct.is_duplicate = false ORDER BY ct.created_at ASC LIMIT 1)
--       ) AS contact_id
--     FROM avaliado av
--   ),
--   destino AS (
--     SELECT
--       av.company_id, av.company_name, av.ativa, av.no_escopo,
--       av.is_supplier, av.is_carrier, av.is_customer,
--       ce.contact_id,
--       ct.whatsapp AS contato_whatsapp,
--       COALESCE(cp.numero_e164::text, ct.whatsapp, cph.numero_e164::text) AS destino_e164,
--       CASE
--         WHEN cp.numero_e164 IS NOT NULL OR ct.whatsapp IS NOT NULL THEN 'contato_pessoa'
--         WHEN cph.numero_e164 IS NOT NULL THEN 'telefone_empresa'
--         ELSE 'sem_destino'
--       END AS destino_origem,
--       COALESCE(
--         ct.last_interaction_at,
--         (SELECT max(i.data_interacao) FROM public.interactions i WHERE i.contact_id = ct.id)
--       ) AS last_interaction_at
--     FROM avaliado av
--     JOIN contato_escolhido ce ON ce.company_id = av.company_id
--     LEFT JOIN public.contacts ct ON ct.id = ce.contact_id
--     LEFT JOIN LATERAL (
--       SELECT cp.numero_e164 FROM public.contact_phones cp
--       WHERE cp.contact_id = ct.id AND cp.is_whatsapp = true
--       ORDER BY cp.is_primary DESC LIMIT 1
--     ) cp ON true
--     LEFT JOIN LATERAL (
--       SELECT cph.numero_e164 FROM public.company_phones cph
--       WHERE cph.company_id = av.company_id AND cph.is_whatsapp = true
--         AND (av.is_supplier OR av.is_carrier)   -- E014: telefone da empresa só vale para B2B
--       ORDER BY cph.is_primary DESC LIMIT 1
--     ) cph ON true
--   )
--   SELECT
--     d.company_id, d.contact_id, d.company_name,
--     CASE WHEN d.no_escopo AND d.ativa THEN d.destino_e164 ELSE NULL END,
--     CASE WHEN d.no_escopo AND d.ativa THEN d.destino_origem ELSE NULL END,
--     CASE
--       WHEN NOT d.ativa THEN 'destino_invalido'
--       WHEN NOT d.no_escopo THEN 'fora_do_escopo'
--       WHEN d.destino_e164 IS NULL THEN 'destino_invalido'
--       ELSE 'apto'
--     END,
--     ARRAY(
--       SELECT v.papel FROM (VALUES
--         ('supplier', d.is_supplier),
--         ('carrier',  d.is_carrier),
--         ('customer', d.is_customer)
--       ) AS v(papel, ativo) WHERE v.ativo
--     ) AS empresa_papeis,
--     d.last_interaction_at
--   FROM destino d;
-- END;
-- $function$;
-- CREATE OR REPLACE FUNCTION public.multiplix_search_audience(p_roles text[] DEFAULT NULL::text[], p_ramo text DEFAULT NULL::text, p_uf text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text, p_page integer DEFAULT 0, p_page_size integer DEFAULT 50)
--  RETURNS TABLE(company_id uuid, company_name text, ramo_atividade text, uf text, is_customer boolean, is_supplier boolean, is_carrier boolean, destino_e164 text, destino_origem text, motivo_inclusao text)
--  LANGUAGE plpgsql
--  STABLE SECURITY DEFINER
--  SET search_path TO 'public', 'pg_temp'
-- AS $function$
-- DECLARE
--   v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
--   v_vendedor_user_id integer;
-- BEGIN
--   PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
--   IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
--     SELECT u.id INTO v_vendedor_user_id
--     FROM public.users u
--     WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
--   END IF;
--
--   RETURN QUERY
--   WITH escopo AS (
--     SELECT c.id
--     FROM public.companies c
--     WHERE c.deleted_at IS NULL AND c.status = 'ativo'
--       AND (
--         v_is_admin
--         OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
--         OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
--         OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
--         OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
--               SELECT 1 FROM public.customers cu
--               WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id
--             ))
--       )
--   ),
--   filtrado AS (
--     SELECT c.*
--     FROM public.companies c
--     JOIN escopo e ON e.id = c.id
--     WHERE
--       (p_roles IS NULL OR cardinality(p_roles) = 0
--         OR ('cliente' = ANY(p_roles) AND c.is_customer)
--         OR ('fornecedor' = ANY(p_roles) AND c.is_supplier)
--         OR ('transportadora' = ANY(p_roles) AND c.is_carrier))
--       AND (p_ramo IS NULL
--         OR c.ramo_atividade = p_ramo
--         OR (p_ramo = 'Não informado' AND (c.ramo_atividade IS NULL OR trim(c.ramo_atividade) = '')))
--       AND (p_search IS NULL OR trim(p_search) = '' OR c.search_vector @@ plainto_tsquery('portuguese', p_search))
--   ),
--   com_endereco AS (
--     SELECT f.*, ca.estado AS uf_primaria
--     FROM filtrado f
--     LEFT JOIN public.company_addresses ca ON ca.company_id = f.id AND ca.is_primary = true
--     WHERE p_uf IS NULL OR ca.estado = p_uf
--   ),
--   contato_principal AS (
--     SELECT DISTINCT ON (ct.company_id) ct.id, ct.company_id, ct.whatsapp
--     FROM public.contacts ct
--     WHERE ct.deleted_at IS NULL AND ct.is_duplicate = false
--     ORDER BY ct.company_id, ct.created_at ASC
--   ),
--   destino AS (
--     SELECT
--       ce.*,
--       COALESCE(cp.numero_e164::text, cpr.whatsapp, cph.numero_e164::text) AS destino_e164,
--       CASE
--         WHEN cp.numero_e164 IS NOT NULL OR cpr.whatsapp IS NOT NULL THEN 'contato_pessoa'
--         WHEN cph.numero_e164 IS NOT NULL THEN 'telefone_empresa'
--         ELSE 'sem_destino'
--       END AS destino_origem
--     FROM com_endereco ce
--     LEFT JOIN contato_principal cpr ON cpr.company_id = ce.id
--     LEFT JOIN LATERAL (
--       SELECT cp.numero_e164 FROM public.contact_phones cp
--       WHERE cp.contact_id = cpr.id AND cp.is_whatsapp = true
--       ORDER BY cp.is_primary DESC LIMIT 1
--     ) cp ON true
--     LEFT JOIN LATERAL (
--       SELECT cph.numero_e164 FROM public.company_phones cph
--       WHERE cph.company_id = ce.id AND cph.is_whatsapp = true
--       ORDER BY cph.is_primary DESC LIMIT 1
--     ) cph ON true
--   )
--   SELECT
--     d.id,
--     COALESCE(NULLIF(trim(d.name), ''), d.nome_crm),
--     COALESCE(NULLIF(trim(d.ramo_atividade), ''), 'Não informado'),
--     d.uf_primaria::text,
--     d.is_customer, d.is_supplier, d.is_carrier,
--     d.destino_e164,
--     d.destino_origem,
--     CASE
--       WHEN v_is_admin THEN 'escopo: admin'
--       WHEN d.is_supplier AND 'suppliers' = ANY(p_scope_permissions) THEN 'escopo: fornecedor'
--       WHEN d.is_carrier AND 'carriers' = ANY(p_scope_permissions) THEN 'escopo: transportadora'
--       WHEN d.is_customer AND 'customers_all' = ANY(p_scope_permissions) THEN 'escopo: cliente (todos)'
--       ELSE 'escopo: carteira do vendedor'
--     END
--   FROM destino d
--   ORDER BY d.nome_crm
--   OFFSET p_page * p_page_size LIMIT p_page_size;
-- END;
-- $function$;
-- CREATE OR REPLACE FUNCTION public.multiplix_count_audience(p_roles text[] DEFAULT NULL::text[], p_ramo text DEFAULT NULL::text, p_uf text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_scope_permissions text[] DEFAULT ARRAY[]::text[], p_scope_vendedor_email text DEFAULT NULL::text)
--  RETURNS bigint
--  LANGUAGE plpgsql
--  STABLE SECURITY DEFINER
--  SET search_path TO 'public', 'pg_temp'
-- AS $function$
-- DECLARE
--   v_is_admin boolean := 'admin' = ANY(p_scope_permissions);
--   v_vendedor_user_id integer;
--   v_total bigint;
-- BEGIN
--   PERFORM public.multiplix_validate_scope_signature(p_scope_permissions, p_scope_vendedor_email);
--   IF NOT v_is_admin AND 'customers_own' = ANY(p_scope_permissions) AND p_scope_vendedor_email IS NOT NULL THEN
--     SELECT u.id INTO v_vendedor_user_id
--     FROM public.users u
--     WHERE lower(u.email) = lower(p_scope_vendedor_email) AND u.is_vendedor = true AND u.is_active = true;
--   END IF;
--
--   SELECT count(*) INTO v_total
--   FROM public.companies c
--   LEFT JOIN public.company_addresses ca ON ca.company_id = c.id AND ca.is_primary = true
--   WHERE c.deleted_at IS NULL AND c.status = 'ativo'
--     AND (
--       v_is_admin
--       OR (c.is_supplier AND 'suppliers' = ANY(p_scope_permissions))
--       OR (c.is_carrier AND 'carriers' = ANY(p_scope_permissions))
--       OR (c.is_customer AND 'customers_all' = ANY(p_scope_permissions))
--       OR (c.is_customer AND v_vendedor_user_id IS NOT NULL AND EXISTS (
--             SELECT 1 FROM public.customers cu
--             WHERE cu.company_id = c.id AND cu.vendedor_id = v_vendedor_user_id
--           ))
--     )
--     AND (p_roles IS NULL OR cardinality(p_roles) = 0
--       OR ('cliente' = ANY(p_roles) AND c.is_customer)
--       OR ('fornecedor' = ANY(p_roles) AND c.is_supplier)
--       OR ('transportadora' = ANY(p_roles) AND c.is_carrier))
--     AND (p_ramo IS NULL
--       OR c.ramo_atividade = p_ramo
--       OR (p_ramo = 'Não informado' AND (c.ramo_atividade IS NULL OR trim(c.ramo_atividade) = '')))
--     AND (p_search IS NULL OR trim(p_search) = '' OR c.search_vector @@ plainto_tsquery('portuguese', p_search))
--     AND (p_uf IS NULL OR ca.estado = p_uf);
--
--   RETURN v_total;
-- END;
-- $function$;
-- DROP FUNCTION IF EXISTS public.multiplix_destino(uuid, uuid, boolean);
-- DROP INDEX IF EXISTS public.idx_sms_opt_outs_contact_id, public.idx_sms_opt_outs_chave_phone_number,
--   public.idx_sms_opt_outs_chave_phone, public.idx_crm_consent_revogado_telefone;
