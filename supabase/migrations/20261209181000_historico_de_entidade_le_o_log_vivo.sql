-- ESTADO: escrita na branch, NAO APLICADA em producao. Decisao do dono (DDL em producao).
--
-- get_entity_history e compare_entity_versions liam `entity_change_logs`, que esta VAZIA, e
-- nao `audit_log`, que e o log vivo do sistema.
--
-- Medido em 09/12/2026 no projeto pgxfvjmuubtbowutlide:
--
--   entity_change_logs: 0 linhas. Colunas: id, entity_type, entity_id, action, old_data,
--     new_data, changed_fields, user_id, created_at. GRANT para authenticated: so SELECT.
--     Policy unica: entity_change_logs_select, admin-only. Nenhum escritor: a unica funcao
--     que insere ali, log_entity_change, e SECURITY INVOKER e a tabela nao tem GRANT de
--     INSERT para authenticated -- ou seja, a funcao nunca pode gravar quando chamada pelo
--     cliente (42501).
--
--   audit_log: tem linhas de hoje e e lida pela tela /admin/audit-trail. Colunas: as MESMAS
--     nove, mais table_name, record_id, ip_address e user_agent. entity_type e entity_id
--     estao preenchidos (conferido em 5 linhas recentes: entity_type='contacts' e
--     entity_id = record_id). GRANT para authenticated: SELECT e INSERT. Policies de leitura:
--     "Users can view their own audit logs" (user_id = auth.uid()) OU audit_log_admin_select
--     (admin). Como sao PERMISSIVE, somam: o vendedor ve o que ele mesmo mudou, o admin ve tudo.
--
-- Entao as duas funcoes nao estavam "sem dados": estavam lendo a tabela duplicada e vazia ao
-- lado da viva. Esta migration as aponta para audit_log. Nada mais muda: assinatura, tipo de
-- retorno, STABLE, search_path e SECURITY INVOKER ficam identicos ao que pg_get_functiondef
-- devolve hoje, de proposito -- quem le essas funcoes continua lendo so o que a RLS de
-- audit_log deixa, e nenhum GRANT novo e concedido aqui.
--
-- entity_change_logs fica como esta: apagar tabela e decisao do dono. Ela nao tem nenhuma
-- linha, nenhum escritor possivel e, depois desta migration, nenhum leitor.

-- ─────────────── 1) get_entity_history ───────────────

CREATE OR REPLACE FUNCTION public.get_entity_history(
  p_entity_type text,
  p_entity_id uuid,
  p_limit integer DEFAULT 50
)
RETURNS TABLE(
  log_id uuid,
  action text,
  changed_fields text[],
  old_value jsonb,
  new_value jsonb,
  changed_by text,
  changed_at timestamp with time zone
)
LANGUAGE plpgsql
STABLE
SET search_path TO 'public'
AS $$
BEGIN
  RETURN QUERY
  SELECT
    l.id         AS log_id,
    l.action,
    l.changed_fields,
    l.old_data   AS old_value,
    l.new_data   AS new_value,
    p.full_name  AS changed_by,
    l.created_at AS changed_at
  FROM audit_log l
  LEFT JOIN profiles p ON p.id = l.user_id
  WHERE l.entity_type = p_entity_type
    AND l.entity_id = p_entity_id
  ORDER BY l.created_at DESC
  LIMIT p_limit;
EXCEPTION WHEN undefined_table THEN
  RETURN;
END;
$$;

COMMENT ON FUNCTION public.get_entity_history(text, uuid, integer) IS
  'Historico de alteracoes de uma entidade, lido de audit_log (o log vivo). Antes de '
  '20261209180000 lia entity_change_logs, que esta vazia e sem escritor. SECURITY INVOKER: '
  'o vendedor ve as mudancas que ele mesmo fez; o admin ve todas. changed_by vem de '
  'profiles.full_name e fica nulo quando quem alterou foi um processo de servico.';

-- ─────────────── 2) compare_entity_versions ───────────────
--
-- Mesma troca de tabela, mais a parte que estava pela metade: a funcao se chama "compare" e
-- devolvia os dois lados sem nenhuma comparacao -- `v_diff` era declarada e nunca usada.
-- Agora devolve tambem 'differences': so as chaves cujo valor mudou, cada uma com de/para.
-- As chaves antigas ('version1', 'version2', 'entity_type', 'entity_id') continuam iguais,
-- entao nada que leia o retorno de hoje quebra.

CREATE OR REPLACE FUNCTION public.compare_entity_versions(
  p_entity_type text,
  p_entity_id uuid,
  p_version1_id uuid,
  p_version2_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SET search_path TO 'public'
AS $$
DECLARE
  v_v1   record;
  v_v2   record;
  v_diff jsonb := '{}'::jsonb;
BEGIN
  SELECT * INTO v_v1 FROM audit_log WHERE id = p_version1_id;
  SELECT * INTO v_v2 FROM audit_log WHERE id = p_version2_id;

  IF v_v1 IS NULL OR v_v2 IS NULL THEN
    RETURN jsonb_build_object('error', 'Version not found');
  END IF;

  -- Uniao das chaves dos dois lados: uma chave que existe so em um deles tambem e diferenca.
  SELECT COALESCE(
           jsonb_object_agg(
             c.k,
             jsonb_build_object('de', v_v1.new_data -> c.k, 'para', v_v2.new_data -> c.k)
           ),
           '{}'::jsonb
         )
    INTO v_diff
    FROM (
      SELECT k FROM jsonb_object_keys(COALESCE(v_v1.new_data, '{}'::jsonb)) k
      UNION
      SELECT k FROM jsonb_object_keys(COALESCE(v_v2.new_data, '{}'::jsonb)) k
    ) c
   WHERE COALESCE(v_v1.new_data -> c.k, 'null'::jsonb)
         IS DISTINCT FROM COALESCE(v_v2.new_data -> c.k, 'null'::jsonb);

  RETURN jsonb_build_object(
    'entity_type', p_entity_type,
    'entity_id', p_entity_id,
    'version1', jsonb_build_object(
      'id', v_v1.id,
      'action', v_v1.action,
      'data', v_v1.new_data,
      'date', v_v1.created_at
    ),
    'version2', jsonb_build_object(
      'id', v_v2.id,
      'action', v_v2.action,
      'data', v_v2.new_data,
      'date', v_v2.created_at
    ),
    'differences', v_diff
  );
END;
$$;

COMMENT ON FUNCTION public.compare_entity_versions(text, uuid, uuid, uuid) IS
  'Compara duas versoes de uma entidade em audit_log e devolve de/para por campo em '
  '"differences". Antes de 20261209180000 lia entity_change_logs (vazia) e nao comparava nada.';

-- Nenhum GRANT novo: as duas ja tinham EXECUTE para authenticated antes desta migration.
